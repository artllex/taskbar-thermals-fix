param([string]$Repository=(Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference='Stop'
$checks=0
function Check([bool]$ok,[string]$message){if(!$ok){throw $message};$script:checks++}
$dist=Join-Path $Repository 'dist'
$payload=Join-Path $Repository 'build\payload-1.2'
$installer=Join-Path $dist 'TaskbarThermalsFix-1.2.0-Setup.exe'
$zip=Join-Path $dist 'TaskbarThermals-1.2.0-win-x64.zip'
Check (Test-Path -LiteralPath $installer) 'Installer is missing.'
Check (Test-Path -LiteralPath $zip) 'Application ZIP is missing.'
Check (!(Test-Path (Join-Path $payload 'compatibility.dll'))) 'Legacy module included.'
$sumLines=@(Get-Content -LiteralPath (Join-Path $dist 'SHA256SUMS.txt'))
Check ($sumLines.Count -eq 2) 'Checksums must describe exactly the two release assets.'
foreach($line in $sumLines){
 Check ($line -match '^([a-f0-9]{64})  ([^/\\]+)$') 'Invalid checksum line.'
 $expected=$Matches[1];$name=$Matches[2]
 Check ((Get-FileHash -LiteralPath (Join-Path $dist $name)).Hash.ToLowerInvariant() -eq $expected) "Checksum mismatch: $name"
}
Add-Type -AssemblyName System.IO.Compression.FileSystem
$archive=[IO.Compression.ZipFile]::OpenRead($zip)
try{
 $entries=@($archive.Entries.FullName | ForEach-Object {$_.Replace('\','/')})
 foreach($required in @('TaskbarThermals.exe','LICENSE','TaskbarThermals-LICENSE.txt','THIRD-PARTY-NOTICES.md','DEPENDENCY-NOTICES.md','README.txt','licenses/MIT.txt','licenses/MPL-2.0.txt')){
  Check ($required -in $entries) "Required application/license entry missing: $required"
 }
 $entry=$archive.Entries | Where-Object {$_.FullName -eq 'TaskbarThermals.exe'} | Select-Object -First 1
 $stream=$entry.Open();$sha=[Security.Cryptography.SHA256]::Create()
 try{$hash=[BitConverter]::ToString($sha.ComputeHash($stream)).Replace('-','')}finally{$stream.Dispose();$sha.Dispose()}
 Check ($hash -eq (Get-FileHash -LiteralPath (Join-Path $payload 'TaskbarThermals.exe')).Hash) 'ZIP application differs from installer payload.'
}finally{$archive.Dispose()}
$notices=Get-Content -Raw -LiteralPath (Join-Path $payload 'DEPENDENCY-NOTICES.md')
foreach($package in @('BlackSharp.Core/1.0.7','DiskInfoToolkit/1.1.2','LibreHardwareMonitorLib/0.9.6','RAMSPDToolkit-NDD/1.4.2')){
 Check ($notices -match ([regex]::Escape($package)+' \| MPL-2.0 \| https://github.com/[^\s]+/tree/[a-f0-9]{40}')) "Missing precise MPL source reference: $package"
}
Check ((Get-Content -Raw -LiteralPath (Join-Path $payload 'TaskbarThermals-LICENSE.txt')) -match 'Copyright \(c\) 2026 Quenchh') 'Upstream copyright is missing.'
Check ((Get-Content -Raw -LiteralPath (Join-Path $Repository 'LICENSE')) -match 'Copyright \(c\) 2026 artllex') 'Project copyright is missing.'
Write-Output "PASS: $checks release package and license checks"
