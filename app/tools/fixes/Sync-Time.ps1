param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
function Emit($n, $st, $d) { [pscustomobject]@{ (T 'שלב' 'Step') = $n; Status = $st; (T 'פרטים' 'Details') = "$d" } }
$tz = Get-TimeZone
$st = 'ok'; if ($tz.Id -ne 'Israel Standard Time') { $st = 'warn' }
Emit (T 'אזור זמן' 'Time zone') $st $tz.DisplayName
if ($P.SetIsrael -in 'yes', 'כן' -and $tz.Id -ne 'Israel Standard Time') {
    try { Set-TimeZone -Id 'Israel Standard Time'; Emit (T 'שינוי אזור זמן' 'Change time zone') 'done' 'Israel Standard Time' } catch { Emit (T 'שינוי אזור זמן' 'Change time zone') 'failed' $_.Exception.Message }
}
$w = Get-Service w32time -ErrorAction SilentlyContinue
if ($w.Status -ne 'Running') { try { Start-Service w32time; Emit (T 'שירות זמן' 'Time service') 'done' (T 'הופעל' 'Started') } catch { Emit (T 'שירות זמן' 'Time service') 'failed' $_.Exception.Message } }
$out = (w32tm.exe /resync /force 2>&1 | Out-String).Trim()
Emit (T 'סנכרון שעון' 'Clock sync') $(if ($LASTEXITCODE -eq 0) { 'done' } else { 'failed' }) $out
Emit (T 'מקור הזמן' 'Time source') '' ((w32tm.exe /query /source 2>&1 | Out-String).Trim())
