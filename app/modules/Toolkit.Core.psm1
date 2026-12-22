# Toolkit.Core.psm1 - פונקציות ליבה: נתיבים, הגדרות, קטלוג, הרצה מקומית/מרחוק, סטטוסים, לוג, היסטוריה וייצוא
Set-StrictMode -Off

# ======================= שפה וסטטוסים =======================
# הכלים מחזירים קוד סטטוס באנגלית. התווית והצבע נקבעים כאן, ולא לפי טקסט בעברית.
$script:StatusMap = [ordered]@{
    crit        = @{ class = 'crit'; he = 'קריטי';     en = 'Critical' }
    failed      = @{ class = 'crit'; he = 'נכשל';      en = 'Failed' }
    error       = @{ class = 'crit'; he = 'שגיאה';     en = 'Error' }
    unreachable = @{ class = 'crit'; he = 'אין חיבור'; en = 'Unreachable' }
    warn        = @{ class = 'warn'; he = 'אזהרה';     en = 'Warning' }
    check       = @{ class = 'warn'; he = 'לבדוק';     en = 'Review' }
    ok          = @{ class = 'ok';   he = 'תקין';      en = 'OK' }
    done        = @{ class = 'ok';   he = 'בוצע';      en = 'Done' }
    skipped     = @{ class = '';     he = 'דולג';      en = 'Skipped' }
    disabled    = @{ class = '';     he = 'מושבת';     en = 'Disabled' }
    na          = @{ class = '';     he = 'לא נדרש';   en = 'Not required' }
}

function Get-TkText {
    param([string]$He, [string]$En, [string]$Lang = 'he')
    if ($Lang -eq 'en') { $En } else { $He }
}

function Get-TkStatusClass {
    param([string]$Code)
    $s = $script:StatusMap[$Code]
    if ($s) { return $s.class }
    return ''
}

function Get-TkStatusLabel {
    param([string]$Code, [string]$Lang = 'he')
    $s = $script:StatusMap[$Code]
    if (-not $s) { return $Code }
    if ($Lang -eq 'en') { return $s.en }
    return $s.he
}

function Get-TkStatusCode {
    # רשימת הקודים המוכרים (הבדיקות והממשק נשענים עליה)
    @($script:StatusMap.Keys)
}

function Get-TkRunStatus {
    # OK / PARTIAL / FAILED / STOPPED לפי מצב ה-Job, השגיאות והשורות עצמן.
    # שורה בסטטוס failed / error / unreachable היא כישלון של פעולה. crit הוא ממצא, לא כישלון.
    param([string]$JobState, [int]$ErrorCount, [string[]]$Codes, [int]$RowCount)
    if ($JobState -eq 'Stopped') { return 'STOPPED' }
    $bad = @($Codes | Where-Object { $_ -in 'failed', 'error', 'unreachable' }).Count
    $good = $RowCount - $bad
    # שורות בלי קוד (מידע נלווה) לא הופכות כישלון להצלחה חלקית
    if ($bad -gt 0) { $good = @($Codes | Where-Object { $_ -and $_ -notin 'failed', 'error', 'unreachable', 'na', 'skipped' }).Count }
    if ($JobState -eq 'Failed' -or $ErrorCount -gt 0 -or $bad -gt 0) {
        if ($good -gt 0) { return 'PARTIAL' }
        return 'FAILED'
    }
    return 'OK'
}

# ======================= נתיבים =======================
function Get-TkVersion {
    param([string]$Root)
    $f = Join-Path $Root 'VERSION'
    if (Test-Path $f) { return (Get-Content $f -Raw).Trim() }
    return '0.0.0'
}

function Test-TkInstalled {
    param([string]$Root)
    Test-Path (Join-Path $Root 'installed.json') -PathType Leaf
}

function Get-TkDataRoot {
    # בהתקנה: ProgramData (כתיבה למנהלים בלבד). בהרצה ניידת: תיקיית הכלי עצמה.
    param([string]$Root)
    if (Test-TkInstalled $Root) {
        $i = Get-Content (Join-Path $Root 'installed.json') -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($i.dataRoot) { return "$($i.dataRoot)" }
        return (Join-Path ([Environment]::GetFolderPath('CommonApplicationData')) 'IT-Toolkit')
    }
    return $Root
}

function Get-TkFolder {
    param([string]$DataRoot, [ValidateSet('logs', 'reports')][string]$Name)
    $d = Join-Path $DataRoot $Name
    if (-not (Test-Path $d)) { New-Item -ItemType Directory -Path $d -Force | Out-Null }
    return $d
}

function Test-TkPathInside {
    # האם הנתיב נמצא באמת בתוך התיקייה, אחרי נרמול של .. ושל לוכסנים
    param([string]$Path, [string]$Folder)
    if ([string]::IsNullOrWhiteSpace($Path) -or [string]::IsNullOrWhiteSpace($Folder)) { return $false }
    if ($Path.IndexOf(':', [Math]::Min(2, $Path.Length)) -ge 0) { return $false }   # זרם נתונים חלופי (NTFS)
    try {
        $f = [System.IO.Path]::GetFullPath($Folder).TrimEnd('\') + '\'
        $p = [System.IO.Path]::GetFullPath($Path)
    } catch { return $false }
    return $p.StartsWith($f, [StringComparison]::OrdinalIgnoreCase)
}

function Resolve-TkReport {
    # מחזיר נתיב מנורמל רק אם זה דוח קיים (html / csv) בתוך תיקיית הדוחות. אחרת $null.
    param([string]$Path, [string]$ReportsFolder)
    if (-not (Test-TkPathInside $Path $ReportsFolder)) { return $null }
    $p = [System.IO.Path]::GetFullPath($Path)
    if ([System.IO.Path]::GetExtension($p).ToLowerInvariant() -notin '.html', '.csv') { return $null }
    if (-not (Test-Path -LiteralPath $p -PathType Leaf)) { return $null }
    return $p
}

function Test-TkTargetName {
    param([string]$Name)
    return ($Name -match '\A[A-Za-z0-9_]([A-Za-z0-9\.\-_]{0,253}[A-Za-z0-9_])?\z' -or $Name -eq '.')
}

function Write-TkFile {
    param([string]$Path, [string]$Text, [switch]$Bom)
    [System.IO.File]::WriteAllText($Path, $Text, (New-Object System.Text.UTF8Encoding ([bool]$Bom)))
}

# ======================= הגדרות =======================
function New-TkConfig {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Builds an object in memory')]
    param()
    [pscustomobject]@{
        OrgName = ''; DomainController = ''; Servers = @(); Targets = @(); BackupFolders = @(); StandardApps = @()
        VirusTotalApiKey = ''; DefenderIgnoreThreats = @(); DiskWarnPercent = 20; DiskCriticalPercent = 10; SqlFullBackupMaxHours = 26
    }
}

function Test-TkConfig {
    # מחזיר רשימת בעיות: השדה המדויק וקוד. רשימה ריקה = הכול תקין.
    param($Config)
    function Add-Problem($field, $code) { @{ field = $field; code = $code } }
    $c = $Config
    if ($null -eq $c -or $c -is [string] -or $c -is [array] -or $c -is [ValueType]) { return Add-Problem '' 'not-object' }
    if ($c.DomainController -and -not (Test-TkTargetName "$($c.DomainController)")) { Add-Problem 'DomainController' 'bad-name' }
    $i = 0
    foreach ($s in @($c.Servers)) {
        if ($null -eq $s) { continue }
        if (-not $s.Name) { Add-Problem "Servers[$i].Name" 'missing' }
        elseif (-not (Test-TkTargetName "$($s.Name)")) { Add-Problem "Servers[$i].Name" 'bad-name' }
        foreach ($x in @($s.SqlInstances)) { if ($x -and "$x" -notmatch '\A(\.|[A-Za-z0-9\.\-_]+)(\\[A-Za-z0-9_\$#]+)?(,\d{1,5})?\z') { Add-Problem "Servers[$i].SqlInstances" 'bad-instance' } }
        $i++
    }
    $i = 0
    foreach ($t in @($c.Targets)) { if ($t -and -not (Test-TkTargetName "$t")) { Add-Problem "Targets[$i]" 'bad-name' }; $i++ }
    $i = 0
    foreach ($b in @($c.BackupFolders)) {
        if ($null -eq $b) { continue }
        if (-not $b.Path) { Add-Problem "BackupFolders[$i].Path" 'missing' }
        elseif ("$($b.Path)" -notmatch '\A(\\\\[^\\/:*?"<>|]+\\[^:*?"<>|]+|[A-Za-z]:\\[^:*?"<>|]*)\z') { Add-Problem "BackupFolders[$i].Path" 'bad-path' }
        if ($null -ne $b.MaxAgeHours) { $n = 0; if (-not [int]::TryParse("$($b.MaxAgeHours)", [ref]$n) -or $n -lt 1) { Add-Problem "BackupFolders[$i].MaxAgeHours" 'bad-number' } }
        $i++
    }
    $i = 0
    foreach ($a in @($c.StandardApps)) { if ($a -and "$a" -notmatch '\A[A-Za-z0-9][A-Za-z0-9\.\-_\+]*\z') { Add-Problem "StandardApps[$i]" 'bad-app' }; $i++ }
    if ($c.VirusTotalApiKey -and "$($c.VirusTotalApiKey)" -notmatch '\A[0-9A-Fa-f]{64}\z') { Add-Problem 'VirusTotalApiKey' 'bad-key' }
    $num = @{}
    foreach ($k in @(@('DiskWarnPercent', 1, 99), @('DiskCriticalPercent', 1, 99), @('SqlFullBackupMaxHours', 1, 8760))) {
        $v = $c.($k[0]); if ($null -eq $v -or "$v" -eq '') { continue }
        $n = 0
        if (-not [int]::TryParse("$v", [ref]$n) -or $n -lt $k[1] -or $n -gt $k[2]) { Add-Problem $k[0] 'bad-number' } else { $num[$k[0]] = $n }
    }
    if ($num.DiskWarnPercent -and $num.DiskCriticalPercent -and $num.DiskCriticalPercent -ge $num.DiskWarnPercent) { Add-Problem 'DiskCriticalPercent' 'crit-above-warn' }
}

function Get-TkConfig {
    # state: missing (אין קובץ) / example / broken (לא JSON) / invalid (שדה שגוי) / ok
    param([string]$DataRoot)
    $file = Join-Path $DataRoot 'config.json'
    $res = @{ path = $file; state = 'ok'; problems = @(); config = (New-TkConfig) }
    if (-not (Test-Path $file)) { $res.state = 'missing'; return $res }
    $raw = Get-Content $file -Raw -Encoding UTF8
    try { $c = $raw | ConvertFrom-Json -ErrorAction Stop } catch {
        # הודעת השגיאה המקורית כוללת את תוכן הקובץ (וגם מפתחות), ולכן מוחזר רק מספר שורה
        $line = 0
        if ("$($_.Exception.Message)" -match '\((\d+)\):') { $line = @($raw.Substring(0, [Math]::Min([int]$Matches[1], $raw.Length)) -split "`n").Count }
        elseif ("$($_.Exception.Message)" -match 'line (\d+)') { $line = [int]$Matches[1] }
        $res.state = 'broken'; $res.problems = @(@{ field = ''; code = 'not-json'; line = $line }); return $res
    }
    $res.problems = @(Test-TkConfig $c)
    if (@($res.problems | Where-Object { $_.code -eq 'not-object' }).Count) { $res.state = 'broken'; return $res }
    foreach ($p in $res.config.PSObject.Properties) { if ($null -eq $c.($p.Name)) { $c | Add-Member -NotePropertyName $p.Name -NotePropertyValue $p.Value -Force } }
    foreach ($k in 'DiskWarnPercent', 'DiskCriticalPercent', 'SqlFullBackupMaxHours') { if (@($res.problems | Where-Object { $_.field -eq $k }).Count) { $c.$k = $res.config.$k } }
    $res.config = $c
    if ($res.problems.Count) { $res.state = 'invalid' } elseif ("$($c.DomainController)" -eq 'DC-EXAMPLE') { $res.state = 'example' }
    return $res
}

function Save-TkConfig {
    # שומר רק הגדרות תקינות. שדות שהכלי לא מכיר נשמרים כמו שהיו, והקובץ הקודם נשמר כ-config.previous.json
    param([string]$DataRoot, $Config)
    $problems = @(Test-TkConfig $Config)
    if ($problems.Count) { return $problems }
    $file = Join-Path $DataRoot 'config.json'
    $old = $null
    if (Test-Path $file) {
        Copy-Item $file (Join-Path $DataRoot 'config.previous.json') -Force
        try { $old = Get-Content $file -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop } catch { Write-Verbose 'The previous config was not valid JSON' }
    }
    $out = [ordered]@{}
    foreach ($p in (New-TkConfig).PSObject.Properties) { $v = $Config.($p.Name); if ($null -eq $v) { $v = $p.Value }; $out[$p.Name] = $v }
    foreach ($src in $Config, $old) { if ($src) { foreach ($p in $src.PSObject.Properties) { if (-not $out.Contains($p.Name)) { $out[$p.Name] = $p.Value } } } }
    Write-TkFile $file (ConvertTo-Json ([pscustomobject]$out) -Depth 8)
    return @()
}

function Get-TkPref {
    param([string]$DataRoot)
    $p = @{ lang = ''; favorites = @() }
    $f = Join-Path $DataRoot 'prefs.json'
    if (Test-Path $f) {
        try {
            $j = Get-Content $f -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop
            if ($j.lang -in 'he', 'en') { $p.lang = $j.lang }
            $p.favorites = @($j.favorites | Where-Object { $_ -is [string] -and $_ -match '\A[a-z0-9\-]{1,40}\z' } | Select-Object -First 40)
        } catch { Write-Verbose 'prefs.json is not readable, using defaults' }
    }
    return $p
}

function Save-TkPref {
    param([string]$DataRoot, [string]$Lang, [string[]]$Favorites)
    if ($Lang -notin 'he', 'en') { $Lang = 'he' }
    $fav = @($Favorites | Where-Object { $_ -match '\A[a-z0-9\-]{1,40}\z' } | Select-Object -Unique -First 40)
    Write-TkFile (Join-Path $DataRoot 'prefs.json') (ConvertTo-Json @{ lang = $Lang; favorites = $fav })
}

# ======================= קטלוג ופרמטרים =======================
function Get-TkCatalog {
    param([string]$Root)
    Get-Content (Join-Path $Root 'catalog.json') -Raw -Encoding UTF8 | ConvertFrom-Json
}

function Test-TkLocal {
    param([string]$Target)
    if ([string]::IsNullOrWhiteSpace($Target)) { return $true }
    $t = $Target.Trim().ToLower()
    $names = @('.', 'localhost', '127.0.0.1', [Environment]::MachineName.ToLower())
    if ($env:USERDNSDOMAIN) { $names += ("$env:COMPUTERNAME.$env:USERDNSDOMAIN").ToLower() }
    return ($names -contains $t)
}

function Get-TkServer {
    param($Config, [string]$Name)
    foreach ($s in @($Config.Servers)) {
        if ($s -and $s.Name -and ($s.Name.ToLower() -eq $Name.ToLower())) { return $s }
    }
    return $null
}

function Get-TkTarget {
    param($Config, $Tool, [string]$Requested)
    switch ($Tool.runOn) {
        'dc'      { return "$($Config.DomainController)" }
        'local'   { return 'localhost' }
        'console' { return 'Office 365' }
    }
    if ([string]::IsNullOrWhiteSpace($Requested)) { return 'localhost' }
    return $Requested.Trim()
}

function Add-TkConfigParam {
    # מוסיף לפרמטרים של המשתמש את מה שמגיע מההגדרות. משותף לממשק ולחלון הקלאסי.
    param($Config, $Tool, [string]$Target, [string]$Requested, [hashtable]$Params, [string]$Lang = 'he')
    $p = $Params
    if ($Tool.id -eq 'net-test' -and -not $p['Hosts']) { $p['Hosts'] = "$Requested".Trim() }
    if ($Tool.id -eq 'net-winrm') { $p['Target'] = "$Requested".Trim() }
    $p['Lang'] = $Lang
    $p['DiskWarn'] = [int]$Config.DiskWarnPercent; $p['DiskCrit'] = [int]$Config.DiskCriticalPercent; $p['SqlMaxHours'] = [int]$Config.SqlFullBackupMaxHours
    $srv = Get-TkServer $Config $Target
    if ($srv) {
        if ($srv.SqlInstances) { $p['Instances'] = @($srv.SqlInstances) }
        if ($srv.SqlDatabases) { $p['Databases'] = @($srv.SqlDatabases) }
        if ($srv.SqlIgnoreDatabases) { $p['IgnoreDatabases'] = @($srv.SqlIgnoreDatabases) }
    }
    if ($Config.DefenderIgnoreThreats) { $p['IgnoreThreats'] = @($Config.DefenderIgnoreThreats) }
    if ($Config.VirusTotalApiKey) { $p['_VtKey'] = "$($Config.VirusTotalApiKey)" }
    if ($Config.StandardApps) { $p['StandardApps'] = @($Config.StandardApps) }
}

function Get-TkUserParam {
    # רק מה שהמשתמש מילא, בלי סיסמאות ובלי פרמטרים פנימיים. זה מה שנכנס ללוג ולהיסטוריה.
    param($Tool, [hashtable]$Params)
    $o = [ordered]@{}
    foreach ($d in @($Tool.params)) {
        if (-not $d -or -not $Params -or -not $Params.ContainsKey($d.name)) { continue }
        $v = $Params[$d.name]
        if ($v -is [System.Management.Automation.PSCredential]) { $v = $v.UserName }
        if ("$v" -ne '') { $o[$d.name] = "$v" }
    }
    return $o
}

# ======================= הרצה =======================
function Start-TkTool {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'The caller asks for confirmation before any change tool')]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseUsingScopeModifierInNewRunspaces', '', Justification = 'Values arrive through -ArgumentList')]
    param(
        [string]$Root,
        [string]$DataRoot,
        $Tool,
        [string]$Target,
        [hashtable]$Params,
        [System.Management.Automation.PSCredential]$Credential
    )
    $file = Join-Path $Root ('tools\' + $Tool.file)
    if (-not (Test-TkPathInside $file (Join-Path $Root 'tools')) -or -not (Test-Path $file)) { throw "Tool file not found: $($Tool.file)" }
    $isLocal = ($Tool.runOn -eq 'local') -or (Test-TkLocal $Target)

    if ($Tool.runOn -eq 'console') {
        # כלים שצריכים התחברות אינטראקטיבית (Office 365) רצים בחלון PowerShell גלוי
        return Start-Job -ArgumentList $file, $Params, $Root -ScriptBlock {
            param($file, $p, $root)
            $id = [guid]::NewGuid().ToString('N')
            $in = Join-Path $env:TEMP "tk-in-$id.json"
            $out = Join-Path $env:TEMP "tk-out-$id.json"
            $lang = 'he'; if ($p.Lang -eq 'en') { $lang = 'en' }
            $clean = @{}
            foreach ($k in $p.Keys) { if (-not "$k".StartsWith('_')) { $clean[$k] = $p[$k] } }
            try {
                $clean | ConvertTo-Json -Depth 5 | Set-Content -Path $in -Encoding UTF8
                $runner = Join-Path $root 'tools\_ConsoleRunner.ps1'
                $pr = Start-Process powershell.exe -PassThru -Wait -ArgumentList "-NoProfile -ExecutionPolicy Bypass -STA -File `"$runner`" -Script `"$file`" -InFile `"$in`" -OutFile `"$out`" -Lang $lang"
                if (-not (Test-Path $out)) {
                    if ($lang -eq 'en') { throw "The window was closed without a result (exit code $($pr.ExitCode))." }
                    throw "החלון נסגר בלי תוצאה (קוד יציאה $($pr.ExitCode))."
                }
                $data = Get-Content $out -Raw -Encoding UTF8 | ConvertFrom-Json
                foreach ($d in @($data)) { $d }
            } finally { Remove-Item $in, $out -ErrorAction SilentlyContinue }
        }
    }

    Start-Job -ArgumentList $file, $isLocal, $Target, $Params, $Credential, $Root, (Join-Path $DataRoot 'config.json') -ScriptBlock {
        param($file, $isLocal, $target, $p, [pscredential]$cred, $root, $configPath)
        if ($isLocal) {
            $p['_Root'] = $root
            $p['_ConfigPath'] = $configPath
            $p['_Cred'] = $cred
            & $file $p
        } else {
            $clean = @{}
            foreach ($k in $p.Keys) { if (-not "$k".StartsWith('_')) { $clean[$k] = $p[$k] } }
            $a = @{ ComputerName = $target; FilePath = $file; ArgumentList = @(, $clean); ErrorAction = 'Stop' }
            if ($cred) { $a.Credential = $cred }
            Invoke-Command @a
        }
    }
}

function Receive-TkJob {
    # אוסף את הפלט והשגיאות של Job שהסתיים ומוחק אותו
    param($Job)
    $state = "$($Job.State)"
    $out = Receive-Job $Job -ErrorAction SilentlyContinue -ErrorVariable jerr
    $errs = New-Object System.Collections.ArrayList
    foreach ($cj in $Job.ChildJobs) { foreach ($e in $cj.Error) { if (-not $errs.Contains("$e")) { [void]$errs.Add("$e") } } }
    foreach ($e in @($jerr)) { if ($e -and -not $errs.Contains("$e")) { [void]$errs.Add("$e") } }
    if ($state -eq 'Failed' -and $Job.ChildJobs[0].JobStateInfo.Reason) {
        $m = $Job.ChildJobs[0].JobStateInfo.Reason.Message
        if (-not $errs.Contains($m)) { [void]$errs.Add($m) }
    }
    Remove-Job $Job -Force -ErrorAction SilentlyContinue
    return @{ state = $state; output = $out; errors = @($errs) }
}

function ConvertTo-TkTable {
    # הופך פלט של כלי לטבלה אחידה: איחוד כל העמודות, קוד סטטוס לכל שורה, ועמודות סודיות.
    # מוסכמות: העמודה Status היא קוד. שם עמודה שמתחיל ב-* הוא מידע סודי.
    param($Objects, [string]$Lang = 'he')
    $skip = 'PSComputerName', 'RunspaceId', 'PSShowComputerName', 'PSSourceJobInstanceId'
    $names = New-Object System.Collections.ArrayList
    $items = New-Object System.Collections.ArrayList
    foreach ($o in @($Objects)) {
        if ($null -eq $o) { continue }
        $h = [ordered]@{}
        if ($o -is [string] -or $o -is [ValueType]) { $h[(Get-TkText 'פלט' 'Output' $Lang)] = "$o" }
        else {
            foreach ($pr in $o.PSObject.Properties) {
                if ($skip -contains $pr.Name) { continue }
                $v = $pr.Value
                if ($v -is [datetime]) { $v = $v.ToString('dd/MM/yyyy HH:mm') }
                elseif ($v -is [System.Collections.IEnumerable] -and -not ($v -is [string])) { $v = (@($v) -join ', ') }
                $h[$pr.Name] = $(if ($null -eq $v) { '' } else { "$v" })
            }
        }
        if ($h.Count -eq 0) { continue }
        foreach ($k in $h.Keys) { if (-not $names.Contains($k)) { [void]$names.Add($k) } }
        [void]$items.Add($h)
    }
    $status = $names.IndexOf('Status')
    $secret = @(); for ($i = 0; $i -lt $names.Count; $i++) { if ("$($names[$i])".StartsWith('*')) { $secret += $i } }
    $columns = @($names | ForEach-Object { if ($_ -eq 'Status') { Get-TkText 'מצב' 'Status' $Lang } else { "$_".TrimStart('*') } })
    $data = New-Object System.Collections.ArrayList
    $codes = New-Object System.Collections.ArrayList
    foreach ($h in $items) {
        $line = New-Object System.Collections.ArrayList
        foreach ($k in $names) { [void]$line.Add($(if ($h.Contains($k)) { $h[$k] } else { '' })) }
        [void]$data.Add($line)
        [void]$codes.Add($(if ($status -ge 0) { "$($h['Status'])" } else { '' }))
    }
    return @{ columns = $columns; data = @($data); codes = @($codes); statusCol = $status; secretCols = @($secret); lang = $Lang }
}

function ConvertTo-TkRow {
    # שורות כאובייקטים, עם תווית סטטוס בשפה של הטבלה. לייצוא ולחלון הקלאסי.
    param($Table)
    for ($r = 0; $r -lt $Table.data.Count; $r++) {
        $h = [ordered]@{}
        for ($c = 0; $c -lt $Table.columns.Count; $c++) {
            $v = $Table.data[$r][$c]
            if ($c -eq $Table.statusCol) { $v = Get-TkStatusLabel $v $Table.lang }
            $h[$Table.columns[$c]] = $v
        }
        [pscustomobject]$h
    }
}

# ======================= לוג והיסטוריה =======================
function Protect-TkLogField {
    # שדה אחד בלוג: בלי ירידות שורה, בלי תווי בקרה ובלי המפריד
    param([string]$Text)
    return (($Text -replace '[\x00-\x1F\x7F\u0085\u2028\u2029|]+', ' ').Trim())
}

function Write-TkLog {
    param([string]$DataRoot, [string]$ToolId, [string]$Target, $UserParams, [string]$Status, [int]$Rows, [string]$ErrorText)
    $file = Join-Path (Get-TkFolder $DataRoot 'logs') ('toolkit-' + (Get-Date -Format 'yyyy-MM') + '.log')
    $pp = @(); if ($UserParams) { foreach ($k in $UserParams.Keys) { $pp += "$k=$($UserParams[$k])" } }
    $f = @("$env:USERDOMAIN\$env:USERNAME", $ToolId, $Target, ($pp -join '; '), $Status, "rows=$Rows", $ErrorText) | ForEach-Object { Protect-TkLogField "$_" }
    Add-Content -Path $file -Value ((@(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + $f) -join ' | ') -Encoding UTF8
}

function Add-TkHistory {
    param([string]$DataRoot, [string]$ToolId, [string]$Target, $UserParams, [string]$Status, [int]$Rows)
    $file = Join-Path (Get-TkFolder $DataRoot 'logs') 'history.jsonl'
    $e = [ordered]@{ when = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'); user = "$env:USERDOMAIN\$env:USERNAME"; id = $ToolId; target = $Target; status = $Status; rows = $Rows; params = $UserParams }
    $lines = @(); if (Test-Path $file) { $lines = @(Get-Content $file -Encoding UTF8 | Select-Object -Last 199) }
    $lines += (ConvertTo-Json $e -Compress -Depth 4)
    Write-TkFile $file (($lines -join "`n") + "`n")
}

function Get-TkHistory {
    param([string]$DataRoot, [int]$Count = 40)
    $file = Join-Path $DataRoot 'logs\history.jsonl'
    if (-not (Test-Path $file)) { return }
    $lines = @(Get-Content $file -Encoding UTF8 | Select-Object -Last $Count)
    [array]::Reverse($lines)
    foreach ($l in $lines) { try { $l | ConvertFrom-Json -ErrorAction Stop } catch { Write-Verbose 'Skipping a damaged history line' } }
}

# ======================= ייצוא =======================
function Protect-TkCsvValue {
    # Excel מריץ ערך שמתחיל ב- = + - @ כנוסחה. גרש בהתחלה הופך אותו לטקסט. מספרים (גם שליליים) נשארים כמו שהם.
    param([string]$Value)
    if ($Value -notmatch '\A[\s]*[=+\-@\uFF1D\uFF0B\uFF0D\uFF20]' -and $Value -notmatch '\A[\t\r\n]') { return $Value }
    if ($Value -match '\A[+\-]?\d+([\.,]\d+)*\s?%?\z') { return $Value }
    return "'" + $Value
}

function Export-TkCsv {
    param($Table, [string]$Path)
    $q = { param($v) '"' + ((Protect-TkCsvValue "$v") -replace '"', '""') + '"' }
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append((@($Table.columns | ForEach-Object { & $q $_ }) -join ',') + "`r`n")
    for ($r = 0; $r -lt $Table.data.Count; $r++) {
        $cells = for ($c = 0; $c -lt $Table.columns.Count; $c++) { $v = $Table.data[$r][$c]; if ($c -eq $Table.statusCol) { $v = Get-TkStatusLabel $v $Table.lang }; & $q $v }
        [void]$sb.Append((@($cells) -join ',') + "`r`n")
    }
    Write-TkFile $Path $sb.ToString() -Bom
    return $Path
}

function Format-TkBidi {
    # ערך לדוח HTML: משפט עם עברית מוצג מימין לשמאל, ו-"41.2 GB" בתוכו נשאר בסדר הנכון. מחזיר טקסט מקודד.
    param([string]$Value)
    $e = [System.Net.WebUtility]::HtmlEncode($Value)
    if ($Value -notmatch '[\u0590-\u05FF]') { return "<bdi>$e</bdi>" }
    return '<bdi dir="rtl">' + ($e -creplace '(?<![&#\w])\d[\d.,:/]* ?[A-Za-z%]+|\b[A-Z]:', "$([char]0x2066)`$0$([char]0x2069)") + '</bdi>'
}

function Export-TkHtml {
    param($Table, [string]$Title, [string]$Path, [string]$Status = 'OK', [string[]]$Errors = @())
    $en = ($Table.lang -eq 'en')
    $enc = { param($x) [System.Net.WebUtility]::HtmlEncode("$x") }
    $lang = 'he'; $dir = 'rtl'; if ($en) { $lang = 'en'; $dir = 'ltr' }
    $meta = Get-TkText "הופק: $(Get-Date -Format 'dd/MM/yyyy HH:mm') · על ידי: $env:USERNAME · שורות: $($Table.data.Count)" "Created: $(Get-Date -Format 'dd/MM/yyyy HH:mm') · by: $env:USERNAME · rows: $($Table.data.Count)" $Table.lang
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append(@"
<!doctype html><html lang="$lang" dir="$dir"><head><meta charset="utf-8"><meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'"><title>$(& $enc $Title)</title>
<style>
body{font-family:'Segoe UI',Arial,sans-serif;background:#f4f6f9;color:#1d2733;margin:24px}
h1{font-size:22px;margin:0 0 4px}.meta{color:#526072;margin-bottom:16px;font-size:13px}
.note{background:#fff4e0;border:1px solid #e3c48d;border-radius:8px;padding:10px 14px;margin-bottom:16px;font-size:13px}.note b{color:#8a4f00}.note.bad{background:#fde8e8;border-color:#e7b3b0}.note.bad b{color:#a4231b}
table{border-collapse:collapse;background:#fff;width:100%;font-size:13px;box-shadow:0 1px 3px rgba(0,0,0,.08)}
th{background:#1f3a5f;color:#fff;text-align:start;padding:8px 10px;position:sticky;top:0}
td{padding:7px 10px;border-bottom:1px solid #e6eaef;vertical-align:top}
tr.crit td{background:#fde8e8}tr.warn td{background:#fff4e0}tr.ok td.st{color:#1b6e38;font-weight:600}
tr.crit td.st{color:#a4231b;font-weight:700}tr.warn td.st{color:#8a4f00;font-weight:700}
</style></head><body><h1>$(& $enc $Title)</h1>
<div class="meta">$(& $enc $meta)</div>
"@)
    if ($Status -in 'PARTIAL', 'FAILED', 'STOPPED') {
        $t = switch ($Status) {
            'PARTIAL' { Get-TkText 'תוצאה חלקית: חלק מהבדיקה או מהפעולה נכשל.' 'Partial result: part of the check or action failed.' $Table.lang }
            'FAILED'  { Get-TkText 'ההרצה נכשלה.' 'The run failed.' $Table.lang }
            default   { Get-TkText 'ההרצה נעצרה לפני הסוף.' 'The run was stopped before the end.' $Table.lang }
        }
        $c = 'note'; if ($Status -eq 'FAILED') { $c = 'note bad' }
        [void]$sb.Append("<div class=`"$c`"><b>$(& $enc $t)</b>" + (@($Errors | Where-Object { $_ } | Select-Object -First 10 | ForEach-Object { '<div>' + (& $enc $_) + '</div>' }) -join '') + '</div>')
    }
    if ($Table.data.Count -gt 0) {
        [void]$sb.Append('<table><thead><tr>')
        foreach ($c in $Table.columns) { [void]$sb.Append('<th scope="col">' + (& $enc $c) + '</th>') }
        [void]$sb.Append('</tr></thead><tbody>')
        for ($r = 0; $r -lt $Table.data.Count; $r++) {
            [void]$sb.Append("<tr class=`"$(Get-TkStatusClass $Table.codes[$r])`">")
            for ($c = 0; $c -lt $Table.columns.Count; $c++) {
                $v = $Table.data[$r][$c]; $tdc = ''
                if ($c -eq $Table.statusCol) { $v = Get-TkStatusLabel $v $Table.lang; $tdc = ' class="st"' }
                [void]$sb.Append("<td$tdc>" + (Format-TkBidi "$v") + '</td>')
            }
            [void]$sb.Append('</tr>')
        }
        [void]$sb.Append('</tbody></table>')
    } else { [void]$sb.Append('<p>' + (& $enc (Get-TkText 'אין נתונים.' 'No data.' $Table.lang)) + '</p>') }
    [void]$sb.Append('</body></html>')
    Write-TkFile $Path $sb.ToString() -Bom
    return $Path
}

function Save-TkDailyLatest {
    # הסיכום שמוצג במסך הבית
    param([string]$DataRoot, $Table)
    $cnt = @{ crit = 0; warn = 0; ok = 0 }
    $top = New-Object System.Collections.ArrayList
    for ($r = 0; $r -lt $Table.data.Count; $r++) {
        $c = Get-TkStatusClass $Table.codes[$r]
        if ($c) { $cnt[$c]++ }
        # סדר העמודות של צ'קליסט הבוקר: שרת, קטגוריה, פריט, מצב, פרטים
        if ($c -in 'crit', 'warn' -and $top.Count -lt 8) { $d = $Table.data[$r]; [void]$top.Add(@{ server = $d[0]; item = $d[2]; status = $Table.codes[$r]; details = $d[4] }) }
    }
    $obj = @{ when = (Get-Date).ToString('dd/MM/yyyy HH:mm'); crit = $cnt.crit; warn = $cnt.warn; ok = $cnt.ok; top = @($top) }
    Write-TkFile (Join-Path (Get-TkFolder $DataRoot 'reports') 'daily-latest.json') (ConvertTo-Json $obj -Depth 5)
}

function Get-TkDaily {
    param([string]$DataRoot)
    $f = Join-Path $DataRoot 'reports\daily-latest.json'
    if (-not (Test-Path $f)) { return $null }
    try { $d = Get-Content $f -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop } catch { return $null }
    # סיכום מגרסה ישנה שמר טקסט בעברית במקום קוד
    foreach ($t in @($d.top)) { if ($t) { foreach ($k in $script:StatusMap.Keys) { if ($script:StatusMap[$k].he -eq "$($t.status)") { $t.status = $k } } } }
    return $d
}

function Save-TkAutoReport {
    # צ'קליסט הבוקר והמלאי נשמרים לבד. מחזיר נתיב, או $null אם זה לא אחד מהם.
    param([string]$DataRoot, [string]$ToolId, $Table, [string]$Status = 'OK', [string[]]$Errors = @())
    if ($Table.data.Count -eq 0) { return $null }
    $dir = Get-TkFolder $DataRoot 'reports'
    $stamp = Get-Date -Format 'yyyyMMdd-HHmm'
    if ($ToolId -eq 'rep-daily') {
        $title = Get-TkText "צ'קליסט בוקר $(Get-Date -Format 'dd/MM/yyyy HH:mm')" "Morning checklist $(Get-Date -Format 'dd/MM/yyyy HH:mm')" $Table.lang
        $p = Export-TkHtml -Table $Table -Title $title -Path (Join-Path $dir "daily-$stamp.html") -Status $Status -Errors $Errors
        Save-TkDailyLatest -DataRoot $DataRoot -Table $Table
        return $p
    }
    if ($ToolId -eq 'rep-inventory') { return (Export-TkCsv -Table $Table -Path (Join-Path $dir "inventory-$stamp.csv")) }
    return $null
}

function Open-TkAsUser {
    # פותח קובץ או תיקייה דרך ה-Explorer שכבר רץ אצל המשתמש, כלומר בלי הרשאות המנהל של התהליך הזה
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return }
    Start-Process (Join-Path $env:SystemRoot 'explorer.exe') -ArgumentList "`"$Path`""
}

# ======================= בדיקת מערכת =======================
function Get-TkHealth {
    # מצב הסביבה שהכלי צריך. מחזיר קודים בלבד, וההסבר איך לתקן נמצא בממשק.
    param([string]$Root, [string]$DataRoot, [string]$ConfigState)
    function Add-Item($id, $status, $value) { @{ id = $id; status = $status; value = "$value" } }
    $v = $PSVersionTable.PSVersion
    Add-Item 'powershell' $(if ($v.Major -gt 5 -or ($v.Major -eq 5 -and $v.Minor -ge 1)) { 'ok' } else { 'crit' }) $v
    $pr = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    $adm = $pr.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    Add-Item 'admin' $(if ($adm) { 'ok' } else { 'warn' }) "$env:USERDOMAIN\$env:USERNAME"
    Add-Item 'install' $(if (Test-TkInstalled $Root) { 'ok' } else { 'warn' }) $Root
    $w = 'ok'
    try { $t = Join-Path $DataRoot ('.write-' + [guid]::NewGuid().ToString('N')); [IO.File]::WriteAllText($t, ''); [IO.File]::Delete($t) } catch { $w = 'crit' }
    Add-Item 'data' $w $DataRoot
    Add-Item 'config' $(if ($ConfigState -eq 'ok') { 'ok' } elseif ($ConfigState -in 'broken', 'invalid') { 'crit' } else { 'warn' }) $ConfigState
    $s = Get-Service WinRM -ErrorAction SilentlyContinue
    Add-Item 'winrm' $(if ($s -and $s.Status -eq 'Running') { 'ok' } else { 'check' }) $(if ($s) { "$($s.Status) · $($s.StartType)" } else { '-' })
    $gpo = @('MachinePolicy', 'UserPolicy' | ForEach-Object { Get-ExecutionPolicy -Scope $_ } | Where-Object { "$_" -ne 'Undefined' })
    Add-Item 'policy' $(if ($gpo | Where-Object { "$_" -in 'Restricted', 'AllSigned' }) { 'crit' } else { 'ok' }) $(if ($gpo) { "GPO: $($gpo -join ', ')" } else { "$(Get-ExecutionPolicy)" })
    $edge = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe" | Where-Object { Test-Path $_ } | Select-Object -First 1
    Add-Item 'edge' $(if ($edge) { 'ok' } else { 'check' }) $(if ($edge) { (Get-Item $edge).VersionInfo.ProductVersion } else { '-' })
    $wg = Get-Command winget.exe -ErrorAction SilentlyContinue
    Add-Item 'winget' $(if ($wg) { 'ok' } else { 'check' }) $(if ($wg) { 'winget' } else { '-' })
    foreach ($m in @(@('exchange', 'ExchangeOnlineManagement'), @('graph', 'Microsoft.Graph.Authentication'))) {
        $x = Get-Module -ListAvailable -Name $m[1] -ErrorAction SilentlyContinue | Sort-Object Version -Descending | Select-Object -First 1
        Add-Item $m[0] $(if ($x) { 'ok' } else { 'check' }) $(if ($x) { "$($m[1]) $($x.Version)" } else { $m[1] })
    }
}

Export-ModuleMember -Function *-Tk*
