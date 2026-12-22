param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
function Emit($n, $st, $d) { [pscustomobject]@{ (T 'שלב' 'Step') = $n; Status = $st; (T 'פרטים' 'Details') = "$d" } }
$q = "$env:SystemRoot\System32\spool\PRINTERS"
$bk = "C:\ProgramData\IT-Toolkit\spool-backup\$(Get-Date -Format 'yyyyMMdd-HHmmss')"
try { Stop-Service Spooler -Force -ErrorAction Stop; Emit (T 'עצירת Spooler' 'Stop Spooler') 'done' '' } catch { Emit (T 'עצירת Spooler' 'Stop Spooler') 'failed' $_.Exception.Message; return }
Start-Sleep -Seconds 2
$files = @(Get-ChildItem $q -File -ErrorAction SilentlyContinue)
if ($files.Count -gt 0) {
    New-Item -ItemType Directory -Path $bk -Force | Out-Null
    $moved = 0
    foreach ($f in $files) { try { Move-Item $f.FullName $bk -Force -ErrorAction Stop; $moved++ } catch { $lastErr = $_.Exception.Message } }
    $st = 'done'; if ($moved -eq 0) { $st = 'failed' } elseif ($moved -lt $files.Count) { $st = 'warn' }
    Emit (T 'ניקוי התור' 'Clear the queue') $st (T "$moved מתוך $($files.Count) קבצים הועברו ל-$bk $lastErr" "$moved of $($files.Count) files were moved to $bk $lastErr")
} else { Emit (T 'ניקוי התור' 'Clear the queue') 'done' (T 'התור היה ריק' 'The queue was empty') }
try { Start-Service Spooler -ErrorAction Stop; Emit (T 'הפעלת Spooler' 'Start Spooler') 'done' '' } catch { Emit (T 'הפעלת Spooler' 'Start Spooler') 'failed' $_.Exception.Message }
$pr = @(Get-Printer -ErrorAction SilentlyContinue)
Emit (T 'מדפסות במחשב' 'Printers on this computer') '' "$($pr.Count): $((@($pr | ForEach-Object { $_.Name })) -join ', ')"
