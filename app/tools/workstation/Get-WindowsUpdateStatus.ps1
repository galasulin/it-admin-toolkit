param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
function Row($k, $v, $st = '') { [pscustomobject]@{ (T 'בדיקה' 'Check') = $k; (T 'ערך' 'Value') = "$v"; Status = $st } }
$cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
$ver = $cv.DisplayVersion; if (-not $ver) { $ver = $cv.ReleaseId }
$cap = (Get-CimInstance Win32_OperatingSystem).Caption -replace '[\u200e\u200f]', '' -replace '^Microsoft ', ''
Row (T 'גרסה' 'Version') "$cap $ver (Build $($cv.CurrentBuild).$($cv.UBR))"
$hf = Get-HotFix -ErrorAction SilentlyContinue | Where-Object { $_.InstalledOn } | Sort-Object InstalledOn -Descending | Select-Object -First 1
if ($hf) {
    $age = [int]((Get-Date) - $hf.InstalledOn).TotalDays
    $st = 'ok'; if ($age -gt 60) { $st = 'crit' } elseif ($age -gt 35) { $st = 'warn' }
    Row (T 'עדכון אחרון שהותקן' 'Last installed update') (T "$($hf.HotFixID) · $($hf.InstalledOn.ToString('dd/MM/yyyy')) · לפני $age ימים" "$($hf.HotFixID) · $($hf.InstalledOn.ToString('dd/MM/yyyy')) · $age days ago") $st
} else { Row (T 'עדכון אחרון שהותקן' 'Last installed update') (T 'לא נמצא' 'Not found') 'warn' }
foreach ($s in 'wuauserv', 'bits', 'cryptsvc', 'UsoSvc') {
    $svc = Get-Service $s -ErrorAction SilentlyContinue
    if ($svc) {
        $st = 'ok'; if ($svc.StartType -eq 'Disabled') { $st = 'crit' }
        Row (T "שירות $s" "Service $s") "$($svc.Status) · $($svc.StartType)" $st
    }
}
$pol = Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' -ErrorAction SilentlyContinue
if ($pol.WUServer) { Row (T 'שרת WSUS' 'WSUS server') $pol.WUServer 'check' } else { Row (T 'שרת WSUS' 'WSUS server') (T 'אין (עדכונים ישירות מ-Microsoft)' 'None (updates come directly from Microsoft)') }
$au = Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU' -ErrorAction SilentlyContinue
if ($au.NoAutoUpdate -eq 1) { Row (T 'מדיניות' 'Policy') (T 'עדכונים אוטומטיים כבויים ב-GPO' 'Automatic updates are turned off by GPO') 'warn' }
if ($pol.TargetReleaseVersionInfo) { Row (T 'גרסת יעד נעולה (GPO)' 'Pinned target version (GPO)') $pol.TargetReleaseVersionInfo 'check' }
try {
    $sess = New-Object -ComObject Microsoft.Update.Session
    $res = $sess.CreateUpdateSearcher().Search("IsInstalled=0 and IsHidden=0 and Type='Software'")
    $n = $res.Updates.Count
    $st = 'ok'; if ($n -gt 0) { $st = 'warn' }
    $titles = @(); for ($i = 0; $i -lt [math]::Min($n, 8); $i++) { $titles += $res.Updates.Item($i).Title }
    Row (T 'עדכונים ממתינים' 'Pending updates') "$n · $($titles -join ' | ')" $st
} catch { Row (T 'עדכונים ממתינים' 'Pending updates') (T "החיפוש נכשל: $($_.Exception.Message)" "The search failed: $($_.Exception.Message)") 'warn' }
