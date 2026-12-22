param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
function Row($check, [bool]$found, $detail) {
    $st = 'ok'; if ($found) { $st = 'warn' }
    $f = (T 'לא' 'No'); if ($found) { $f = (T 'כן' 'Yes') }
    [pscustomobject]@{ (T 'בדיקה' 'Check') = $check; (T 'נדרש אתחול' 'Restart needed') = $f; Status = $st; (T 'פרטים' 'Details') = $detail }
}
Row 'Component Based Servicing' (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending') (T 'התקנת עדכונים או רכיבים' 'Updates or components being installed')
Row 'Windows Update' (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') (T 'עדכונים שהותקנו' 'Installed updates')
$pfro = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' -Name PendingFileRenameOperations -ErrorAction SilentlyContinue).PendingFileRenameOperations
Row (T 'קבצים שממתינים להחלפה' 'Files waiting to be replaced') ([bool]$pfro) ((T "{0} רשומות" "{0} entries") -f @($pfro | Where-Object { $_ }).Count)
$a = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\ComputerName\ActiveComputerName').ComputerName
$b = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\ComputerName\ComputerName').ComputerName
Row (T 'שינוי שם מחשב' 'Computer rename') ($a -ne $b) (T "נוכחי: $a · אחרי אתחול: $b" "Current: $a · after restart: $b")
try {
    $ccm = Invoke-CimMethod -Namespace root\ccm\ClientSDK -ClassName CCM_ClientUtilities -MethodName DetermineIfRebootPending -ErrorAction Stop
    Row 'SCCM' ([bool]$ccm.RebootPending) (T 'סוכן ConfigMgr' 'ConfigMgr agent')
} catch { Write-Verbose 'ConfigMgr agent is not installed' }
$os = Get-CimInstance Win32_OperatingSystem
[pscustomobject]@{ (T 'בדיקה' 'Check') = (T 'הפעלה אחרונה' 'Last start'); (T 'נדרש אתחול' 'Restart needed') = ''; Status = ''; (T 'פרטים' 'Details') = $os.LastBootUpTime.ToString('dd/MM/yyyy HH:mm') }
