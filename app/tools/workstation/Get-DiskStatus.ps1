param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
$warn = 20; if ($P.DiskWarn) { $warn = [int]$P.DiskWarn }
$crit = 10; if ($P.DiskCrit) { $crit = [int]$P.DiskCrit }
foreach ($d in Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3') {
    if (-not $d.Size) { continue }
    $pct = [math]::Round($d.FreeSpace / $d.Size * 100, 1)
    $st = 'ok'; if ($pct -lt $crit) { $st = 'crit' } elseif ($pct -lt $warn) { $st = 'warn' }
    [pscustomobject]@{
        (T 'סוג' 'Type') = (T 'כונן' 'Drive'); (T 'שם' 'Name') = "$($d.DeviceID) $($d.VolumeName)".Trim()
        (T 'גודל GB' 'Size GB') = [math]::Round($d.Size / 1GB, 1); (T 'פנוי GB' 'Free GB') = [math]::Round($d.FreeSpace / 1GB, 1); (T 'פנוי %' 'Free %') = $pct
        Status = $st; (T 'פרטים' 'Details') = $d.FileSystem
    }
}
try {
    foreach ($pd in Get-PhysicalDisk -ErrorAction Stop) {
        $st = 'ok'
        if ("$($pd.HealthStatus)" -eq 'Warning') { $st = 'warn' } elseif ("$($pd.HealthStatus)" -ne 'Healthy') { $st = 'crit' }
        $extra = ''
        try {
            $rc = $pd | Get-StorageReliabilityCounter -ErrorAction Stop
            $extra = (T "טמפ' $($rc.Temperature)°C · שגיאות קריאה $($rc.ReadErrorsTotal) · בלאי $($rc.Wear)%" "Temp $($rc.Temperature)°C · read errors $($rc.ReadErrorsTotal) · wear $($rc.Wear)%")
        } catch { $extra = (T 'מוני SMART לא זמינים' 'SMART counters are not available') }
        [pscustomobject]@{
            (T 'סוג' 'Type') = (T 'דיסק פיזי' 'Physical disk'); (T 'שם' 'Name') = $pd.FriendlyName
            (T 'גודל GB' 'Size GB') = [math]::Round($pd.Size / 1GB, 1); (T 'פנוי GB' 'Free GB') = ''; (T 'פנוי %' 'Free %') = ''
            Status = $st; (T 'פרטים' 'Details') = ("$($pd.MediaType) · $($pd.BusType) · $($pd.HealthStatus) $extra").Trim()
        }
    }
} catch { Write-Error (T "מצב הדיסקים הפיזיים לא נקרא: $($_.Exception.Message)" "Physical disk health could not be read: $($_.Exception.Message)") }
