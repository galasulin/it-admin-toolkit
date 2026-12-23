param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
# יוצר משימה מתוזמנת במחשב הזה שמריצה את צ'קליסט הבוקר כל יום ושומרת דוח HTML בתיקיית reports
$root = $P._Root
$time = "$($P.Time)".Trim()
if ($time -notmatch '\A([01]?\d|2[0-3]):[0-5]\d\z') { throw (T 'השעה לא תקינה. דוגמה: 07:30. המשימה לא נוצרה.' 'Invalid time. Example: 07:30. The task was not created.') }
$script = Join-Path $root 'Run-DailyReport.ps1'
$name = 'IT-Toolkit Daily Report'
$act = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$script`""
$trg = New-ScheduledTaskTrigger -Weekly -DaysOfWeek Sunday, Monday, Tuesday, Wednesday, Thursday -At $time
$set = New-ScheduledTaskSettingsSet -StartWhenAvailable -ExecutionTimeLimit (New-TimeSpan -Hours 1)
$usr = "$env:USERDOMAIN\$env:USERNAME"
# בהרצה ניידת הסקריפט יושב בתיקייה שהמשתמש יכול לכתוב בה, ולכן המשימה לא מקבלת הרשאות מנהל
$level = 'Limited'; if (Test-Path (Join-Path $root 'installed.json')) { $level = 'Highest' }
# רץ כמשתמש שלך רק כשאתה מחובר (Interactive), כך שהסיסמה שלך לא נשמרת במשימה
$pr = New-ScheduledTaskPrincipal -UserId $usr -LogonType Interactive -RunLevel $level
Register-ScheduledTask -TaskName $name -Action $act -Trigger $trg -Settings $set -Principal $pr -Force -ErrorAction Stop | Out-Null
[pscustomobject]@{ (T 'פעולה' 'Action') = (T 'משימה מתוזמנת' 'Scheduled task'); Status = 'done'; (T 'פרטים' 'Details') = (T "$name · א'-ה' בשעה $time · כמשתמש $usr · הרשאות: $level · הדוח נשמר בתיקיית הדוחות ונפתח לבד" "$name · Sunday to Thursday at $time · as $usr · run level: $level · the report is saved in the reports folder and opens by itself") }
