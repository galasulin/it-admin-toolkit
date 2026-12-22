param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
$os   = Get-CimInstance Win32_OperatingSystem
$cs   = Get-CimInstance Win32_ComputerSystem
$bios = Get-CimInstance Win32_BIOS
$cpu  = Get-CimInstance Win32_Processor | Select-Object -First 1
$cv   = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue
$ver  = $cv.DisplayVersion; if (-not $ver) { $ver = $cv.ReleaseId }
$up   = (Get-Date) - $os.LastBootUpTime
$rows = [ordered]@{
    (T 'שם מחשב' 'Computer name')          = $env:COMPUTERNAME
    (T 'מערכת הפעלה' 'Operating system')      = ($os.Caption -replace '[\u200e\u200f]', '')
    (T 'גרסה' 'Version')             = $ver
    'Build'            = "$($os.BuildNumber).$($cv.UBR)"
    (T 'ארכיטקטורה' 'Architecture')       = $os.OSArchitecture
    (T 'יצרן' 'Manufacturer')             = $cs.Manufacturer
    (T 'דגם' 'Model')              = $cs.Model
    (T 'מספר סריאלי' 'Serial number')      = $bios.SerialNumber
    'BIOS'             = "$($bios.SMBIOSBIOSVersion) ($($bios.ReleaseDate))"
    (T 'מעבד' 'Processor')             = "$($cpu.Name)".Trim()
    (T 'ליבות / Threads' 'Cores / threads')  = "$($cpu.NumberOfCores) / $($cpu.NumberOfLogicalProcessors)"
    (T 'זיכרון (GB)' 'Memory (GB)')      = [math]::Round($cs.TotalPhysicalMemory / 1GB, 1)
    (T 'זיכרון פנוי (GB)' 'Free memory (GB)') = [math]::Round($os.FreePhysicalMemory / 1MB, 1)
    (T 'דומיין' 'Domain')           = $cs.Domain
    (T 'משתמש מחובר' 'Signed-in user')      = $cs.UserName
    (T 'הפעלה אחרונה' 'Last start')     = $os.LastBootUpTime.ToString('dd/MM/yyyy HH:mm')
    (T 'זמן פעילות' 'Uptime')       = ((T '{0} ימים, {1} שעות' '{0} days, {1} hours') -f $up.Days, $up.Hours)
    (T 'תאריך התקנה' 'Installed on')      = $os.InstallDate.ToString('dd/MM/yyyy')
}
foreach ($k in $rows.Keys) { [pscustomobject]@{ (T 'שדה' 'Field') = $k; (T 'ערך' 'Value') = "$($rows[$k])" } }
