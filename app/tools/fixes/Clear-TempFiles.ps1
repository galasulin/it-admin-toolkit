param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
# מוחק קבצים זמניים בלבד, שלא שונו 7 ימים ומעלה. לא נוגע במסמכים, בהורדות או בסל המיחזור.
$days = 7; if ("$($P.Days)".Trim()) { $days = [int]$P.Days }
if ($days -lt 1) { throw (T 'מספר הימים צריך להיות 1 ומעלה' 'The number of days must be 1 or more') }
$cut = (Get-Date).AddDays(-$days)
$dirs = @("$env:SystemRoot\Temp", "$env:SystemRoot\SoftwareDistribution\Download")
foreach ($u in Get-ChildItem 'C:\Users' -Directory -ErrorAction SilentlyContinue) {
    $dirs += Join-Path $u.FullName 'AppData\Local\Temp'
    $dirs += Join-Path $u.FullName 'AppData\Local\Microsoft\Windows\INetCache'
    $dirs += Join-Path $u.FullName 'AppData\Local\CrashDumps'
}
$before = (Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'").FreeSpace
$total = 0; $count = 0; $failed = 0
# משתמש יכול להחליף תיקייה זמנית שלו בקישור לתיקייה אחרת, והכלי רץ כמנהל. לכן לא נכנסים לשום קישור בדרך.
function Test-Link([string]$path) {
    for ($i = Get-Item -LiteralPath $path -Force -ErrorAction SilentlyContinue; $i; $i = $i.Parent) { if ($i.Attributes -band [IO.FileAttributes]::ReparsePoint) { return $true } }
    return $false
}
foreach ($d in $dirs) {
    if (-not (Test-Path -LiteralPath $d)) { continue }
    if (Test-Link $d) { [pscustomobject]@{ (T 'תיקייה' 'Folder') = $d; (T 'קבצים שנמחקו' 'Files deleted') = 0; (T 'פונה MB' 'Freed MB') = 0; Status = 'skipped'; (T 'פרטים' 'Details') = (T 'התיקייה היא קישור למקום אחר, ולכן לא נוקתה.' 'The folder is a link to another place, so it was not cleaned.') }; continue }
    $sz = 0; $n = 0
    foreach ($f in Get-ChildItem -LiteralPath $d -Recurse -File -Force -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -lt $cut }) {
        try { $len = $f.Length; Remove-Item -LiteralPath $f.FullName -Force -ErrorAction Stop; $sz += $len; $n++ } catch { $failed++ }
    }
    if ($n -gt 0) { [pscustomobject]@{ (T 'תיקייה' 'Folder') = $d; (T 'קבצים שנמחקו' 'Files deleted') = $n; (T 'פונה MB' 'Freed MB') = [math]::Round($sz / 1MB, 1); Status = 'done' } }
    $total += $sz; $count += $n
}
$after = (Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'").FreeSpace
[pscustomobject]@{ (T 'תיקייה' 'Folder') = (T 'סה"כ' 'Total'); (T 'קבצים שנמחקו' 'Files deleted') = $count; (T 'פונה MB' 'Freed MB') = [math]::Round($total / 1MB, 1); Status = $(if ($failed -gt 0) { 'ok' } else { 'done' }); (T 'פרטים' 'Details') = (T "פנוי ב-C: עכשיו $([math]::Round($after/1GB,1)) GB (היה $([math]::Round($before/1GB,1))) · $failed קבצים נעולים דולגו" "Free on C: now $([math]::Round($after/1GB,1)) GB (was $([math]::Round($before/1GB,1))) · $failed locked files skipped") }
