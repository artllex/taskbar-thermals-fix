# Windows PowerShell 5.1 compatible. The graphical installer supplies elevation.
[CmdletBinding()]
param(
 [ValidateSet('Install','Remove')][string]$Action='Install',
 [string]$PackageRoot=$PSScriptRoot,
 [string]$StateRoot=(Join-Path $env:ProgramData 'TaskbarThermalsFix'),
 [string]$WindhawkData=(Join-Path $env:ProgramData 'Windhawk'),
 [string]$RegistryRoot='HKLM:\SOFTWARE\Windhawk\Engine\Mods',
 [string]$ApplicationPath,
 [switch]$NoRestart
)
$ErrorActionPreference='Stop'
$modId='local@taskbar-thermals-start'
$key=Join-Path $RegistryRoot $modId
$stateFile=Join-Path $StateRoot 'state.json'
if(!$ApplicationPath -and !$NoRestart){
 $task=Get-ScheduledTask -TaskName TaskbarThermals -ErrorAction SilentlyContinue
 if($task){$ApplicationPath=@($task.Actions)[0].Execute}
}
function Write-Reg($path,$items) {
 New-Item -Path $path -Force | Out-Null
 foreach($v in $items){New-ItemProperty -LiteralPath $path -Name $v.Name -PropertyType $v.Kind -Value $v.Value -Force | Out-Null}
}
function Save-State($state) {
 $temporary=Join-Path $StateRoot 'state.tmp'
 $state | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $temporary -Encoding UTF8
 Move-Item -LiteralPath $temporary -Destination $stateFile -Force
}
function Restart-Thermals {
 if($NoRestart){return}
 $task=Get-ScheduledTask -TaskName TaskbarThermals -ErrorAction SilentlyContinue
 if($task -and $task.State -ne 'Disabled'){Start-ScheduledTask -TaskName TaskbarThermals}
 elseif($ApplicationPath -and (Test-Path -LiteralPath $ApplicationPath)){Start-Process -FilePath $ApplicationPath -WindowStyle Hidden}
}
function Stop-Thermals {
 if($NoRestart){return}
 Stop-ScheduledTask -TaskName TaskbarThermals -ErrorAction SilentlyContinue
 $running=@(Get-Process TaskbarThermals -ErrorAction SilentlyContinue)
 foreach($process in $running){if(!$process.CloseMainWindow()){} }
 foreach($process in $running){if(!$process.WaitForExit(3000)){Stop-Process -Id $process.Id -Force -ErrorAction Stop}}
}
function Copy-App($from,$to) {
 # Renaming a mapped executable avoids overwriting an image still held by a scanner.
 $retired=$to+'.thermals-fix-old'
 if(Test-Path -LiteralPath $retired){Remove-Item -LiteralPath $retired -Force}
 if(Test-Path -LiteralPath $to){Move-Item -LiteralPath $to -Destination $retired}
 try {Copy-Item -LiteralPath $from -Destination $to -Force}
 catch {if(Test-Path -LiteralPath $retired){Move-Item -LiteralPath $retired -Destination $to -Force};throw}
 Remove-Item -LiteralPath $retired -Force -ErrorAction SilentlyContinue
}
function Is-ManagedMod($state) {
 if(!$state.CreatedDlls -or !(Test-Path -LiteralPath $key)){return $false}
 $current=(Get-ItemProperty -LiteralPath $key).LibraryFileName
 return ($current -like 'local@taskbar-thermals-start_*_fix.dll' -and $current -in $state.CreatedDlls)
}
function Restore-LegacyMod($state) {
 if(!(Is-ManagedMod $state)){return}
 if(!(Test-Path -LiteralPath (Join-Path $WindhawkData 'ModsSource'))){return}
 foreach($file in @($state.CreatedDlls)){
  $candidate=Join-Path (Join-Path $WindhawkData 'Engine\Mods\64') ([IO.Path]::GetFileName($file))
  if([IO.Path]::GetFileName($file) -notlike 'local@taskbar-thermals-start_*_fix.dll'){throw 'Invalid managed DLL name in state.'}
  Remove-Item -LiteralPath $candidate -Force -ErrorAction SilentlyContinue
 }
 $source=Join-Path $WindhawkData ('ModsSource\'+$modId+'.wh.cpp')
 if($state.SourceExisted){Copy-Item -LiteralPath (Join-Path $StateRoot 'original-mod.wh.cpp') -Destination $source -Force}
 else {Remove-Item -LiteralPath $source -Force -ErrorAction SilentlyContinue}
 if($state.ModExisted){
  # This module has no user settings subkeys. Restore its original root values exactly.
  if(Test-Path -LiteralPath $key){Remove-Item -LiteralPath $key -Recurse -Force}
  Write-Reg $key $state.ModValues
 } elseif(Test-Path -LiteralPath $key){Remove-Item -LiteralPath $key -Recurse -Force}
}
$backup=Join-Path $StateRoot 'original-TaskbarThermals.exe'
try {
 $existingState=Test-Path -LiteralPath $stateFile
 if($existingState){$state=Get-Content -LiteralPath $stateFile -Raw | ConvertFrom-Json}
 if($Action -eq 'Remove'){
  if(!$existingState){return}
  $ApplicationPath=$state.ApplicationPath
  if($state.AppPatched -and (Test-Path -LiteralPath $ApplicationPath) -and (Get-FileHash -LiteralPath $ApplicationPath).Hash -ne $state.InstalledAppHash){
   Write-Warning 'Application changed. Preserving it and its original backup.'
   return
  }
  if($state.AppPatched){
   if(!(Test-Path -LiteralPath $backup)){throw 'Backup missing.'}
   Stop-Thermals
   try {Copy-App $backup $ApplicationPath} finally {Restart-Thermals}
  }
  Restore-LegacyMod $state
  Remove-Item -LiteralPath $stateFile -Force
  foreach($name in @('original-mod.wh.cpp','original-TaskbarThermals.exe')){
   Remove-Item -LiteralPath (Join-Path $StateRoot $name) -Force -ErrorAction SilentlyContinue
  }
  return
 }
 $manifest=Get-Content -LiteralPath (Join-Path $PackageRoot 'manifest.json') -Raw | ConvertFrom-Json
 foreach($entry in $manifest.Files){
  if([IO.Path]::GetFileName($entry.Name) -ne $entry.Name){throw 'Invalid payload name.'}
  if((Get-FileHash -LiteralPath (Join-Path $PackageRoot $entry.Name) -Algorithm SHA256).Hash -ne $entry.SHA256){throw ('Payload integrity check failed: '+$entry.Name)}
 }

 if(!$existingState){
  $state=[pscustomobject]@{Schema=2;CreatedDlls=@();AppPatched=$false;ApplicationPath=$ApplicationPath;InstalledAppHash=''}
 }
  if(!$ApplicationPath -or !(Test-Path -LiteralPath $ApplicationPath) -or [IO.Path]::GetFileName($ApplicationPath) -ne 'TaskbarThermals.exe'){throw 'Choose an existing TaskbarThermals.exe for the application update.'}
  $appHash=(Get-FileHash -LiteralPath $ApplicationPath -Algorithm SHA256).Hash
  $payloadHash=($manifest.Files | Where-Object {$_.Name -eq 'TaskbarThermals.exe'}).SHA256
  $supported=@('FC0E36618ACC8C35EC12E6265C9DA3C63473E42169ED3FD805D2B647DD36966A','48ADD15552C2F337799EDED772EF1AC4E5FA51F59890519382F06DDAAED48FF3','1123A8490130C61A709191F936091337E260F3053E3BD589F8D8DB8F7944B5DF','1244D1B53CE6D070A5E05B90DF0D38F92A7E8206F23D12D03765CCBCAB47E138',$payloadHash)
  if($state.AppPatched){$supported+=@($state.InstalledAppHash)}
  if($appHash -notin $supported){throw 'Application update supports the official framework-dependent Taskbar Thermals 1.1.0 and documented local builds only. Use the application ZIP for other versions.'}
  if($state.AppPatched -and $state.ApplicationPath -ne $ApplicationPath){throw 'An application patch is already installed at another path. Uninstall it before changing the path.'}

 if(!$payloadHash){throw 'Missing application in manifest.'}
 New-Item -ItemType Directory -Path $StateRoot -Force | Out-Null
 if(!$state.AppPatched){
  if((Test-Path -LiteralPath $backup) -and (Get-FileHash -LiteralPath $backup).Hash -ne $appHash){throw 'Existing backup differs. Preserve it before reinstalling.'}
  Copy-Item -LiteralPath $ApplicationPath -Destination $backup -Force
 } elseif(!(Test-Path -LiteralPath $backup)){throw 'Original backup missing.'}
 $legacy=Is-ManagedMod $state
 $previous=Join-Path $StateRoot 'before-update.exe'
 if($appHash -ne $payloadHash){Copy-Item -LiteralPath $ApplicationPath -Destination $previous -Force}
 Stop-Thermals
 try {
  if($legacy){
   $disabled=(Get-ItemProperty -LiteralPath $key).Disabled
   Set-ItemProperty -LiteralPath $key -Name Disabled -Value 1
   if(!$NoRestart){Start-Sleep -Milliseconds 900}
  }
  if($appHash -ne $payloadHash){Copy-App (Join-Path $PackageRoot 'TaskbarThermals.exe') $ApplicationPath}
  $state.AppPatched=$true
  $state.ApplicationPath=$ApplicationPath
  $state.InstalledAppHash=$payloadHash
  Save-State $state
 } catch {
  if($appHash -ne $payloadHash){Copy-App $previous $ApplicationPath}
  if($legacy){Set-ItemProperty -LiteralPath $key -Name Disabled -Value $disabled}
  throw
 } finally {Restart-Thermals}
 Write-Output 'Taskbar Thermals Fix installed.'
} catch {
 New-Item -ItemType Directory -Path $StateRoot -Force | Out-Null
 $_ | Out-String | Set-Content -LiteralPath (Join-Path $StateRoot 'last-error.txt') -Encoding UTF8
 Write-Error $_
 exit 1
}
