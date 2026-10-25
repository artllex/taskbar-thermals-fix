using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Text;

namespace TaskbarThermals;

internal sealed record DisplayAdapter(string DeviceId, string Name, ulong Luid, uint? PowerState)
{
    public bool IsNvidia => DeviceId.Contains("VEN_10DE", StringComparison.OrdinalIgnoreCase);
    public string CounterToken => $"_luid_0x{Luid >> 32:x8}_0x{Luid & uint.MaxValue:x8}_";
}

internal sealed record GpuActivity(DisplayAdapter? Adapter, float? Load, bool CanReadSensors, string Reason);

/// <summary>Uses Windows PnP and GPU Engine data only; never loads NVIDIA APIs or creates a graphics device.</summary>
internal sealed class GpuActivityMonitor
{
    private Dictionary<string, CounterSample> _previous = new(StringComparer.OrdinalIgnoreCase);

    internal static bool ShouldRead(uint? powerState, float? load) => powerState == 1 && load > 0;

    public GpuActivity Read()
    {
        try
        {
            var adapters = DisplayDevices.Enumerate();
            var adapter = adapters.OrderBy(a => a.IsNvidia ? 0 : a.DeviceId.Contains("VEN_1002", StringComparison.OrdinalIgnoreCase) ? 1 : 2).FirstOrDefault();
            if (adapter == null) { _previous.Clear(); return new(null, null, false, "unavailable"); }
            if (adapter.PowerState != 1) { _previous.Clear(); return new(adapter, null, false, adapter.PowerState == 4 ? "sleeping" : "unavailable"); }
            if (adapter.Luid == 0) { _previous.Clear(); return new(adapter, null, false, "unknown-adapter"); }

            var category = new PerformanceCounterCategory("GPU Engine");
            var counters = category.ReadCategory()["Utilization Percentage"];
            var current = new Dictionary<string, CounterSample>(StringComparer.OrdinalIgnoreCase);
            float? load = null;
            foreach (InstanceData instance in counters.Values)
            {
                if (!instance.InstanceName.Contains(adapter.CounterToken, StringComparison.OrdinalIgnoreCase)) continue;
                var sample = instance.Sample;
                current[instance.InstanceName] = sample;
                // New engines have no earlier sample. Prime them without claiming a measured zero.
                if (!_previous.TryGetValue(instance.InstanceName, out var old)) continue;
                var value = CounterSample.Calculate(old, sample);
                if (float.IsFinite(value)) load = Math.Max(load ?? 0, Math.Clamp(value, 0, 100));
            }
            _previous = current;
            // LHM enumerates all NVIDIA adapters. Do not let opening it wake another sleeping dGPU.
            bool otherNvidiaAsleep = adapters.Any(a => a.IsNvidia && a.PowerState != 1);
            bool allowed = !otherNvidiaAsleep && ShouldRead(adapter.PowerState, load);
            return new(adapter, load, allowed, allowed ? "active" : load == null ? "warming-up" : "idle");
        }
        catch { _previous.Clear(); return new(null, null, false, "unavailable"); }
    }
}

internal static class DisplayDevices
{
    private const string DisplayClass = "{4d36e968-e325-11ce-bfc1-08002be10318}";
    private const uint PresentDisplayDevices = 0x200 | 0x100;
    private static readonly Guid DeviceProperties = new("a45c254e-df1c-4efd-8020-67d146a850e0");
    private static readonly Guid AdapterProperties = new("60b193cb-5276-4d0f-96fc-f173abad3ec6");

    [StructLayout(LayoutKind.Sequential)]
    private struct PropertyKey { public Guid Format; public uint Id; }

    public static List<DisplayAdapter> Enumerate()
    {
        var result = new List<DisplayAdapter>();
        uint size = 0;
        if (CM_Get_Device_ID_List_SizeW(out size, DisplayClass, PresentDisplayDevices) != 0 || size <= 1) return result;
        var buffer = new char[size];
        if (CM_Get_Device_ID_ListW(DisplayClass, buffer, size, PresentDisplayDevices) != 0) return result;
        foreach (var id in new string(buffer).Split('\0', StringSplitOptions.RemoveEmptyEntries))
        {
            var adapter = Read(id);
            if (adapter != null) result.Add(adapter);
        }
        return result;
    }

    public static DisplayAdapter? Read(string id)
    {
        if (CM_Locate_DevNodeW(out var node, id, 0) != 0) return null;
        var nameData = Property(node, DeviceProperties, 14) ?? Property(node, DeviceProperties, 2);
        var name = nameData == null ? id : Encoding.Unicode.GetString(nameData).TrimEnd('\0');
        var power = Property(node, DeviceProperties, 32);
        uint? state = power is { Length: >= 8 } ? BitConverter.ToUInt32(power, 4) : null;
        var luidData = Property(node, AdapterProperties, 2);
        ulong luid = luidData is { Length: >= 8 } ? BitConverter.ToUInt64(luidData, 0) : 0;
        return new(id, name, luid, state);
    }

    private static byte[]? Property(uint node, Guid format, uint id)
    {
        var key = new PropertyKey { Format = format, Id = id };
        uint size = 2048;
        var bytes = new byte[size];
        uint error = CM_Get_DevNode_PropertyW(node, ref key, out _, bytes, ref size, 0);
        if (error != 0 || size > bytes.Length) return null;
        return bytes.AsSpan(0, (int)size).ToArray();
    }

    [DllImport("cfgmgr32.dll", CharSet = CharSet.Unicode)]
    private static extern uint CM_Get_Device_ID_List_SizeW(out uint size, string filter, uint flags);
    [DllImport("cfgmgr32.dll", CharSet = CharSet.Unicode)]
    private static extern uint CM_Get_Device_ID_ListW(string filter, [Out] char[] buffer, uint size, uint flags);
    [DllImport("cfgmgr32.dll", CharSet = CharSet.Unicode)]
    private static extern uint CM_Locate_DevNodeW(out uint node, string id, uint flags);
    [DllImport("cfgmgr32.dll", CharSet = CharSet.Unicode)]
    private static extern uint CM_Get_DevNode_PropertyW(uint node, ref PropertyKey key, out uint type, [Out] byte[] buffer, ref uint size, uint flags);
}
