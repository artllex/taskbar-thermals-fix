using System.Diagnostics;
using System.Text.Json;
using LibreHardwareMonitor.Hardware;

namespace TaskbarThermals;

internal sealed record GpuReading(float? Temp, float? Power, float? MemoryClock, float? MemoryTemp);

/// <summary>Native GPU calls live in a disposable child so a hot-unplug cannot crash the taskbar/CPU reader.</summary>
internal sealed class GpuSensorProcess : IDisposable
{
    private Process? _process;
    private Task<string?>? _pending;
    private long _requestTime;
    private long _readingTime;
    private long _retryAfter;
    private string? _adapterKey;
    private GpuReading? _reading;
    public int? WorkerId => _process is { HasExited: false } ? _process.Id : null;
    public long Requests { get; private set; }
    public long Responses { get; private set; }

    public GpuReading? Read(GpuActivity activity)
    {
        if (!activity.CanReadSensors || activity.Adapter == null) { Stop(); return null; }
        var adapter = activity.Adapter;
        string key = adapter.DeviceId + ":" + adapter.Luid;
        if (_adapterKey != key) Stop();
        try
        {
            if (_process is { HasExited: true }) { Stop(); _retryAfter = Environment.TickCount64 + 30_000; }
            if (Environment.TickCount64 < _retryAfter) return null;
            if (_process == null)
            {
                var start = new ProcessStartInfo(Environment.ProcessPath!)
                {
                    UseShellExecute = false, CreateNoWindow = true,
                    RedirectStandardInput = true, RedirectStandardOutput = true,
                    WindowStyle = ProcessWindowStyle.Hidden
                };
                start.ArgumentList.Add("--gpu-worker");
                start.ArgumentList.Add(adapter.DeviceId);
                start.ArgumentList.Add(adapter.Luid.ToString(System.Globalization.CultureInfo.InvariantCulture));
                _process = Process.Start(start) ?? throw new InvalidOperationException("GPU worker did not start.");
                _adapterKey = key;
            }
            if (_pending is { IsCompleted: true })
            {
                string? json = _pending.GetAwaiter().GetResult();
                _pending = null;
                if (json == null) { Stop(); _retryAfter = Environment.TickCount64 + 30_000; return null; }
                _reading = JsonSerializer.Deserialize<GpuReading>(json);
                _readingTime = Environment.TickCount64;
                Responses++;
            }
            if (_pending != null && Environment.TickCount64 - _requestTime > 10_000)
            {
                Stop(); _retryAfter = Environment.TickCount64 + 30_000; return null;
            }
            if (_pending == null)
            {
                _process.StandardInput.WriteLine("read");
                _process.StandardInput.Flush();
                _pending = _process.StandardOutput.ReadLineAsync();
                _requestTime = Environment.TickCount64;
                Requests++;
            }
            return Environment.TickCount64 - _readingTime <= 5_000 ? _reading : null;
        }
        catch (Exception ex)
        {
            AppPaths.LogError(ex); Stop(); _retryAfter = Environment.TickCount64 + 30_000; return null;
        }
    }

    private void Stop()
    {
        var process = _process;
        _process = null; _pending = null; _adapterKey = null; _reading = null;
        if (process == null) return;
        try { if (!process.HasExited) process.Kill(entireProcessTree: true); }
        catch (InvalidOperationException) {}
        catch (System.ComponentModel.Win32Exception) {}
        finally { process.Dispose(); }
    }

    public void Dispose() => Stop();

    // Parent is the only producer. EOF ends the worker if the parent exits/crashes.
    // Deliberately do not call LHM Close after a GPU disappears: it may call the stale driver again.
    public static int RunWorker(string deviceId, ulong expectedLuid)
    {
        Computer? computer = null;
        IHardware? gpu = null;
        while (Console.ReadLine() is { } command)
        {
            if (command != "read") continue;
            GpuReading? reading = null;
            try
            {
                var adapter = DisplayDevices.Read(deviceId);
                bool safe = adapter is { PowerState: 1 } && adapter.Luid == expectedLuid
                    && DisplayDevices.Enumerate().All(a => !a.IsNvidia || a.PowerState == 1);
                if (safe)
                {
                    if (computer == null)
                    {
                        computer = new Computer { IsGpuEnabled = true };
                        computer.Open();
                        gpu = computer.Hardware.FirstOrDefault(h => h.Name == adapter!.Name)
                            ?? computer.Hardware.FirstOrDefault(h => adapter!.IsNvidia && h.HardwareType == HardwareType.GpuNvidia);
                    }
                    // Recheck after opening LHM, which can take time while the GPU is being disabled.
                    var fresh = DisplayDevices.Read(deviceId);
                    if (fresh is { PowerState: 1 } && fresh.Luid == expectedLuid && gpu != null)
                    {
                        gpu.Update();
                        float? Find(SensorType type, string name) => gpu.Sensors.FirstOrDefault(s => s.SensorType == type && s.Name == name)?.Value;
                        float? First(SensorType type) => gpu.Sensors.FirstOrDefault(s => s.SensorType == type)?.Value;
                        reading = new(Find(SensorType.Temperature, "GPU Core") ?? First(SensorType.Temperature),
                            Find(SensorType.Power, "GPU Package") ?? First(SensorType.Power),
                            Find(SensorType.Clock, "GPU Memory"), Find(SensorType.Temperature, "GPU Memory Junction"));
                    }
                }
            }
            catch { /* Parent treats missing data as unavailable; native faults are isolated to this child. */ }
            Console.WriteLine(JsonSerializer.Serialize(reading));
            Console.Out.Flush();
        }
        GC.KeepAlive(computer);
        return 0;
    }
}
