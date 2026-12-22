param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
$bad = @(Get-CimInstance Win32_PnPEntity -ErrorAction SilentlyContinue | Where-Object { $_.ConfigManagerErrorCode -and $_.ConfigManagerErrorCode -ne 0 })
$codes = @{ 1 = (T 'לא מוגדר נכון' 'Not configured correctly'); 10 = (T 'לא מצליח להתחיל' 'Cannot start'); 18 = (T 'צריך להתקין מחדש דרייבר' 'The driver must be reinstalled'); 22 = (T 'מושבת' 'Disabled'); 24 = (T 'לא קיים / לא מחובר' 'Missing / not connected'); 28 = (T 'דרייבר לא מותקן' 'Driver not installed'); 31 = (T 'לא עובד כראוי' 'Not working properly'); 43 = (T 'Windows עצר את ההתקן' 'Windows stopped the device'); 45 = (T 'לא מחובר כרגע' 'Not connected right now') }
if ($bad.Count -eq 0) { [pscustomobject]@{ (T 'התקן' 'Device') = (T 'כל ההתקנים תקינים' 'All devices are working'); (T 'קוד' 'Code') = ''; Status = 'ok'; (T 'משמעות' 'Meaning') = ''; (T 'מזהה' 'ID') = '' }; return }
foreach ($d in $bad) {
    $c = [int]$d.ConfigManagerErrorCode
    $st = 'warn'; if ($c -in 22, 45, 24) { $st = 'check' }
    $m = $codes[$c]; if (-not $m) { $m = (T 'שגיאה' 'Error') }
    [pscustomobject]@{ (T 'התקן' 'Device') = "$($d.Name)"; (T 'קוד' 'Code') = $c; Status = $st; (T 'משמעות' 'Meaning') = $m; (T 'מזהה' 'ID') = $d.PNPDeviceID }
}
