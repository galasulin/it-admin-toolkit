param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
function Emit($n, $st, $d) { [pscustomobject]@{ (T 'שלב' 'Step') = $n; Status = $st; (T 'פרטים' 'Details') = "$d" } }
$t = Get-Date
$p1 = Start-Process dism.exe -ArgumentList '/Online /Cleanup-Image /RestoreHealth /NoRestart' -Wait -PassThru -WindowStyle Hidden
$m1 = [int]((Get-Date) - $t).TotalMinutes
if ($p1.ExitCode -eq 0) { Emit 'DISM RestoreHealth' 'done' (T "$m1 דקות" "$m1 minutes") } else { Emit 'DISM RestoreHealth' 'failed' (T "קוד $($p1.ExitCode) · לוג: C:\Windows\Logs\DISM\dism.log" "Exit code $($p1.ExitCode) · log: C:\Windows\Logs\DISM\dism.log") }
$t = Get-Date
$p2 = Start-Process sfc.exe -ArgumentList '/scannow' -Wait -PassThru -WindowStyle Hidden
$m2 = [int]((Get-Date) - $t).TotalMinutes
$cbs = "$env:SystemRoot\Logs\CBS\CBS.log"
$summary = ''; $cannot = $false
try {
    # רק שורות מההרצה הזאת: היומן מכיל גם תיקונים מהרצות קודמות
    $from = $t.ToString('yyyy-MM-dd HH:mm:ss', [Globalization.CultureInfo]::InvariantCulture)
    $tail = @(Get-Content $cbs -Tail 20000 -ErrorAction Stop | Where-Object { $_ -match '\[SR\]' -and $_.Length -gt 19 -and [string]::CompareOrdinal($_.Substring(0, 19), $from) -ge 0 })
    if ($tail -match 'Cannot repair') { $cannot = $true; $summary = (T 'נמצאו קבצים שלא ניתן לתקן' 'Some files could not be repaired') }
    elseif ($tail -match 'Repairing (corrupted )?file|Repaired file') { $summary = (T 'נמצאו ותוקנו קבצים פגומים' 'Damaged files were found and repaired') }
    else { $summary = (T 'לא נמצאו בעיות' 'No problems found') }
} catch { $summary = (T "לא ניתן לקרוא את CBS.log: $($_.Exception.Message)" "CBS.log could not be read: $($_.Exception.Message)") }
$st = 'done'; if ($p2.ExitCode -ne 0) { $st = 'warn' }
if ($cannot) { $st = 'failed' }
Emit 'SFC /scannow' $st (T "$m2 דקות · $summary · קוד $($p2.ExitCode)" "$m2 minutes · $summary · exit code $($p2.ExitCode)")
Emit (T 'המלצה' 'Recommendation') '' (T 'אם תוקנו קבצים, מומלץ לאתחל את המחשב.' 'If files were repaired, restart the computer.')
