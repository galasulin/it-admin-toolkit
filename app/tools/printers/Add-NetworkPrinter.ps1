param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
# מוסיף מדפסת משותפת מהשרת לכל המשתמשים במחשב (Global). מופיע אצל כל משתמש בכניסה הבאה.
$path = "$($P.PrinterPath)".Trim()
if ($path -notmatch '^\\\\[^\\]+\\.+') { throw (T 'נתיב לא תקין. דוגמה: \\PRINTSRV\Reception-HP' 'Invalid path. Example: \\PRINTSRV\Reception-HP') }
$item = Start-Process rundll32.exe -ArgumentList "printui.dll,PrintUIEntry /ga /n`"$path`" /q" -PassThru -WindowStyle Hidden
if (-not $item.WaitForExit(90000)) { $item | Stop-Process -Force -ErrorAction SilentlyContinue; throw (T 'Windows לא ענה תוך 90 שניות. לבדוק את שירות ההדפסה ואת שרת ההדפסה ולנסות שוב.' 'Windows did not answer within 90 seconds. Check the Print Spooler and the print server, then try again.') }
# rundll32 מחזיר 0 גם כשנכשל, ולכן בודקים שהחיבור באמת נרשם
$added = @(Get-ChildItem 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Print\Connections' -ErrorAction SilentlyContinue | Where-Object { $_.GetValue('Printer') -eq $path }).Count -gt 0
Restart-Service Spooler -Force -ErrorAction SilentlyContinue
$st = 'failed'; $info = (T 'Windows לא רשם את המדפסת. לבדוק את הנתיב ואת ההרשאות.' 'Windows did not register the printer. Check the path and the permissions.')
if ($added) {
    # Windows רושם גם שם שלא קיים, ולכן מנסים לפתוח את המדפסת. 0 = נפתחה, אחרת קוד השגיאה של Windows.
    $bad = 0
    try {
        if (-not ('TkSpool' -as [type])) {
            Add-Type -ErrorAction Stop -TypeDefinition @'
using System; using System.Runtime.InteropServices;
public static class TkSpool {
    [DllImport("winspool.drv", CharSet = CharSet.Unicode, SetLastError = true)] static extern bool OpenPrinterW(string name, out IntPtr h, IntPtr d);
    [DllImport("winspool.drv")] static extern bool ClosePrinter(IntPtr h);
    public static int Open(string name) { IntPtr h; if (!OpenPrinterW(name, out h, IntPtr.Zero)) return Marshal.GetLastWin32Error(); ClosePrinter(h); return 0; }
}
'@
        }
        $bad = [TkSpool]::Open($path)
    } catch { $bad = -1 } # הבדיקה עצמה נכשלה, למשל במדיניות שחוסמת קוד
    if ($bad -eq -1) { $st = 'warn'; $info = (T 'המדפסת נרשמה, אבל לא ניתן היה לבדוק את החיבור אליה. לוודא שהיא מופיעה ומדפיסה אחרי כניסה מחדש.' 'The printer was registered, but the connection to it could not be checked. After signing in again, make sure that it appears and prints.') }
    elseif ($bad) { $st = 'warn'; $info = (T "המדפסת נרשמה, אבל Windows לא הצליח להתחבר אליה עכשיו (קוד $bad). לבדוק את שם השרת והמדפסת, ושהשרת זמין." "The printer was registered, but Windows could not connect to it now (code $bad). Check the server and printer names, and that the server is available.") }
    else { $st = 'done'; $info = (T 'המדפסת תופיע אצל המשתמשים אחרי כניסה מחדש. אם לא: לבדוק שהדרייבר בשרת מאושר (Point and Print).' 'The printer appears after users sign in again. If it does not, check that the server driver is approved (Point and Print).') }
}
[pscustomobject]@{ (T 'פעולה' 'Action') = (T "הוספת $path לכל המשתמשים" "Add $path for all users"); Status = $st; (T 'פרטים' 'Details') = $info }
