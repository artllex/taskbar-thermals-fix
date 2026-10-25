[CmdletBinding()]
param([Parameter(Mandatory)][string]$CapturePath)
$ErrorActionPreference='Stop'
$rows=@(Get-Content -Raw -LiteralPath $CapturePath | ConvertFrom-Json)
$checks=0
function Assert([bool]$condition,[string]$message){
 if(!$condition){throw "FAIL: $message"}
 $script:checks++
}
Assert ($rows.Count -ge 30) 'The hardware capture must cover startup, activity and return to idle.'
$before=@($rows | Where-Object {$_.Elapsed -lt 10})
Assert ($before.Count -gt 0) 'Idle startup was captured.'
Assert (@($before | Where-Object {$_.Requests -gt 0 -or $_.WorkerPid -or $_.GpuTemp}).Count -eq 0) 'Idle startup never creates a sensor worker or stale temperature.'
$active=@($rows | Where-Object {$_.GpuTemp -gt 0 -and $_.Responses -gt 0})
Assert ($active.Count -ge 2) 'Real GPU activity produces fresh temperature responses.'
Assert (@($active | Where-Object {!$_.Allowed -or $_.PowerState -ne 1 -or $_.Load -le 0}).Count -eq 0) 'Sensor results are displayed only while this adapter is awake and busy.'
$sleeping=@($rows | Where-Object {$_.PowerState -eq 4})
Assert ($sleeping.Count -gt 0) 'The GPU returns to D3 sleep.'
Assert (@($sleeping | Where-Object {$_.Allowed -or $_.WorkerPid -or $null -ne $_.GpuTemp}).Count -eq 0) 'Sleep never retains a worker or presents a stale temperature.'
$tail=@($rows | Select-Object -Last 8)
Assert (@($tail | Where-Object {$_.PowerState -ne 4}).Count -eq 0) 'The final observation interval stays asleep.'
Assert (@($tail | Select-Object -ExpandProperty Requests -Unique).Count -eq 1) 'No sensor requests are issued during the final idle interval.'
Assert (@($tail | Where-Object {$_.CpuTemp -gt 0}).Count -eq $tail.Count) 'CPU monitoring remains live after the GPU reader stops.'
Write-Output "PASS: $checks hardware lifecycle checks"
