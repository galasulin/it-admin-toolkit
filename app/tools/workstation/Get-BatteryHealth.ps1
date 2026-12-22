param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
$b = @(Get-CimInstance Win32_Battery -ErrorAction SilentlyContinue)
if ($b.Count -eq 0) { [pscustomobject]@{ (T 'סוללה' 'Battery') = (T 'אין סוללה (מחשב נייח או שרת)' 'No battery (desktop or server)'); (T 'קיבולת מקורית mWh' 'Design capacity mWh') = ''; (T 'קיבולת כיום mWh' 'Current capacity mWh') = ''; (T 'בריאות %' 'Health %') = ''; (T 'מחזורי טעינה' 'Charge cycles') = ''; Status = '' }; return }
$xml = Join-Path $env:TEMP ("battery-" + [guid]::NewGuid().ToString('N') + '.xml')
powercfg.exe /batteryreport /xml /output "$xml" | Out-Null
try {
    [xml]$r = Get-Content $xml -Raw
    foreach ($x in @($r.BatteryReport.Batteries.Battery)) {
        $des = [double]$x.DesignCapacity; $full = [double]$x.FullChargeCapacity
        $h = 0; if ($des -gt 0) { $h = [math]::Round($full / $des * 100) }
        $st = 'ok'; if ($h -lt 50) { $st = 'crit' } elseif ($h -lt 70) { $st = 'warn' }
        [pscustomobject]@{ (T 'סוללה' 'Battery') = "$($x.Manufacturer) $($x.Id)".Trim(); (T 'קיבולת מקורית mWh' 'Design capacity mWh') = $des; (T 'קיבולת כיום mWh' 'Current capacity mWh') = $full; (T 'בריאות %' 'Health %') = $h; (T 'מחזורי טעינה' 'Charge cycles') = $x.CycleCount; Status = $st }
    }
} finally { Remove-Item $xml -ErrorAction SilentlyContinue }
