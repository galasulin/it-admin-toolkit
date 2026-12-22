param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
$cred = $P._Cred
$cfg = $null; if ($P._ConfigPath -and (Test-Path $P._ConfigPath)) { $cfg = Get-Content $P._ConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json }
$src = "$($P.Computers)".Trim()
$names = @()
if (-not $src -or $src -eq 'AD') {
    if (-not $cfg -or -not $cfg.DomainController) { throw (T 'לא הוגדר בקר דומיין. מגדירים אותו במסך ההגדרות, או מקלידים שמות מחשבים.' 'No domain controller is set. Add it in the settings screen, or type computer names.') }
    $a = @{ ComputerName = $cfg.DomainController; ErrorAction = 'Stop'; ScriptBlock = {
        Import-Module ActiveDirectory
        Get-ADComputer -Filter 'Enabled -eq $true' -Properties LastLogonDate | Where-Object { $_.LastLogonDate -gt (Get-Date).AddDays(-30) } | ForEach-Object { $_.Name }
    } }
    if ($cred) { $a.Credential = $cred }
    $names = @(Invoke-Command @a)
} else { $names = @($src -split '[,; ]+' | Where-Object { $_ }) }
$sb = {
    param($P)
    function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
    $os = Get-CimInstance Win32_OperatingSystem; $cs = Get-CimInstance Win32_ComputerSystem; $b = Get-CimInstance Win32_BIOS
    $cpu = Get-CimInstance Win32_Processor | Select-Object -First 1; $c = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'"
    $cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $ver = $cv.DisplayVersion; if (-not $ver) { $ver = $cv.ReleaseId }
    $disk = (T 'לא ידוע' 'Unknown'); $pd = Get-PhysicalDisk -ErrorAction SilentlyContinue | Select-Object -First 1; if ($pd) { $disk = "$($pd.MediaType)" }
    [pscustomobject]@{
        (T 'מחשב' 'Computer') = $env:COMPUTERNAME; (T 'משתמש' 'User') = $cs.UserName; (T 'יצרן' 'Manufacturer') = $cs.Manufacturer; (T 'דגם' 'Model') = $cs.Model; (T 'סריאלי' 'Serial') = $b.SerialNumber
        (T 'מעבד' 'Processor') = "$($cpu.Name)".Trim(); (T 'זיכרון GB' 'Memory GB') = [math]::Round($cs.TotalPhysicalMemory / 1GB); (T 'סוג דיסק' 'Disk type') = $disk
        (T 'C: גודל GB' 'C: size GB') = [math]::Round($c.Size / 1GB); (T 'C: פנוי GB' 'C: free GB') = [math]::Round($c.FreeSpace / 1GB, 1)
        (T 'מערכת' 'System') = $os.Caption -replace '[\u200e\u200f]', '' -replace 'Microsoft ', ''; (T 'גרסה' 'Version') = $ver; 'Build' = "$($os.BuildNumber).$($cv.UBR)"
        (T 'הפעלה אחרונה' 'Last start') = $os.LastBootUpTime.ToString('dd/MM/yyyy'); Status = 'ok'
    }
}
$a = @{ ComputerName = $names; ScriptBlock = $sb; ArgumentList = @(, @{ Lang = $P.Lang }); ThrottleLimit = 24; ErrorAction = 'SilentlyContinue'; ErrorVariable = 'errs' }
if ($cred) { $a.Credential = $cred }
$res = @(Invoke-Command @a)
$res
$ok = @($res | ForEach-Object { "$($_.PSComputerName)".ToLower() })
foreach ($n in $names) {
    if ($ok -notcontains $n.ToLower()) {
        [pscustomobject]@{ (T 'מחשב' 'Computer') = $n; (T 'משתמש' 'User') = ''; (T 'יצרן' 'Manufacturer') = ''; (T 'דגם' 'Model') = ''; (T 'סריאלי' 'Serial') = ''; (T 'מעבד' 'Processor') = ''; (T 'זיכרון GB' 'Memory GB') = ''; (T 'סוג דיסק' 'Disk type') = ''; (T 'C: גודל GB' 'C: size GB') = ''; (T 'C: פנוי GB' 'C: free GB') = ''; (T 'מערכת' 'System') = ''; (T 'גרסה' 'Version') = ''; 'Build' = ''; (T 'הפעלה אחרונה' 'Last start') = ''; Status = 'unreachable' }
    }
}
