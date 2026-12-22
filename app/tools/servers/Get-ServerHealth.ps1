param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
$warn = 20; if ($P.DiskWarn) { $warn = [int]$P.DiskWarn }
$crit = 10; if ($P.DiskCrit) { $crit = [int]$P.DiskCrit }
function Emit($c, $i, $s, $d) { [pscustomobject]@{ (T 'קטגוריה' 'Category') = $c; (T 'פריט' 'Item') = $i; Status = $s; (T 'פרטים' 'Details') = "$d" } }

$os = Get-CimInstance Win32_OperatingSystem
$up = (Get-Date) - $os.LastBootUpTime
$st = 'ok'; if ($up.TotalDays -gt 60) { $st = 'warn' }
Emit (T 'מערכת' 'System') (T 'זמן פעילות' 'Uptime') $st ((T "{0} ימים (מאז {1})" "{0} days (since {1})") -f [int]$up.TotalDays, $os.LastBootUpTime.ToString('dd/MM/yyyy HH:mm'))
$memPct = [math]::Round(($os.TotalVisibleMemorySize - $os.FreePhysicalMemory) / $os.TotalVisibleMemorySize * 100)
$st = 'ok'; if ($memPct -gt 95) { $st = 'crit' } elseif ($memPct -gt 85) { $st = 'warn' }
Emit (T 'מערכת' 'System') (T 'ניצול זיכרון' 'Memory use') $st (T "$memPct% מתוך $([math]::Round($os.TotalVisibleMemorySize/1MB)) GB" "$memPct% of $([math]::Round($os.TotalVisibleMemorySize/1MB)) GB")
$cpu = [math]::Round((Get-CimInstance Win32_Processor | Measure-Object LoadPercentage -Average).Average)
$st = 'ok'; if ($cpu -gt 90) { $st = 'warn' }
Emit (T 'מערכת' 'System') (T 'ניצול מעבד (רגעי)' 'CPU use (right now)') $st "$cpu%"

foreach ($d in Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3') {
    if (-not $d.Size) { continue }
    $pct = [math]::Round($d.FreeSpace / $d.Size * 100, 1)
    $st = 'ok'; if ($pct -lt $crit) { $st = 'crit' } elseif ($pct -lt $warn) { $st = 'warn' }
    Emit (T 'דיסק' 'Disk') "$($d.DeviceID) $($d.VolumeName)".Trim() $st ((T "{0}% פנוי · {1} מתוך {2} GB" "{0}% free · {1} of {2} GB") -f $pct, [math]::Round($d.FreeSpace/1GB,1), [math]::Round($d.Size/1GB))
}

$ignore = 'gupdate|edgeupdate|MapsBroker|RemoteRegistry|sppsvc|tiledatamodelsvc|CDPSvc|WbioSrvc|ShellHWDetection|TrustedInstaller|BITS|wuauserv|UsoSvc|DoSvc|stisvc|GoogleUpdater|clr_optimization|MSDTC|SysMain|WaaSMedicSvc|camsvc|AGMService|AGSService'
$stopped = @(Get-CimInstance Win32_Service -Filter "StartMode='Auto' AND State<>'Running'" | Where-Object { $_.Name -notmatch $ignore })
if ($stopped.Count -eq 0) { Emit (T 'שירותים' 'Services') (T 'שירותים אוטומטיים' 'Automatic services') 'ok' (T 'כולם רצים' 'All running') }
foreach ($s in $stopped) { Emit (T 'שירותים' 'Services') $s.DisplayName 'warn' (T "מוגדר אוטומטי אבל במצב $($s.State) · $($s.Name)" "Set to automatic but currently $($s.State) · $($s.Name)") }

$pend = (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending') -or
        (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired')
if ($pend) { Emit (T 'מערכת' 'System') (T 'ממתין לאתחול' 'Pending restart') 'warn' (T 'כן, עדכונים ממתינים לאתחול' 'Yes, updates are waiting for a restart') } else { Emit (T 'מערכת' 'System') (T 'ממתין לאתחול' 'Pending restart') 'ok' (T 'לא' 'No') }

$hf = Get-HotFix -ErrorAction SilentlyContinue | Where-Object { $_.InstalledOn } | Sort-Object InstalledOn -Descending | Select-Object -First 1
if ($hf) {
    $age = [int]((Get-Date) - $hf.InstalledOn).TotalDays
    $st = 'ok'; if ($age -gt 60) { $st = 'crit' } elseif ($age -gt 35) { $st = 'warn' }
    Emit (T 'עדכונים' 'Updates') (T 'עדכון אחרון' 'Latest update') $st (T "$($hf.HotFixID) לפני $age ימים" "$($hf.HotFixID) $age days ago")
}

$ev = @(Get-WinEvent -FilterHashtable @{ LogName = 'System', 'Application'; Level = 1, 2; StartTime = (Get-Date).AddHours(-24) } -MaxEvents 1000 -ErrorAction SilentlyContinue)
$crt = @($ev | Where-Object { $_.Level -eq 1 }).Count
$st = 'ok'; if ($crt -gt 0) { $st = 'crit' } elseif ($ev.Count -gt 50) { $st = 'warn' }
$top = ($ev | Group-Object ProviderName | Sort-Object Count -Descending | Select-Object -First 3 | ForEach-Object { "$($_.Name) ($($_.Count))" }) -join ', '
Emit (T 'יומנים' 'Event logs') (T 'שגיאות ב-24 שעות' 'Errors in 24 hours') $st (T "$($ev.Count) שגיאות, $crt קריטיות · מובילים: $top" "$($ev.Count) errors, $crt critical · top sources: $top")
