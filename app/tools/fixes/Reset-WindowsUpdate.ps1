param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$svcs = 'wuauserv', 'bits', 'cryptsvc', 'msiserver'
function Emit($n, $st, $d) { [pscustomobject]@{ (T 'שלב' 'Step') = $n; Status = $st; (T 'פרטים' 'Details') = "$d" } }
foreach ($s in $svcs) {
    try { Stop-Service $s -Force -ErrorAction Stop; Emit (T "עצירת $s" "Stop $s") 'done' '' } catch { Emit (T "עצירת $s" "Stop $s") 'warn' $_.Exception.Message }
}
Start-Sleep -Seconds 2
foreach ($dir in "$env:SystemRoot\SoftwareDistribution", "$env:SystemRoot\System32\catroot2") {
    if (Test-Path $dir) {
        $new = "$(Split-Path $dir -Leaf).old_$stamp"
        try { Rename-Item $dir $new -ErrorAction Stop; Emit (T "שינוי שם $(Split-Path $dir -Leaf)" "Rename $(Split-Path $dir -Leaf)") 'done' (T "→ $new (אפשר למחוק ידנית אחרי שהעדכונים עובדים)" "→ $new (can be deleted by hand once updates work)") }
        catch { Emit (T "שינוי שם $(Split-Path $dir -Leaf)" "Rename $(Split-Path $dir -Leaf)") 'failed' $_.Exception.Message }
    }
}
foreach ($s in $svcs) {
    try { Start-Service $s -ErrorAction Stop; Emit (T "הפעלת $s" "Start $s") 'done' '' } catch { Emit (T "הפעלת $s" "Start $s") 'warn' $_.Exception.Message }
}
Emit (T 'הבא בתור' 'Next step') '' (T 'להיכנס ל-Windows Update ולבדוק עדכונים. אם עדיין נכשל: להריץ "תיקון קבצי מערכת".' 'Open Windows Update and check for updates. If it still fails, run "Repair system files".')
