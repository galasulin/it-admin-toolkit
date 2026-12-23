param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
# משנה שם לתיקיות ה-Cache של Teams (הקלאסי והחדש). לא נמחק כלום. מדלג על משתמש ש-Teams פתוח אצלו.
$user = "$($P.User)".Trim()
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$found = $false
# משתמש יכול להחליף תיקייה שלו בקישור למקום אחר, והכלי רץ כמנהל. לכן לא משנים שם דרך שום קישור בדרך.
function Test-Link([string]$path) {
    for ($i = Get-Item -LiteralPath $path -Force -ErrorAction SilentlyContinue; $i; $i = $i.Parent) { if ($i.Attributes -band [IO.FileAttributes]::ReparsePoint) { return $true } }
    return $false
}
$running = @{}
foreach ($pr in Get-CimInstance Win32_Process -Filter "Name='ms-teams.exe' OR Name='Teams.exe'" -ErrorAction SilentlyContinue) {
    $o = Invoke-CimMethod -InputObject $pr -MethodName GetOwner -ErrorAction SilentlyContinue
    if ($o.User) { $running[$o.User.ToLower()] = 1 }
}
foreach ($u in Get-ChildItem 'C:\Users' -Directory -ErrorAction SilentlyContinue) {
    if ($user -and $u.Name -ne $user) { continue }
    $paths = @(
        (Join-Path $u.FullName 'AppData\Roaming\Microsoft\Teams'),
        (Join-Path $u.FullName 'AppData\Local\Packages\MSTeams_8wekyb3d8bbwe\LocalCache\Microsoft\MSTeams')
    ) | Where-Object { Test-Path -LiteralPath $_ }
    if (-not $paths) { continue }
    $found = $true
    if ($running[$u.Name.ToLower()]) {
        [pscustomobject]@{ (T 'משתמש' 'User') = $u.Name; (T 'תיקייה' 'Folder') = ''; Status = 'skipped'; (T 'פרטים' 'Details') = (T 'Teams פתוח אצל המשתמש. לסגור אותו ולהריץ שוב.' 'Teams is open for this user. Close it and run again.') }
        continue
    }
    foreach ($item in $paths) {
        if (Test-Link $item) { [pscustomobject]@{ (T 'משתמש' 'User') = $u.Name; (T 'תיקייה' 'Folder') = $item; Status = 'skipped'; (T 'פרטים' 'Details') = (T 'התיקייה, או תיקייה שמעליה, היא קישור למקום אחר, ולכן לא שונתה.' 'The folder, or a folder above it, is a link to another place, so it was not changed.') }; continue }
        try { Rename-Item -LiteralPath $item "$(Split-Path $item -Leaf).old_$stamp" -ErrorAction Stop; [pscustomobject]@{ (T 'משתמש' 'User') = $u.Name; (T 'תיקייה' 'Folder') = $item; Status = 'done'; (T 'פרטים' 'Details') = (T 'Teams ייבנה מחדש בפתיחה הבאה' 'Teams rebuilds it the next time it opens') } }
        catch { [pscustomobject]@{ (T 'משתמש' 'User') = $u.Name; (T 'תיקייה' 'Folder') = $item; Status = 'failed'; (T 'פרטים' 'Details') = $_.Exception.Message } }
    }
}
if (-not $found) { [pscustomobject]@{ (T 'משתמש' 'User') = $(if ($user) { $user } else { (T 'כולם' 'Everyone') }); (T 'תיקייה' 'Folder') = ''; Status = 'skipped'; (T 'פרטים' 'Details') = (T 'לא נמצאו תיקיות Cache של Teams. לבדוק את שם תיקיית המשתמש ב-C:\Users.' 'No Teams cache folders were found. Check the user folder name in C:\Users.') } }
