# GPU monitoring without waking an idle adapter

Introduced in `1.1.0-local.8`, included in `1.2.0`.

The CPU/motherboard `Computer` has GPU enumeration disabled. Windows Configuration Manager supplies the present display devices, device power state and adapter LUID without opening a Direct3D device or calling NVAPI/NVML. GPU Engine counters are matched to that LUID, including every engine/process for that adapter.

Sensor reads require both D0 power state and measured positive GPU activity. Missing properties, counter failures, priming samples and unavailable devices fail closed. A sleeping or idle GPU has no fresh temperature, power or memory-clock reading; the UI and history receive null instead of a cached temperature. GPU load, when available, comes from Windows counters. This applies on AC and battery.

LHM opens only in a child process after the gate allows it. Requests are serialized. The child rechecks the device and LUID before native calls. It is terminated on idle or device changes, releasing its handles without calling a stale driver during LHM cleanup. Native faults during GPU removal cannot terminate the taskbar/CPU process. EOF on the redirected input ends an orphaned child after its current native call; an unresponsive reader is terminated after ten seconds and retried with backoff.

The parent writes `%LOCALAPPDATA%\TaskbarThermals\gpu-status.json` with the latest power/activity decision, request counters, child PID and readings. `TaskbarThermals.exe --gpu-probe <output.jsonl> <seconds>` records passive Windows observations without opening GPU sensors.

## Hardware verification

1. Use Standard GPU mode, close GPU workloads and run the installed application. Confirm D3 sleep, null GPU temperature and no sensor child/requests on startup.
2. Run a short NVIDIA workload. Confirm measured activity, a sensor child and fresh temperature readings.
3. End the workload and observe at least fifteen seconds. Confirm the child disappears, sensor request count stops increasing, temperature becomes null and the GPU reaches D3 again while CPU readings continue.
4. Capture one-second snapshots of `gpu-status.json` through this transition, adding `Elapsed` seconds, and validate with `tests/gpu-lifecycle.tests.ps1 -CapturePath <capture.json>`.

Do not use `nvidia-smi`, a sensor dump or another NVAPI/NVML reader to establish an idle baseline: the diagnostic call can itself wake the adapter. A short battery-rate comparison is secondary evidence because other applications and firmware update intervals affect it.

The first installed-build test on ASUS ProArt P16 H7606WR / RTX 5070 Ti passed idle startup, active readings and return to D3 in Standard mode. Settings and the existing startup task were preserved. Eco hot-removal and physical sleep/resume are separate hardware checks; process isolation handles a native sensor fault but does not replace those checks.
