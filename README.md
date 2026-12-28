# Taskbar Thermals Fix

[Polski](README.pl.md) · [Download](https://github.com/artllex/taskbar-thermals-fix/releases/latest) · [Report an issue](https://github.com/artllex/taskbar-thermals-fix/issues)

Keep the Windows 11 temperature panel visible and let an unused GPU sleep. Version **1.1.0** includes the GPU power-saving update, the Start menu compatibility mod and the screen capture fixes.

This independent project extends [Taskbar Thermals by Quenchh](https://github.com/Quenchh/taskbar-thermals). It is not an official Quenchh or Windhawk release.

## Download and install

1. Install **Taskbar Thermals** and the standard, non-portable **x64 Windhawk** installation.
2. Download `TaskbarThermalsFix-1.1.0-Setup.exe` from [Releases](https://github.com/artllex/taskbar-thermals-fix/releases/latest).
3. Choose **Recommended: GPU power saving and all taskbar fixes** and select the existing `TaskbarThermals.exe`. An upgrade can remember your previous component selection; choose the recommended option to include the GPU fix.
4. The installer backs up the application and restarts it. Existing display preferences, history, logs, startup configuration and unrelated Windhawk mods are preserved.

The application update supports the official framework-dependent **Taskbar Thermals 1.1.0**, documented `1.1.0-local.7` builds and the GPU-safe `1.1.0-local.8` build. Unknown executables and standalone builds are rejected. Select **Start menu compatibility only** to install the Windhawk mod without updating an unsupported application.

The application requires **.NET 8 Desktop Runtime x64**. The alternative `TaskbarThermals-1.1.0-local.8-win-x64.zip` contains the patched application and licenses; it does not create an autostart entry or install the Windhawk mod.

## Changes

| Situation | Result |
| --- | --- |
| NVIDIA is idle or asleep | Its hardware sensors are not opened or polled; no stale temperature is shown |
| GPU activity resumes | Windows counters detect activity and temperature readings resume |
| GPU activity stops | The sensor reader exits, allowing the GPU to sleep while CPU monitoring continues |
| A native GPU sensor call crashes during device changes | The separate reader process can fail without terminating the CPU panel |
| Start or screen capture covers the panel | The existing Windhawk and application compatibility fixes keep it visible |

The GPU gate uses passive Windows device power state and adapter-specific GPU Engine counters, rather than using NVIDIA sensor calls to check whether the GPU is asleep. It applies on battery and AC. See [GPU monitoring and verification](docs/gpu-monitoring.md).

The Windhawk mod uses private Windows window-band interfaces, so compatibility with future Windows builds needs checking. Background: [ADeltaX's window-band research](https://blog.adeltax.com/window-z-order-in-windows-10/).

## Startup and removal

An existing Taskbar Thermals startup continues to launch the same application path after logon. Keep Windhawk startup enabled for the window-band mod. The installer does not add a second autostart entry or change the existing trigger.

Uninstall through **Windows Settings → Apps → Installed apps → Taskbar Thermals Fix**. The uninstaller restores the previous mod and, if unchanged since this installation, the backed-up application. A newer user-installed executable is preserved and the original backup remains in `%ProgramData%\TaskbarThermalsFix`.

## Validation

- The installed application was tested on ASUS ProArt P16 H7606WR / RTX 5070 Ti: idle startup without sensor polling, fresh readings during an actual Direct3D11 task, return to D3 sleep, and continued CPU readings. Ten hardware lifecycle checks passed; the user confirmed the panel remained visible.
- The installer backend is tested with isolated files and HKCU keys: installation, upgrade, backup restoration, unsupported executable rejection and preservation of newer user files.
- Release checks verify checksums, identical application binaries in ZIP/installer payload, copyright notices, license texts and exact source references for MPL dependencies.
- Startup configuration was verified. A physical reboot/logon, sleep/resume and Eco hot-removal are separate hardware checks and have not been claimed as tested.

## Build

Windows x64, **.NET SDK 8.0.426** (pinned in `global.json`), **Windhawk 1.7.3** including compiler/SDK, and **Inno Setup 6**:

```powershell
.\scripts\build.ps1
.\tests\installer.tests.ps1
.\tests\package.tests.ps1
```

Use `-Dotnet`, `-WindhawkPath` or `-InnoCompiler` to select tools. Dependency versions/hashes are locked in `vendor/TaskbarThermals/packages.lock.json`. Output: installer, application ZIP and `SHA256SUMS.txt` in `dist/`.

## License and attribution

Our compatibility mod, installer and new code use **MIT**, copyright 2026 artllex: [LICENSE](LICENSE). The application retains **Quenchh's MIT license and copyright**, based on upstream commit `23207757799d2df6d22f2a42825cea81404ccbde`.

Unmodified libraries retain their own licenses, including **MPL-2.0**. Both binary distributions contain dependency notices, exact source references and license texts. See [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md). Windhawk itself is installed separately and is not redistributed here.
