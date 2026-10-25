Taskbar Thermals 1.1.0-local.8 — GPU power-saving update

Windows 11 x64. Requires Microsoft .NET 8 Desktop Runtime (x64):
https://dotnet.microsoft.com/en-us/download/dotnet/8.0

This is a framework-dependent application bundle, not an installer.
For automatic backup and integration with the Windhawk taskbar fixes,
use TaskbarThermalsFix-1.1.0-Setup.exe and choose the recommended full
installation. Taskbar Thermals and Windhawk must already be installed.

The CPU panel keeps working while an unused GPU sleeps. GPU sensors
are read only when Windows confirms that the adapter is awake and busy.
No current temperature is displayed for a sleeping or idle GPU.

An existing Taskbar Thermals autostart continues to use its original
application path. This ZIP does not add or change autostart entries.
Keep all license and notice files with this executable when sharing it.

Project and source: https://github.com/Artllex/taskbar-thermals-fix
Original Taskbar Thermals: https://github.com/Quenchh/taskbar-thermals

New code: MIT, Copyright (c) 2026 Artllex, see LICENSE.
Original application: MIT, Copyright (c) 2026 Quenchh,
see TaskbarThermals-LICENSE.txt.
Libraries retain their own licenses, including MPL-2.0. Their source
locations and exact versions are in DEPENDENCY-NOTICES.md; license
texts are in licenses/. No dependency source has been modified.
