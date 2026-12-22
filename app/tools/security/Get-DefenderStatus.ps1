param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
function Emit($k, $v, $s) { [pscustomobject]@{ (T 'בדיקה' 'Check') = $k; (T 'ערך' 'Value') = "$v"; Status = $s } }
try { $m = Get-MpComputerStatus -ErrorAction Stop } catch {
    $av = @(Get-CimInstance -Namespace root\SecurityCenter2 -ClassName AntiVirusProduct -ErrorAction SilentlyContinue | ForEach-Object { $_.displayName })
    Emit 'Defender' (T "לא זמין. אנטי-וירוס רשום: $($av -join ', ')" "Not available. Registered antivirus: $($av -join ', ')") 'check'; return
}
function OK([bool]$b) { if ($b) { 'ok' } else { 'crit' } }
Emit (T 'אנטי-וירוס פעיל' 'Antivirus enabled') $m.AntivirusEnabled (OK $m.AntivirusEnabled)
Emit (T 'הגנה בזמן אמת' 'Real-time protection') $m.RealTimeProtectionEnabled (OK $m.RealTimeProtectionEnabled)
Emit 'Tamper Protection' $m.IsTamperProtected $(if ($m.IsTamperProtected) { 'ok' } else { 'warn' })
$age = $m.AntivirusSignatureAge
Emit (T 'גיל חתימות (ימים)' 'Signature age (days)') (T "$age · גרסה $($m.AntivirusSignatureVersion)" "$age · version $($m.AntivirusSignatureVersion)") $(if ($age -le 2) { 'ok' } elseif ($age -le 7) { 'warn' } else { 'crit' })
$qs = $m.QuickScanEndTime
Emit (T 'סריקה מהירה אחרונה' 'Last quick scan') $(if ($qs) { $qs.ToString('dd/MM/yyyy HH:mm') } else { (T 'אף פעם' 'Never') }) $(if ($qs -and ((Get-Date) - $qs).TotalDays -le 7) { 'ok' } else { 'warn' })
Emit (T 'מצב מנוע' 'Engine mode') "$($m.AMRunningMode)" $(if ("$($m.AMRunningMode)" -match 'Normal') { 'ok' } else { 'check' })
$th = @(Get-MpThreatDetection -ErrorAction SilentlyContinue | Where-Object { $_.InitialDetectionTime -gt (Get-Date).AddDays(-30) })
if ($th.Count -eq 0) { Emit (T 'איומים ב-30 יום' 'Threats in 30 days') (T 'אין' 'None') 'ok' }
foreach ($t in $th) {
    $name = (Get-MpThreat -ThreatID $t.ThreatID -ErrorAction SilentlyContinue).ThreatName
    $txt = "$name · $($t.InitialDetectionTime.ToString('dd/MM HH:mm')) · $(@($t.Resources) -join ', ')"
    $ign = $false; foreach ($pat in @($P.IgnoreThreats)) { if ($pat -and $txt -like "*$pat*") { $ign = $true } }
    if ($ign) { Emit (T 'איום שזוהה (מוחרג ב-config)' 'Threat found (excluded in config)') $txt 'na' } else { Emit (T 'איום שזוהה' 'Threat found') $txt 'crit' }
}
