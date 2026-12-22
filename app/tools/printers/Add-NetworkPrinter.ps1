param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
# מוסיף מדפסת משותפת מהשרת לכל המשתמשים במחשב (Global). מופיע אצל כל משתמש בכניסה הבאה.
$path = "$($P.PrinterPath)".Trim()
if ($path -notmatch '^\\\\[^\\]+\\.+') { throw (T 'נתיב לא תקין. דוגמה: \\PRINTSRV\Reception-HP' 'Invalid path. Example: \\PRINTSRV\Reception-HP') }
$item = Start-Process rundll32.exe -ArgumentList "printui.dll,PrintUIEntry /ga /n`"$path`"" -Wait -PassThru -WindowStyle Hidden
Restart-Service Spooler -Force -ErrorAction SilentlyContinue
[pscustomobject]@{ (T 'פעולה' 'Action') = (T "הוספת $path לכל המשתמשים" "Add $path for all users"); Status = $(if ($item.ExitCode -eq 0) { 'done' } else { 'failed' }); (T 'פרטים' 'Details') = (T 'המדפסת תופיע אצל המשתמשים אחרי כניסה מחדש. אם לא: לבדוק שהדרייבר בשרת מאושר (Point and Print).' 'The printer appears after users sign in again. If it does not, check that the server driver is approved (Point and Print).') }
