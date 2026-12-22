#Requires -Version 5.1
# ארגז כלים IT · מפעיל ושרת מקומי
#
# שלב 1 (בלי -Serve, הרשאות רגילות): מפעיל את השרת כמנהל, מקבל ממנו כתובת דרך named pipe ופותח חלון Edge.
#         התהליך הזה נשאר ברקע, ופותח עבור השרת דוחות ותיקיות בהרשאות רגילות.
# שלב 2 (-Serve, כמנהל): שרת HTTP על 127.0.0.1 בלבד, שמגיש את הממשק ומריץ את הכלים.
#
# הטוקן נוצר בתוך השרת ולא מופיע באף שורת פקודה. בכתובת עובר רק קוד חד-פעמי שמתבטל בפנייה הראשונה.
param(
    [switch]$Serve,
    [string]$Pipe = '',
    [switch]$NoBrowser,      # מדפיס את הכתובת במקום לפתוח חלון
    [switch]$NoElevate,      # בלי הרשאות מנהל (כלי קריאה מקומיים, בדיקות)
    [string]$DataRoot = ''   # תיקיית נתונים אחרת (בדיקות)
)

$Root = Split-Path -Parent $MyInvocation.MyCommand.Path

function Find-Edge {
    foreach ($p in "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe", "$env:LOCALAPPDATA\Microsoft\Edge\Application\msedge.exe") {
        if ($p -and (Test-Path $p)) { return $p }
    }
    return $null
}

# ======================= שלב 1: מפעיל =======================
if (-not $Serve) {
    $name = 'IT-Toolkit-' + [guid]::NewGuid().ToString('N')
    # מופע אחד בלבד: אחרי שהשרת התחבר, אף תהליך אחר לא יכול להתחבר לצינור
    $ps = New-Object System.IO.Pipes.NamedPipeServerStream($name, [System.IO.Pipes.PipeDirection]::InOut, 1, [System.IO.Pipes.PipeTransmissionMode]::Byte, [System.IO.Pipes.PipeOptions]::Asynchronous, 65536, 65536)
    $args2 = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$PSCommandPath`" -Serve -Pipe $name"
    if ($DataRoot) { $args2 += " -DataRoot `"$DataRoot`"" }
    $pr = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    if ($NoElevate -or $pr.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { Start-Process (Join-Path $PSHOME 'powershell.exe') -ArgumentList $args2 -WindowStyle Hidden }
    else { try { Start-Process (Join-Path $PSHOME 'powershell.exe') -Verb RunAs -ArgumentList $args2 -WindowStyle Hidden } catch { $ps.Dispose(); return } }

    $ready = $null
    $ar = $ps.BeginWaitForConnection($null, $null)
    if ($ar.AsyncWaitHandle.WaitOne(45000)) {
        $ps.EndWaitForConnection($ar)
        $reader = New-Object System.IO.StreamReader($ps, [System.Text.Encoding]::UTF8)
        $line = $reader.ReadLine()
        if ($line) { $ready = $line | ConvertFrom-Json }
    }
    if (-not $ready -or -not $ready.port) {
        $ps.Dispose()
        if ($NoBrowser) { Write-Error 'The local server did not start.'; return }
        Add-Type -AssemblyName PresentationFramework
        [System.Windows.MessageBox]::Show("השרת המקומי לא עלה. אפשר לפתוח את החלון הקלאסי: Run-Classic.cmd`n`nThe local server did not start. You can open the classic window: Run-Classic.cmd", 'IT Toolkit', 'OK', 'Error') | Out-Null
        return
    }
    $url = "http://127.0.0.1:$($ready.port)/#c=$($ready.code)"
    $edge = Find-Edge
    if ($NoBrowser) { [Console]::Out.WriteLine($url); [Console]::Out.Flush() }
    elseif ($edge) {
        $prof = Join-Path $env:LOCALAPPDATA 'IT-Toolkit\edge-profile'
        Start-Process $edge -ArgumentList "--app=$url", "--user-data-dir=`"$prof`"", '--window-size=1480,920', '--no-first-run', '--disable-features=Translate'
    } else { Start-Process $url }

    # מכאן: מבצע בקשות פתיחה של השרת בהרשאות רגילות, עד שהשרת נסגר
    while ($null -ne ($line = $reader.ReadLine())) {
        try {
            $m = $line | ConvertFrom-Json
            switch ("$($m.do)") {
                'open' { if ([IO.Directory]::Exists("$($m.path)")) { Start-Process explorer.exe -ArgumentList "`"$($m.path)`"" } elseif ([IO.Path]::GetExtension("$($m.path)") -in '.html', '.csv') { Start-Process -FilePath "$($m.path)" } }
                'rdp'  { if ("$($m.target)" -match '\A[A-Za-z0-9\.\-_]+\z') { Start-Process mstsc.exe -ArgumentList "/v:$($m.target)" } }
                'notify' {
                    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
                    if ($balloon) { $balloon.Dispose() }
                    $balloon = New-Object System.Windows.Forms.NotifyIcon
                    $balloon.Icon = [System.Drawing.SystemIcons]::Information; $balloon.Text = 'IT Toolkit'; $balloon.Visible = $true
                    $balloon.ShowBalloonTip(6000, "$($m.title)", "$($m.text)", 'Info')
                }
            }
        } catch { Write-Verbose "Launcher request failed: $($_.Exception.Message)" }
    }
    if ($balloon) { $balloon.Dispose() }
    $ps.Dispose()
    return
}

# ======================= שלב 2: שרת =======================
$ErrorActionPreference = 'Continue'
Get-ChildItem (Join-Path $Root 'modules'), (Join-Path $Root 'tools') -Recurse -File -ErrorAction SilentlyContinue | Unblock-File -ErrorAction SilentlyContinue
Import-Module (Join-Path $Root 'modules\Toolkit.Core.psm1') -Force
if (-not $DataRoot) { $DataRoot = Get-TkDataRoot $Root }
$script:Cfg = Get-TkConfig -DataRoot $DataRoot
$Catalog    = Get-TkCatalog -Root $Root
$Version    = Get-TkVersion -Root $Root
$Web        = Join-Path $Root 'web'
$Jobs       = @{}
$script:Cred = $null
$script:LastPing = Get-Date
$script:Running = $true
$SecretMinutes = 5       # כמה זמן תוצאה רגישה נשארת בזיכרון
$MaxJobs = 30

function New-Secret {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Generates a random string')]
    param([int]$Bytes = 32)
    $b = New-Object byte[] $Bytes
    $r = [System.Security.Cryptography.RandomNumberGenerator]::Create(); $r.GetBytes($b); $r.Dispose()
    return (($b | ForEach-Object { $_.ToString('x2') }) -join '')
}
# Code: חד-פעמי, תקף לדקה, ומתבטל אחרי 5 ניסיונות שגויים
$Session = @{ Token = (New-Secret); Code = (New-Secret 16); Expires = (Get-Date).AddSeconds(60); Used = $false; Bad = 0 }

$Headers = @{
    'X-Content-Type-Options'       = 'nosniff'
    'Content-Security-Policy'      = "default-src 'none'; script-src 'self'; style-src 'self'; img-src 'self' data:; font-src 'self'; connect-src 'self'; frame-ancestors 'none'; base-uri 'none'; form-action 'none'"
    'X-Frame-Options'              = 'DENY'
    'Referrer-Policy'              = 'no-referrer'
    'Cross-Origin-Resource-Policy' = 'same-origin'
    'Cross-Origin-Opener-Policy'   = 'same-origin'
}
$Mime = @{ '.html' = 'text/html; charset=utf-8'; '.js' = 'text/javascript; charset=utf-8'; '.css' = 'text/css; charset=utf-8'; '.json' = 'application/json; charset=utf-8'
           '.svg' = 'image/svg+xml'; '.png' = 'image/png'; '.ico' = 'image/x-icon'; '.woff2' = 'font/woff2'; '.woff' = 'font/woff'; '.ttf' = 'font/ttf' }

function Send-Byte($ctx, [int]$code, [byte[]]$bytes, [string]$type, [string]$cache = 'no-store') {
    $r = $ctx.Response
    try {
        $r.StatusCode = $code; $r.ContentType = $type
        foreach ($k in $Headers.Keys) { $r.Headers[$k] = $Headers[$k] }
        $r.Headers['Cache-Control'] = $cache
        $r.ContentLength64 = $bytes.Length
        $r.OutputStream.Write($bytes, 0, $bytes.Length)
        $r.OutputStream.Close()
    } catch { Write-Verbose "The window closed the connection: $($_.Exception.Message)" }
}
function Send-Json($ctx, $obj, [int]$code = 200) { Send-Byte $ctx $code ([System.Text.Encoding]::UTF8.GetBytes((ConvertTo-Json -InputObject $obj -Depth 8 -Compress))) 'application/json; charset=utf-8' }
# שגיאה = קוד. הממשק מתרגם אותו לשפה הנוכחית.
function Send-Err($ctx, [int]$code, [string]$err, [string]$field = '', [string]$detail = '') { Send-Json $ctx @{ error = $err; field = $field; detail = $detail } $code }

function Read-Body($ctx) {
    if (-not $ctx.Request.HasEntityBody) { return $null }
    $sr = New-Object System.IO.StreamReader($ctx.Request.InputStream, [System.Text.Encoding]::UTF8)
    $t = $sr.ReadToEnd(); $sr.Close()
    if (-not $t) { return $null }
    return ($t | ConvertFrom-Json)
}

function New-Cred {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '', Justification = 'The password arrives from the local UI and is held only in memory')]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Builds an object in memory')]
    param($u, $p)
    if (-not $u) { return $null }
    $sec = ConvertTo-SecureString "$p" -AsPlainText -Force
    return New-Object System.Management.Automation.PSCredential("$u", $sec)
}

# ---------- הצינור אל המפעיל (הרשאות רגילות) ----------
$script:PipeOut = $null
function Send-Launcher($msg) {
    if (-not $script:PipeOut) { return $false }
    # כתיבה לצינור עלולה לחסום אם המפעיל תקוע. אחרי שתי שניות מוותרים עליו ועוברים לדרך החלופית.
    try {
        $b = [System.Text.Encoding]::UTF8.GetBytes((ConvertTo-Json $msg -Compress) + "`n")
        if ($script:PipeOut.WriteAsync($b, 0, $b.Length).Wait(2000)) { return $true }
    } catch { Write-Verbose 'The launcher is gone' }
    $script:PipeOut = $null; return $false
}
function Open-Path([string]$path) { if (-not (Send-Launcher @{ do = 'open'; path = $path })) { Open-TkAsUser $path } }

# ---------- עבודות ----------
function Remove-ToolJob {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Drops a finished result from memory')]
    param([string]$id)
    $j = $Jobs[$id]; if (-not $j) { return }
    if ($j.Job) { Stop-Job $j.Job -ErrorAction SilentlyContinue; Remove-Job $j.Job -Force -ErrorAction SilentlyContinue }
    $j.Clear(); $Jobs.Remove($id)
}
function Test-Running($j) { $j.Job -and "$($j.Job.State)" -in 'Running', 'NotStarted' }

function Clear-OldJob {
    $now = Get-Date
    foreach ($id in @($Jobs.Keys)) {
        $j = $Jobs[$id]
        if (Test-Running $j) { continue }
        if (-not $j.Ended) { $j.Ended = $now }
        if ($j.Secret -and ($now - $j.Ended).TotalMinutes -ge $SecretMinutes) { Remove-ToolJob $id }
    }
    $done = @($Jobs.Keys | Where-Object { -not (Test-Running $Jobs[$_]) } | Sort-Object { $Jobs[$_].Start })
    if ($done.Count -gt $MaxJobs) { foreach ($id in $done[0..($done.Count - $MaxJobs - 1)]) { Remove-ToolJob $id } }
}

function Complete-ToolJob($j) {
    $r = Receive-TkJob $j.Job
    $j.Job = $null; $j.Ended = Get-Date
    $tbl = ConvertTo-TkTable $r.output $j.Lang
    $status = Get-TkRunStatus -JobState $r.state -ErrorCount $r.errors.Count -Codes $tbl.codes -RowCount $tbl.data.Count
    $j.Table = $tbl; $j.Errors = $r.errors; $j.Status = $status
    # גם כלי שינוי יכול להחזיר סיסמה זמנית, ולכן הסימון נקבע לפי העמודות בפועל
    if ($tbl.secretCols.Count) { $j.Secret = $true }
    $saved = $null; $up = Get-TkUserParam $j.Tool $j.Params
    try { $saved = Save-TkAutoReport -DataRoot $DataRoot -ToolId $j.Tool.id -Table $tbl -Status $status -Errors $r.errors } catch { $r.errors += "$($_.Exception.Message)" }
    try {
        Write-TkLog -DataRoot $DataRoot -ToolId $j.Tool.id -Target $j.Target -UserParams $up -Status $status -Rows $tbl.data.Count -ErrorText ($r.errors -join ' ')
        Add-TkHistory -DataRoot $DataRoot -ToolId $j.Tool.id -Target $j.Target -UserParams $up -Status $status -Rows $tbl.data.Count
    } catch { $r.errors += "Log: $($_.Exception.Message)" }
    $j.Params = $null
    $j.Result = @{ state = 'done'; status = $status; seconds = [int]($j.Ended - $j.Start).TotalSeconds; columns = @($tbl.columns); data = @($tbl.data); codes = @($tbl.codes)
                   statusCol = $tbl.statusCol; secretCols = @($tbl.secretCols); lang = $tbl.lang; errors = @($r.errors); saved = $saved; secret = [bool]$j.Secret; keepSeconds = $(if ($j.Secret) { $SecretMinutes * 60 } else { 0 }) }
}

function Get-ConfigView {
    # מה שהממשק רואה: בלי מפתח ה-API עצמו
    $c = $script:Cfg.config | ConvertTo-Json -Depth 8 | ConvertFrom-Json
    $has = [bool]$c.VirusTotalApiKey; $c.VirusTotalApiKey = ''
    return @{ config = $c; hasVtKey = $has; state = $script:Cfg.state; problems = @($script:Cfg.problems); path = $script:Cfg.path }
}

function Get-RunParam($ctx, $tool, $b) {
    # בודק כל פרמטר לפי הקטלוג. מחזיר $null אחרי שכבר נשלחה שגיאה.
    $p = @{}
    foreach ($par in @($tool.params)) {
        if (-not $par) { continue }
        $v = $null; if ($b.params) { $v = $b.params."$($par.name)" }
        if ($par.type -eq 'credential') {
            $c = New-Cred $v.user $v.password
            if (-not $c -and $par.required) { Send-Err $ctx 400 'missing-param' $par.name; return $null }
            $p[$par.name] = $c; continue
        }
        $v = "$v".Trim()
        if ($par.required -and -not $v) { Send-Err $ctx 400 'missing-param' $par.name; return $null }
        if ($v.Length -gt 2000 -or $v -match '[\x00-\x1F]') { Send-Err $ctx 400 'bad-param' $par.name; return $null }
        if ($v -and $par.type -eq 'number' -and $v -notmatch '\A\d{1,6}\z') { Send-Err $ctx 400 'bad-number' $par.name; return $null }
        if ($v -and $par.type -eq 'yesno' -and $v -notin 'yes', 'no') { Send-Err $ctx 400 'bad-param' $par.name; return $null }
        $p[$par.name] = $v
    }
    return $p
}

# ---------- נתיבי API ----------
$GetOnly = '/api/ping', '/api/bootstrap', '/api/job', '/api/health', '/api/config'
function Invoke-Api($ctx, [string]$path) {
    $req = $ctx.Request
    if ($req.HttpMethod -eq 'GET') { if ($path -notin $GetOnly) { Send-Err $ctx 405 'method'; return } }
    elseif ($req.HttpMethod -ne 'POST') { Send-Err $ctx 405 'method'; return }
    switch ($path) {
        '/api/ping' { $script:LastPing = Get-Date; Send-Json $ctx @{ ok = $true }; return }

        '/api/bootstrap' {
            $c = $script:Cfg.config
            $targets = @('localhost') + @($c.Servers | Where-Object { $_.Name } | ForEach-Object { "$($_.Name)" })
            foreach ($t in @($c.DomainController) + @($c.Targets)) { if ($t -and $targets -notcontains "$t") { $targets += "$t" } }
            $pref = Get-TkPref -DataRoot $DataRoot
            Send-Json $ctx @{
                version = $Version; installed = (Test-TkInstalled $Root); admin = $IsAdmin
                org = "$($c.OrgName)"; dc = "$($c.DomainController)"; user = "$env:USERDOMAIN\$env:USERNAME"; computer = "$env:COMPUTERNAME"
                configState = $script:Cfg.state; configProblems = @($script:Cfg.problems); targets = $targets; serverCount = @($c.Servers | Where-Object { $_.Name }).Count
                categories = @($Catalog.categories); tools = @($Catalog.tools)
                cred = $(if ($script:Cred) { $script:Cred.UserName } else { $null })
                daily = (Get-TkDaily -DataRoot $DataRoot); history = @(Get-TkHistory -DataRoot $DataRoot); lang = $pref.lang; favorites = @($pref.favorites)
            }
            return
        }

        '/api/health' { Send-Json $ctx @{ items = @(Get-TkHealth -Root $Root -DataRoot $DataRoot -ConfigState $script:Cfg.state) }; return }

        '/api/prefs' {
            $b = Read-Body $ctx; $cur = Get-TkPref -DataRoot $DataRoot
            $l = $cur.lang; if ($b.lang) { $l = "$($b.lang)" }
            $f = $cur.favorites; if ($null -ne $b.favorites) { $f = @($b.favorites) }
            Save-TkPref -DataRoot $DataRoot -Lang $l -Favorites $f
            Send-Json $ctx @{ ok = $true }; return
        }

        '/api/config' {
            if ($req.HttpMethod -eq 'GET') { Send-Json $ctx (Get-ConfigView); return }
            $b = Read-Body $ctx
            if (-not $b.config) { Send-Err $ctx 400 'bad-param' 'config'; return }
            # מפתח ריק = להשאיר את הקיים, אלא אם ביקשו למחוק
            if (-not $b.config.VirusTotalApiKey) { $b.config | Add-Member -NotePropertyName VirusTotalApiKey -NotePropertyValue $(if ($b.clearVtKey) { '' } else { "$($script:Cfg.config.VirusTotalApiKey)" }) -Force }
            $bad = @(Save-TkConfig -DataRoot $DataRoot -Config $b.config)
            if ($bad.Count) { Send-Json $ctx @{ error = 'config-invalid'; problems = $bad } 400; return }
            $script:Cfg = Get-TkConfig -DataRoot $DataRoot
            Write-TkLog -DataRoot $DataRoot -ToolId 'settings' -Target 'localhost' -Status 'OK' -Rows 0 -ErrorText 'config.json saved'
            Send-Json $ctx (Get-ConfigView); return
        }

        '/api/cred' {
            $b = Read-Body $ctx
            if ($b.clear) { $script:Cred = $null } else { $script:Cred = New-Cred $b.user $b.password }
            Send-Json $ctx @{ cred = $(if ($script:Cred) { $script:Cred.UserName } else { $null }) }; return
        }

        '/api/run' {
            $b = Read-Body $ctx
            $tool = $Catalog.tools | Where-Object { $_.id -ceq "$($b.toolId)" } | Select-Object -First 1
            if (-not $tool) { Send-Err $ctx 404 'no-tool'; return }
            if ($tool.risk -ne 'read' -and -not ($b.confirmed -is [bool] -and $b.confirmed)) { Send-Err $ctx 400 'needs-confirm'; return }
            if (@($Jobs.Values | Where-Object { Test-Running $_ }).Count -ge 4) { Send-Err $ctx 429 'too-many'; return }
            $target = Get-TkTarget $script:Cfg.config $tool "$($b.target)"
            if ($tool.runOn -eq 'dc' -and -not $target) { Send-Err $ctx 400 'no-dc'; return }
            if ($tool.runOn -ne 'console' -and -not (Test-TkTargetName $target)) { Send-Err $ctx 400 'bad-target'; return }
            if ("$($b.target)".Trim() -and -not (Test-TkTargetName "$($b.target)".Trim())) { Send-Err $ctx 400 'bad-target'; return }
            $p = Get-RunParam $ctx $tool $b
            if ($null -eq $p) { return }
            $lang = 'he'; if ($b.lang -eq 'en') { $lang = 'en' }
            Add-TkConfigParam -Config $script:Cfg.config -Tool $tool -Target $target -Requested "$($b.target)" -Params $p -Lang $lang
            try { $job = Start-TkTool -Root $Root -DataRoot $DataRoot -Tool $tool -Target $target -Params $p -Credential $script:Cred }
            catch { Send-Err $ctx 500 'start-failed' '' $_.Exception.Message; return }
            $id = (New-Secret 8)
            $Jobs[$id] = @{ Job = $job; Tool = $tool; Target = $target; Params = $p; Lang = $lang; Start = Get-Date; Result = $null; Secret = ($tool.risk -eq 'sensitive') }
            Send-Json $ctx @{ id = $id; target = $target }; return
        }

        '/api/job' {
            $j = $Jobs["$($req.QueryString['id'])"]
            if (-not $j) { Send-Err $ctx 404 'no-result'; return }
            if (-not $j.Result) {
                if (Test-Running $j) { Send-Json $ctx @{ state = 'running'; seconds = [int]((Get-Date) - $j.Start).TotalSeconds }; return }
                Complete-ToolJob $j
            }
            Send-Json $ctx $j.Result; return
        }

        '/api/stop' {
            $b = Read-Body $ctx; $j = $Jobs["$($b.id)"]
            if ($j -and $j.Job) { Stop-Job $j.Job -ErrorAction SilentlyContinue }
            Send-Json $ctx @{ ok = $true }; return
        }

        '/api/forget' { $b = Read-Body $ctx; $j = $Jobs["$($b.id)"]; if ($j -and -not (Test-Running $j)) { Remove-ToolJob "$($b.id)" }; Send-Json $ctx @{ ok = $true }; return }

        '/api/export' {
            $b = Read-Body $ctx; $j = $Jobs["$($b.id)"]
            if (-not $j -or -not $j.Table -or -not $j.Table.data.Count) { Send-Err $ctx 404 'no-result'; return }
            if ($j.Secret -and $b.confirmSensitive -ne $true) { Send-Err $ctx 400 'needs-confirm-sensitive'; return }
            $base = Join-Path (Get-TkFolder $DataRoot 'reports') ((Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + $j.Tool.id)
            if ($b.format -eq 'csv') { $path = Export-TkCsv -Table $j.Table -Path "$base.csv" }
            else { $path = Export-TkHtml -Table $j.Table -Title "$($j.Tool.title."$($j.Lang)") · $($j.Target)" -Path "$base.html" -Status $j.Status -Errors $j.Errors }
            Open-Path $path
            Send-Json $ctx @{ path = $path }; return
        }

        '/api/open' {
            $b = Read-Body $ctx; $t = "$($b.target)".Trim()
            if ($t -and -not (Test-TkTargetName $t)) { Send-Err $ctx 400 'bad-target'; return }
            switch ("$($b.kind)") {
                'rdp'     { if ($t -and -not (Test-TkLocal $t)) { if (-not (Send-Launcher @{ do = 'rdp'; target = $t })) { Start-Process mstsc.exe -ArgumentList "/v:$t" } } }
                # ניהול מחשב צריך הרשאות מנהל, ולכן נפתח מהשרת עצמו
                'mgmt'    { if (-not $t -or (Test-TkLocal $t)) { Start-Process compmgmt.msc } else { Start-Process compmgmt.msc -ArgumentList "/computer=$t" } }
                'reports' { Open-Path (Get-TkFolder $DataRoot 'reports') }
                'logs'    { Open-Path (Get-TkFolder $DataRoot 'logs') }
                'file'    {
                    $f = Resolve-TkReport "$($b.path)" (Get-TkFolder $DataRoot 'reports')
                    if (-not $f) { Send-Err $ctx 403 'bad-path'; return }
                    Open-Path $f
                }
                default   { Send-Err $ctx 400 'bad-param' 'kind'; return }
            }
            Send-Json $ctx @{ ok = $true }; return
        }

        '/api/notify' {
            # הודעת Windows בסיום כלי ארוך כשהחלון לא בחזית. הטקסט נבנה כאן ולא מגיע מהדפדפן.
            $b = Read-Body $ctx; $j = $Jobs["$($b.id)"]
            if ($j -and $j.Result) {
                $label = switch ($j.Status) { 'OK' { Get-TkText 'הסתיים בהצלחה' 'Finished' $j.Lang } 'PARTIAL' { Get-TkText 'הסתיים חלקית' 'Finished with some failures' $j.Lang } 'FAILED' { Get-TkText 'נכשל' 'Failed' $j.Lang } default { Get-TkText 'נעצר' 'Stopped' $j.Lang } }
                [void](Send-Launcher @{ do = 'notify'; title = "$($j.Tool.title."$($j.Lang)")"; text = "$label · $($j.Target)" })
            }
            Send-Json $ctx @{ ok = $true }; return
        }

        '/api/quit' { Send-Json $ctx @{ ok = $true }; $script:Running = $false; return }

        default { Send-Err $ctx 404 'no-endpoint' }
    }
}

function Invoke-Session($ctx) {
    # החלפת הקוד החד-פעמי בטוקן. שימוש שני באותו קוד אומר שמישהו קרא אותו משורת הפקודה: סוגרים הכול.
    $b = $null; try { $b = Read-Body $ctx } catch { Write-Verbose 'Session request was not JSON' }
    $code = "$($b.code)"
    if ($Session.Used -and $code -ceq $Session.Code) {
        $Session.Token = New-Secret
        try { Write-TkLog -DataRoot $DataRoot -ToolId 'security' -Target 'localhost' -Status 'FAILED' -Rows 0 -ErrorText 'One-time code used twice. Session closed.' } catch { Write-Verbose 'Log is not writable' }
        Send-Err $ctx 401 'code-reused'; $script:Running = $false; return
    }
    if ($Session.Used -or $Session.Bad -ge 5 -or (Get-Date) -gt $Session.Expires -or $code -cne $Session.Code) { $Session.Bad++; Send-Err $ctx 401 'bad-code'; return }
    $Session.Used = $true
    Send-Json $ctx @{ token = $Session.Token }
}

function Invoke-Request($ctx) {
    $req = $ctx.Request
    $path = $req.Url.AbsolutePath
    # הגנה מ-DNS rebinding: רק Host של 127.0.0.1 עם הפורט שלנו, ורק מהדף שלנו
    if ("$($req.Headers['Host'])" -cne "127.0.0.1:$Port") { Send-Err $ctx 403 'forbidden'; return }
    $origin = $req.Headers['Origin']
    if ($origin -and $origin -cne "http://127.0.0.1:$Port") { Send-Err $ctx 403 'forbidden'; return }
    if ($path.StartsWith('/api/')) {
        if ($req.ContentLength64 -gt 1MB) { Send-Err $ctx 413 'too-large'; return }
        if ($req.HttpMethod -eq 'POST' -and "$($req.ContentType)" -notlike 'application/json*') { Send-Err $ctx 415 'json-only'; return }
        if ($path -eq '/api/session' -and $req.HttpMethod -eq 'POST') { Invoke-Session $ctx; return }
        if ("$($req.Headers['X-Tk-Token'])" -cne $Session.Token) { Send-Err $ctx 401 'unauthorized'; return }
        try { Invoke-Api $ctx $path } catch { Send-Err $ctx 500 'server' '' $_.Exception.Message }
        return
    }
    if ($req.HttpMethod -notin 'GET', 'HEAD') { Send-Err $ctx 405 'method'; return }
    if ($path -eq '/' -or -not $path) { $path = '/index.html' }
    $full = Join-Path $Web $path.TrimStart('/').Replace('/', '\')
    if (-not (Test-TkPathInside $full $Web)) { Send-Err $ctx 403 'forbidden'; return }
    $full = [System.IO.Path]::GetFullPath($full)
    if (-not (Test-Path -LiteralPath $full -PathType Leaf)) { Send-Err $ctx 404 'not-found'; return }
    $ext = [System.IO.Path]::GetExtension($full).ToLower()
    $type = $Mime[$ext]; if (-not $type) { $type = 'application/octet-stream' }
    Send-Byte $ctx 200 ([System.IO.File]::ReadAllBytes($full)) $type $(if ($ext -eq '.html') { 'no-store' } else { 'max-age=86400' })
}

$IsAdmin = (New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

# ---------- הפעלה ----------
$listener = $null
for ($try = 0; $try -lt 5 -and -not $listener; $try++) {
    $l = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, 0); $l.Start(); $Port = $l.LocalEndpoint.Port; $l.Stop()
    try { $listener = New-Object System.Net.HttpListener; $listener.Prefixes.Add("http://127.0.0.1:$Port/"); $listener.Start() } catch { $listener = $null }
}
if (-not $listener) { return }
$pipeClient = $null
if ($Pipe) {
    try {
        $pipeClient = New-Object System.IO.Pipes.NamedPipeClientStream('.', $Pipe, [System.IO.Pipes.PipeDirection]::InOut, [System.IO.Pipes.PipeOptions]::Asynchronous)
        $pipeClient.Connect(10000)
        $script:PipeOut = $pipeClient
        $Session.Expires = (Get-Date).AddSeconds(60)
        [void](Send-Launcher @{ port = $Port; code = $Session.Code })
    } catch { $listener.Close(); return }
}
try {
    while ($script:Running -and $listener.IsListening) {
        $ar = $listener.BeginGetContext($null, $null)
        while (-not $ar.AsyncWaitHandle.WaitOne(1000)) {
            Clear-OldJob
            # החלון נסגר: אין Ping שלוש דקות, ואין כלי שרץ
            $busy = @($Jobs.Values | Where-Object { Test-Running $_ }).Count
            if ($busy -eq 0 -and ((Get-Date) - $script:LastPing).TotalSeconds -gt 180) { $script:Running = $false; break }
        }
        if (-not $script:Running) { break }
        Clear-OldJob
        Invoke-Request $listener.EndGetContext($ar)
    }
} finally {
    foreach ($id in @($Jobs.Keys)) { Remove-ToolJob $id }
    $script:Cred = $null
    $listener.Stop(); $listener.Close()
    if ($pipeClient) { $pipeClient.Dispose() }
}
