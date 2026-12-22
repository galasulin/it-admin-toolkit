param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
$seen = @{}
foreach ($s in Get-CimInstance Win32_StartupCommand -ErrorAction SilentlyContinue | Where-Object { $_.Location -notmatch 'S-1-5-(18|19|20)\\' }) {
    $k = "$($s.Name)|$($s.Command)|$($s.User)"; if ($seen[$k]) { continue }; $seen[$k] = 1
    [pscustomobject]@{ (T 'שם' 'Name') = $s.Name; (T 'פקודה' 'Command') = $s.Command; (T 'מיקום' 'Location') = $s.Location; (T 'משתמש' 'User') = $s.User }
}
# משימות מתוזמנות שרצות בכניסה או בהפעלה (לא של Microsoft)
try {
    foreach ($t in Get-ScheduledTask -ErrorAction Stop | Where-Object { $_.State -ne 'Disabled' -and $_.TaskPath -notlike '\Microsoft\*' }) {
        $trig = @($t.Triggers | ForEach-Object { $_.CimClass.CimClassName })
        if ($trig -match 'Logon|Boot') {
            $act = @($t.Actions | ForEach-Object { "$($_.Execute) $($_.Arguments)".Trim() }) -join ' ; '
            [pscustomobject]@{ (T 'שם' 'Name') = $t.TaskName; (T 'פקודה' 'Command') = $act; (T 'מיקום' 'Location') = (T "משימה מתוזמנת $($t.TaskPath)" "Scheduled task $($t.TaskPath)"); (T 'משתמש' 'User') = $t.Principal.UserId }
        }
    }
} catch { Write-Error (T "המשימות המתוזמנות לא נקראו: $($_.Exception.Message)" "Scheduled tasks could not be read: $($_.Exception.Message)") }
