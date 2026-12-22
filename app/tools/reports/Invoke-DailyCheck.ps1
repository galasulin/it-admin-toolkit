param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
# צ'קליסט בוקר: עובר על כל השרתים ב-config ומחזיר טבלה אחת, כשמה שלא תקין מופיע ראשון
$root = $P._Root; $cred = $P._Cred
if (-not $P._ConfigPath -or -not (Test-Path $P._ConfigPath)) { throw (T 'אין עדיין הגדרות. פותחים את מסך ההגדרות ומוסיפים שרתים.' 'There are no settings yet. Open the settings screen and add your servers.') }
$cfg = Get-Content $P._ConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json
$T = Join-Path $root 'tools'
$base = @{ DiskWarn = [int]$cfg.DiskWarnPercent; DiskCrit = [int]$cfg.DiskCriticalPercent; SqlMaxHours = [int]$cfg.SqlFullBackupMaxHours; Days = 30; Lang = $P.Lang }
if (-not $base.DiskWarn) { $base.DiskWarn = 20 }; if (-not $base.DiskCrit) { $base.DiskCrit = 10 }; if (-not $base.SqlMaxHours) { $base.SqlMaxHours = 26 }
$rows = New-Object System.Collections.ArrayList
function Add($srv, $cat, $item, $st, $det) { [void]$rows.Add([pscustomobject]@{ (T 'שרת' 'Server') = $srv; (T 'קטגוריה' 'Category') = $cat; (T 'פריט' 'Item') = $item; Status = $st; (T 'פרטים' 'Details') = "$det" }) }
function Run($srv, $file, $params) {
    $isLocal = @('.', 'localhost', [Environment]::MachineName.ToLower()) -contains $srv.ToLower()
    if ($isLocal) { return & $file $params }
    $a = @{ ComputerName = $srv; FilePath = $file; ArgumentList = @(, $params); ErrorAction = 'Stop' }
    if ($cred) { $a.Credential = $cred }
    return Invoke-Command @a
}
$servers = @($cfg.Servers | Where-Object { $_.Name })
if ($cfg.DomainController -and -not ($servers | Where-Object { $_.Name -eq $cfg.DomainController })) { $servers += [pscustomobject]@{ Name = $cfg.DomainController; Roles = @('DC') } }
foreach ($s in $servers) {
    $n = "$($s.Name)"
    $item = $base.Clone()
    if ($s.SqlInstances) { $item.Instances = @($s.SqlInstances) }
    if ($s.SqlDatabases) { $item.Databases = @($s.SqlDatabases) }
    if ($s.SqlIgnoreDatabases) { $item.IgnoreDatabases = @($s.SqlIgnoreDatabases) }
    try { $h = Run $n (Join-Path $T 'servers\Get-ServerHealth.ps1') $item } catch { Add $n (T 'חיבור' 'Connection') (T 'הגעה לשרת' 'Reach the server') 'unreachable' $_.Exception.Message; continue }
    foreach ($r in $h) { Add $n $r.(T 'קטגוריה' 'Category') $r.(T 'פריט' 'Item') $r.Status $r.(T 'פרטים' 'Details') }
    try { foreach ($r in Run $n (Join-Path $T 'servers\Get-ExpiringCertificates.ps1') $item) { if ($r.Status -ne 'ok') { Add $n (T 'תעודות' 'Certificates') $r.(T 'תעודה' 'Certificate') $r.Status (T "פג ב-$($r.'פג תוקף') ($($r.'ימים שנותרו') ימים)" "Expires $($r.'Expires') ($($r.'Days left') days)") } } } catch { Add $n (T 'תעודות' 'Certificates') (T 'בדיקה' 'Check') 'error' $_.Exception.Message }
    if ($s.SqlInstances -or (@($s.Roles) -contains 'SQL')) {
        try {
            foreach ($r in Run $n (Join-Path $T 'servers\Get-SqlBackupStatus.ps1') $item) {
                if ($r.Status -eq 'na') { continue }
                Add $n (T 'גיבוי SQL' 'SQL backup') (T "$($r.Instance) · $($r.'מסד נתונים')" "$($r.Instance) · $($r.'Database')") $r.Status (T "מלא: $($r.'גיבוי מלא אחרון') · Diff: $($r.'Diff אחרון') · Checksum: $($r.Checksum) $($r.'פרטים')" "Full: $($r.'Last full backup') · Diff: $($r.'Last Diff') · Checksum: $($r.Checksum) $($r.'Details')")
            }
        } catch { Add $n (T 'גיבוי SQL' 'SQL backup') (T 'בדיקה' 'Check') 'error' $_.Exception.Message }
        try {
            foreach ($r in Run $n (Join-Path $T 'servers\Get-SqlAgentJobs.ps1') $item) {
                if ($r.Status -in 'crit', 'warn', 'error') { Add $n 'SQL Agent' $r.Job $r.Status (T "$($r.'הרצה אחרונה') $($r.'פרטים')" "$($r.'Last run') $($r.'Details')") }
            }
        } catch { Add $n 'SQL Agent' (T 'בדיקה' 'Check') 'error' $_.Exception.Message }
    }
    if ($n -eq "$($cfg.DomainController)") {
        try { foreach ($r in Run $n (Join-Path $T 'ad\Get-LockedUsers.ps1') $item) { if ($r.(T 'שם משתמש' 'User name')) { Add $n 'AD' (T "נעול: $($r.'שם משתמש')" "Locked: $($r.'User name')") 'warn' (T "$($r.'שם') · $($r.'נעל ב')" "$($r.'Name') · $($r.'Locked at')") } } } catch { Add $n 'AD' (T 'משתמשים נעולים' 'Locked users') 'error' $_.Exception.Message }
    }
}
# קבצי גיבוי בתיקיות שיתוף (BackupFolders ב-config)
foreach ($b in @($cfg.BackupFolders)) {
    if (-not $b -or -not $b.Path) { continue }
    $maxH = 26; if ($b.MaxAgeHours) { $maxH = [int]$b.MaxAgeHours }
    try {
        $last = Get-ChildItem $b.Path -File -Recurse -ErrorAction Stop | Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if (-not $last) { Add (T 'תיקיית גיבוי' 'Backup folder') (T 'קבצי גיבוי' 'Backup files') $b.Path 'crit' (T 'התיקייה ריקה' 'The folder is empty'); continue }
        $age = [int]((Get-Date) - $last.LastWriteTime).TotalHours
        Add (T 'תיקיית גיבוי' 'Backup folder') (T 'קבצי גיבוי' 'Backup files') $b.Path $(if ($age -gt $maxH) { 'crit' } else { 'ok' }) (T "אחרון: $($last.Name) · לפני $age שעות · $([math]::Round($last.Length/1GB,2)) GB" "Latest: $($last.Name) · $age hours ago · $([math]::Round($last.Length/1GB,2)) GB")
    } catch { Add (T 'תיקיית גיבוי' 'Backup folder') (T 'קבצי גיבוי' 'Backup files') $b.Path 'unreachable' $_.Exception.Message }
}
$order = @{ 'unreachable' = 0; 'crit' = 1; 'error' = 1; 'warn' = 2; 'check' = 3; 'ok' = 9 }
$rows | Sort-Object @{ e = { $o = $order["$($_.Status)"]; if ($null -eq $o) { 5 } else { $o } } }, (T 'שרת' 'Server')
