param([string]$Payload=(Join-Path (Split-Path -Parent $PSScriptRoot) 'build\payload-1.2'), [string]$PreviousApplication)
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$testRoot=Join-Path $env:TEMP ('thermals-fix-test-'+[Guid]::NewGuid().ToString('N'))
$registry='HKCU:\Software\TaskbarThermalsFixTests\'+[Guid]::NewGuid().ToString('N')+'\Mods'
$key=Join-Path $registry 'local@taskbar-thermals-start'
$windhawk=Join-Path $testRoot 'Windhawk'
$state=Join-Path $testRoot 'State'
$app=Join-Path $testRoot 'TaskbarThermals.exe'
$powershell=(Get-Command powershell.exe).Source
New-Item -ItemType Directory -Path $state -Force | Out-Null
$checks=0
function Check($ok,$message){if(!$ok){throw $message};$script:checks++}
function Backend($action,$patch=$false,$expect=0){
 $args=@('-NoProfile','-ExecutionPolicy','Bypass','-File',(Join-Path $root 'installer\Apply-Fix.ps1'),'-Action',$action,'-PackageRoot',$Payload,'-StateRoot',$state,'-WindhawkData',$windhawk,'-RegistryRoot',$registry,'-NoRestart')
 if($patch){$args+=@('-ApplicationPath',$app)}
 $output=& $powershell @args 2>&1
 if($LASTEXITCODE -ne $expect){throw "Backend $action exit=$LASTEXITCODE expected=$expect`n$output"}
}
try {
 Copy-Item -LiteralPath (Join-Path $Payload 'TaskbarThermals.exe') -Destination $app
 $originalHash=(Get-FileHash $app).Hash
 Backend Install $true
 Check (!(Test-Path $key)) 'New installation registered a module.'
 Check (!(Test-Path $windhawk)) 'New installation created a Windhawk folder.'
 Backend Install $true
 Check ((Get-FileHash (Join-Path $state 'original-TaskbarThermals.exe')).Hash -eq $originalHash) 'Upgrade changed the backup.'
 Backend Remove
 Check (!(Test-Path (Join-Path $state 'state.json'))) 'Unexpected retained state.'
 Check ((Get-FileHash $app).Hash -eq $originalHash) 'Uninstall did not restore the executable.'

 # Simulate the module installed by 1.0/1.1 and a pre-existing, disabled custom module.
 New-Item -ItemType Directory -Path (Join-Path $windhawk 'Engine\Mods\64'),(Join-Path $windhawk 'ModsSource') -Force | Out-Null
 New-Item -Path $key -Force | Out-Null
 $managed='local@taskbar-thermals-start_1.0.0_00000000_fix.dll'
 New-ItemProperty $key -Name Disabled -PropertyType DWord -Value 0 | Out-Null
 New-ItemProperty $key -Name LibraryFileName -PropertyType String -Value $managed | Out-Null
 $old=@{Schema=1;CreatedDlls=@($managed);ModExisted=$true;SourceExisted=$true;AppPatched=$true;ApplicationPath=$app;InstalledAppHash=$originalHash;ModValues=@(
  @{Name='Disabled';Value=1;Kind='DWord'},@{Name='LibraryFileName';Value='previous.dll';Kind='String'})}
 $old | ConvertTo-Json -Depth 6 | Set-Content (Join-Path $state 'state.json')
 Copy-Item $app (Join-Path $state 'original-TaskbarThermals.exe')
 Set-Content (Join-Path $state 'original-mod.wh.cpp') 'previous source'
 Backend Install $true
 Check ((Get-ItemProperty $key).Disabled -eq 1) 'Managed module was not disabled.'
 Backend Remove
 Check ((Get-ItemProperty $key).LibraryFileName -eq 'previous.dll') 'Previous module was not restored.'
 Check ((Get-Content (Join-Path $windhawk 'ModsSource\local@taskbar-thermals-start.wh.cpp')) -eq 'previous source') 'Previous source was not restored.'
 Set-Content -LiteralPath $app -Value 'unknown application version'
 Backend Install $true 1
 Check ((Get-Content $app -Raw).Trim() -eq 'unknown application version') 'Unsupported application was overwritten.'
 Check ((Get-ItemProperty $key).LibraryFileName -eq 'previous.dll') 'Validation failure changed the previous mod.'

 Copy-Item -LiteralPath (Join-Path $Payload 'TaskbarThermals.exe') -Destination $app -Force
 Backend Install $true
 Set-Content -LiteralPath $app -Value 'newer user-installed application'
 Backend Remove
 Check ((Get-Content $app -Raw).Trim() -eq 'newer user-installed application') 'Uninstall overwrote a newer application.'
 Check (Test-Path -LiteralPath (Join-Path $state 'original-TaskbarThermals.exe')) 'Uninstall discarded the retained application backup.'

 if($PreviousApplication){
  # Use an actual earlier supported executable, not a duplicate of the new payload.
  Copy-Item -LiteralPath (Join-Path $state 'original-TaskbarThermals.exe') -Destination $app -Force
  Backend Remove
  Copy-Item -LiteralPath $PreviousApplication -Destination $app -Force
  $previousHash=(Get-FileHash -LiteralPath $app).Hash
  $newHash=(Get-FileHash -LiteralPath (Join-Path $Payload 'TaskbarThermals.exe')).Hash
  Backend Install $true
  Check ((Get-FileHash -LiteralPath $app).Hash -eq $newHash) 'Upgrade did not install the new application.'
  Check ((Get-FileHash -LiteralPath (Join-Path $state 'original-TaskbarThermals.exe')).Hash -eq $previousHash) 'Upgrade did not preserve the previous executable.'
  Backend Install $true
  Backend Remove
  Check ((Get-FileHash -LiteralPath $app).Hash -eq $previousHash) 'Uninstall did not restore the actual previous executable.'
 }
 Write-Output "PASS: $checks installer lifecycle assertions (isolated files and HKCU registry; Windows PowerShell 5.1)."
} finally {
 if(Test-Path -LiteralPath $registry){Remove-Item -LiteralPath $registry -Recurse -Force}
 $resolved=[IO.Path]::GetFullPath($testRoot)
 $temporary=[IO.Path]::GetFullPath($env:TEMP).TrimEnd('\')+'\'
 if(!$resolved.StartsWith($temporary,[StringComparison]::OrdinalIgnoreCase)){throw 'Unsafe test cleanup path.'}
 Remove-Item -LiteralPath $resolved -Recurse -Force -ErrorAction SilentlyContinue
}
