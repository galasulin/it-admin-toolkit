param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
# מוריד את כלי השדרוג הרשמי של Microsoft, מוודא חתימה דיגיטלית, ומריץ אותו כמשימה מתוזמנת של SYSTEM
# (כדי שלא ייעצר כשהחיבור מרחוק נסגר). השדרוג שומר קבצים ותוכנות. המחשב יאותחל בסוף, בדרך כלל אחרי 1-2 שעות.
$target = "$($P.Target)".Trim()
if ($target -notin '10', '11') { throw (T 'צריך לבחור גרסה: 10 או 11. השדרוג לא התחיל.' 'Choose a version: 10 or 11. The upgrade was not started.') }
# תיקייה חדשה בכל הרצה, עם הרשאות למנהלים ול-SYSTEM בלבד, כדי שאף משתמש לא יוכל להחליף את הקובץ אחרי בדיקת החתימה
$dir = Join-Path $env:SystemRoot ('Temp\IT-Toolkit-upgrade-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $dir -ErrorAction Stop | Out-Null
icacls.exe $dir /inheritance:r /grant:r '*S-1-5-18:(OI)(CI)F' '*S-1-5-32-544:(OI)(CI)F' | Out-Null
if ($LASTEXITCODE -ne 0) { throw (T 'לא ניתן להגביל את ההרשאות של תיקיית ההורדה. השדרוג לא התחיל.' 'The download folder could not be restricted. The upgrade was not started.') }
function Emit($n, $s, $d) { [pscustomobject]@{ (T 'שלב' 'Step') = $n; Status = $s; (T 'פרטים' 'Details') = "$d" } }
if ($target -eq '11') {
    $url = 'https://go.microsoft.com/fwlink/?linkid=2171764'; $exe = Join-Path $dir 'Windows11InstallationAssistant.exe'
    $args2 = "/QuietInstall /SkipEULA /Auto Upgrade /NoRestartUI /CopyLogs $dir\logs"
} else {
    $url = 'https://go.microsoft.com/fwlink/?LinkID=799445'; $exe = Join-Path $dir 'Windows10UpdateAssistant.exe'
    $args2 = "/quietinstall /skipeula /auto upgrade /copylogs $dir\logs"
}
$free = [math]::Round((Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'").FreeSpace / 1GB, 1)
if ($free -lt 20) { Emit (T 'מקום בדיסק' 'Disk space') 'crit' (T "רק $free GB פנויים, וצריך לפחות 20. להריץ קודם ניקוי." "Only $free GB free, and at least 20 is needed. Run a cleanup first."); return }
Emit (T 'מקום בדיסק' 'Disk space') 'ok' (T "$free GB פנויים" "$free GB free")
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
try { (New-Object System.Net.WebClient).DownloadFile($url, $exe); Emit (T 'הורדה' 'Download') 'done' $exe } catch { Emit (T 'הורדה' 'Download') 'failed' $_.Exception.Message; return }
$sig = Get-AuthenticodeSignature $exe
if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch 'O=Microsoft Corporation') { Emit (T 'חתימה דיגיטלית' 'Digital signature') 'crit' (T "החתימה לא של Microsoft ($($sig.Status)). הקובץ לא הורץ." "The signature is not from Microsoft ($($sig.Status)). The file was not run."); Remove-Item $exe -Force; return }
Emit (T 'חתימה דיגיטלית' 'Digital signature') 'ok' (T 'Microsoft Corporation · תקינה' 'Microsoft Corporation · valid')
$name = 'IT-Toolkit Windows Upgrade'
Unregister-ScheduledTask -TaskName $name -Confirm:$false -ErrorAction SilentlyContinue
$act = New-ScheduledTaskAction -Execute $exe -Argument $args2
$pr = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -RunLevel Highest
Register-ScheduledTask -TaskName $name -Action $act -Principal $pr -Force | Out-Null
Start-ScheduledTask -TaskName $name
Emit (T 'הפעלה' 'Start') 'done' (T "השדרוג רץ ברקע (משימה: $name). המחשב יאותחל לבד בסוף. לוגים: $dir\logs" "The upgrade runs in the background (task: $name). The computer restarts by itself at the end. Logs: $dir\logs")
Emit (T 'מעקב' 'Follow-up') '' (T 'להריץ "מידע מערכת" אחרי שעתיים ולבדוק את ה-Build. ב-22H2: 19045.x. ב-Windows 11: 226xx/261xx.' 'Run "System information" in two hours and check the build. 22H2: 19045.x. Windows 11: 226xx/261xx.')
