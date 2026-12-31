# Taskbar Thermals Fix 1.2.0

[Polski](README.pl.md) · [Download](https://github.com/artllex/taskbar-thermals-fix/releases/latest) · [Report an issue](https://github.com/artllex/taskbar-thermals-fix/issues)

An independent Windows 11 x64 build of [Taskbar Thermals by Quenchh](https://github.com/Quenchh/taskbar-thermals). **No Windhawk installation, Explorer injection or private window-band calls are required.**

## Installation

Install the [.NET 8 Desktop Runtime x64](https://dotnet.microsoft.com/download/dotnet/8.0). Choose one package from Releases.

- **Existing installation** — run `TaskbarThermalsFix-1.2.0-Setup.exe` and select the existing TaskbarThermals.exe. Supports the official framework-dependent 1.1.0 build and known local.7 and local.8 builds. Unknown executables are rejected. The installer backs up the app, preserves its location and existing startup task, and disables only the legacy compatibility module it previously installed. It does not uninstall Windhawk. If you installed a separate copy of the mod manually, disable that copy yourself.
- **New installation** — extract `TaskbarThermals-1.2.0-win-x64.zip` to a permanent folder and run TaskbarThermals.exe. Right-click the panel to enable startup. The ZIP does not replace an already running instance or migrate an old module.

The original CPU sensor requirements still apply, including [PawnIO](https://pawnio.eu) and administrator rights. Compare downloads against SHA256SUMS.txt. To undo an installer update, uninstall **Taskbar Thermals Fix** from Windows Settings. The original backup is in `%ProgramData%\TaskbarThermalsFix`. A later replacement executable is preserved.

## Behavior and limitations

The panel draws into a layered child of the primary taskbar. The form still owns the tray icon and menus. If the taskbar rejects the child, the old floating overlay is used and Start can cover it. Explorer's taskbar hierarchy is not a supported extension API and may change with Windows updates. Multiple monitors, mixed DPI and a live Explorer restart need additional testing.

The Windows clipping tool is excluded from fullscreen detection. [GPU monitoring](docs/gpu-monitoring.md) waits for power and activity before reading sensors. GPU values and related alerts may be unavailable when idle or when Windows counters are unavailable.

## Build and verification

Use .NET SDK 8.0.426, PowerShell 7 and Inno Setup 6 on Windows x64. Run `./scripts/build.ps1`, `./tests/installer.tests.ps1` and `./tests/package.tests.ps1`. Build outputs are in dist. To verify the panel, open Start, watch it update, dismiss Start, and try Win+Shift+S followed by Escape.

[MIT](LICENSE) · [Upstream MIT license](vendor/TaskbarThermals/LICENSE) · [Third-party notices](THIRD-PARTY-NOTICES.md)
