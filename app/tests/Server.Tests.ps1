# בדיקות לשרת המקומי: שרת אמיתי על 127.0.0.1, עם קטלוג וכלים מזויפים בתיקייה זמנית. אף כלי אמיתי לא רץ.
BeforeAll {
    $App = Split-Path -Parent $PSScriptRoot
    $Box = Join-Path $TestDrive 'app'; $Data = Join-Path $TestDrive 'data'
    New-Item -ItemType Directory -Path "$Box\modules", "$Box\tools", "$Box\web", "$Box\web-private", "$Data\reports" | Out-Null
    Copy-Item "$App\Start-Toolkit.ps1", "$App\VERSION" $Box
    Copy-Item "$App\modules\Toolkit.Core.psm1" "$Box\modules"
    Set-Content "$Box\web\index.html" '<!doctype html><title>t</title>'; Set-Content "$Box\web-private\x.txt" 'PRIVATE'
    Set-Content "$Data\reports\a.exe" 'x'; Set-Content "$Data\out.html" 'x'
    Set-Content "$Data\config.json" '{"OrgName":"Demo","VirusTotalApiKey":"0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef","Servers":[{"Name":"SRV-A"}]}' -Encoding UTF8
    $n = { param($x) @{ he = "כלי $x"; en = "Tool $x" } }
    @{ categories = @(@{ id = 'c'; he = 'ק'; en = 'C' }); tools = @(
        @{ id = 't-read'; category = 'c'; risk = 'read'; runOn = 'local'; file = 'read.ps1'; title = (& $n 1); desc = (& $n 1); params = @(@{ name = 'Days'; label = (& $n 1); type = 'number'; default = ''; required = $true }) }
        @{ id = 't-change'; category = 'c'; risk = 'change'; runOn = 'local'; file = 'change.ps1'; title = (& $n 2); desc = (& $n 2); actions = (& $n 2) }
        @{ id = 't-secret'; category = 'c'; risk = 'sensitive'; runOn = 'local'; file = 'secret.ps1'; title = (& $n 3); desc = (& $n 3) }
        @{ id = 't-dc'; category = 'c'; risk = 'read'; runOn = 'dc'; file = 'read.ps1'; title = (& $n 4); desc = (& $n 4) }
        @{ id = 't-escape'; category = 'c'; risk = 'read'; runOn = 'local'; file = '..\..\evil.ps1'; title = (& $n 5); desc = (& $n 5) }
    ) } | ConvertTo-Json -Depth 8 | Set-Content "$Box\catalog.json" -Encoding UTF8
    Set-Content "$Box\tools\read.ps1" 'param([hashtable]$P=@{}) [pscustomobject]@{ Days = $P.Days; Status = "ok" }; [pscustomobject]@{ Days = "=1+1"; Status = "failed"; Extra = $P.Lang }'
    Set-Content "$Box\tools\change.ps1" "param([hashtable]`$P=@{}) Set-Content '$Data\changed.txt' 'x'; [pscustomobject]@{ Status = 'done' }"
    Set-Content "$Box\tools\secret.ps1" 'param([hashtable]$P=@{}) [pscustomobject]@{ "*Key" = "S3CR3T"; Status = "ok" }'
    Set-Content "$TestDrive\evil.ps1" "param([hashtable]`$P=@{}) Set-Content '$Data\evil.txt' 'x'"

    function Start-Box {
        # אותו צד מפעיל כמו ב-Start-Toolkit.ps1, בלי הרשאות מנהל ובלי דפדפן
        $name = 'tk-test-' + [guid]::NewGuid().ToString('N')
        $pipe = New-Object System.IO.Pipes.NamedPipeServerStream($name, 'InOut', 1, 'Byte', 'Asynchronous', 65536, 65536)
        $pr = Start-Process powershell.exe -PassThru -WindowStyle Hidden -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$Box\Start-Toolkit.ps1`" -Serve -Pipe $name -DataRoot `"$Data`""
        $ar = $pipe.BeginWaitForConnection($null, $null)
        if (-not $ar.AsyncWaitHandle.WaitOne(30000)) { throw 'server did not connect' }
        $pipe.EndWaitForConnection($ar)
        $rd = New-Object System.IO.StreamReader($pipe, [Text.Encoding]::UTF8)
        $o = $rd.ReadLine() | ConvertFrom-Json
        @{ proc = $pr; pipe = $pipe; reader = $rd; base = "http://127.0.0.1:$($o.port)"; port = $o.port; code = $o.code; token = '' }
    }
    function Stop-Box($s) { if (-not $s.proc.HasExited) { $s.proc.Kill() }; $s.proc.WaitForExit(5000) | Out-Null; $s.pipe.Dispose() }
    function Invoke-Box($s, [string]$path, $body, [hashtable]$headers = @{}, [string]$method = '', [string]$type = 'application/json', [switch]$NoToken) {
        $q = [Net.HttpWebRequest]::Create($s.base + $path); $q.Timeout = 8000; $q.AllowAutoRedirect = $false; $q.Proxy = $null
        $q.Method = $(if ($method) { $method } elseif ($null -ne $body) { 'POST' } else { 'GET' })
        if ($s.token -and -not $NoToken) { $q.Headers['X-Tk-Token'] = $s.token }
        foreach ($k in $headers.Keys) { if ($k -eq 'Host') { $q.Host = $headers[$k] } else { $q.Headers[$k] = $headers[$k] } }
        if ($q.Method -eq 'POST') { $b = [Text.Encoding]::UTF8.GetBytes($(if ($body -is [string]) { $body } else { ConvertTo-Json $body -Depth 6 -Compress })); $q.ContentType = $type; $q.ContentLength = $b.Length; $st = $q.GetRequestStream(); $st.Write($b, 0, $b.Length); $st.Close() }
        try { $r = $q.GetResponse() } catch { $r = $_.Exception.InnerException.Response; if (-not $r) { $r = $_.Exception.Response }; if (-not $r) { throw } }
        $txt = (New-Object IO.StreamReader($r.GetResponseStream(), [Text.Encoding]::UTF8)).ReadToEnd()
        $j = $null; if ("$($r.ContentType)" -like 'application/json*') { $j = $txt | ConvertFrom-Json }
        $out = @{ code = [int]$r.StatusCode; text = $txt; json = $j; headers = $r.Headers }; $r.Close(); $out
    }
    function Connect-Box($s) { $s.token = (Invoke-Box $s '/api/session' @{ code = $s.code }).json.token }
    function Wait-Tool($s, $id) { for ($i = 0; $i -lt 60; $i++) { $r = Invoke-Box $s "/api/job?id=$id"; if ($r.code -ne 200 -or $r.json.state -eq 'done') { return $r }; Start-Sleep -Milliseconds 300 }; throw 'timeout' }
    $S = Start-Box; Connect-Box $S
}
AfterAll { if ($S) { Stop-Box $S } }

Describe 'Session' {
    It 'keeps the token and the code out of every command line' {
        $cl = (Get-CimInstance Win32_Process -Filter "ProcessId=$($S.proc.Id)").CommandLine
        $cl | Should -Not -Match $S.token; $cl | Should -Not -Match $S.code
    }
    It 'rejects a wrong code, and closes everything when a code is used twice' {
        $x = Start-Box
        try {
            (Invoke-Box $x '/api/session' @{ code = 'nope' }).code | Should -Be 401
            Connect-Box $x; $x.token | Should -Match '^[0-9a-f]{64}$'
            (Invoke-Box $x '/api/ping').code | Should -Be 200
            (Invoke-Box $x '/api/session' @{ code = $x.code }).code | Should -Be 401
            $x.proc.WaitForExit(8000) | Should -BeTrue
        } finally { Stop-Box $x }
    }
    It 'locks the code after five wrong attempts' {
        $x = Start-Box
        try { 1..5 | ForEach-Object { [void](Invoke-Box $x '/api/session' @{ code = "$_" }) }; (Invoke-Box $x '/api/session' @{ code = $x.code }).code | Should -Be 401 } finally { Stop-Box $x }
    }
}

Describe 'Access' {
    It 'needs the exact token' {
        (Invoke-Box $S '/api/ping' -NoToken).code | Should -Be 401
        (Invoke-Box $S '/api/ping' -NoToken -headers @{ 'X-Tk-Token' = $S.token.ToUpper() }).code | Should -Be 401
        (Invoke-Box $S '/api/ping').code | Should -Be 200
    }
    It 'rejects another Host or Origin' {
        (Invoke-Box $S '/api/ping' -headers @{ Host = "evil.example:$($S.port)" }).code | Should -Not -Be 200
        (Invoke-Box $S '/api/ping' -headers @{ Host = "localhost:$($S.port)" }).code | Should -Not -Be 200
        (Invoke-Box $S '/api/ping' -headers @{ Origin = 'http://evil.example' }).code | Should -Be 403
    }
    It 'accepts only JSON posts, and never runs a tool by GET' {
        (Invoke-Box $S '/api/run' 'toolId=t-read' -type 'text/plain').code | Should -Be 415
        (Invoke-Box $S '/api/run').code | Should -Be 405
    }
    It 'sends the security headers on <_>' -ForEach '/', '/api/ping', '/missing' {
        $h = (Invoke-Box $S $_).headers
        $h['Content-Security-Policy'] | Should -Match "frame-ancestors 'none'"; $h['Content-Security-Policy'] | Should -Not -Match 'unsafe'
        $h['X-Content-Type-Options'] | Should -Be 'nosniff'; $h['Referrer-Policy'] | Should -Be 'no-referrer'
    }
    It 'does not serve files outside web: <_>' -ForEach '/..%5cweb-private%5cx.txt', '/..%2fweb-private/x.txt', '/%2e%2e%5cStart-Toolkit.ps1', '/..%5c..%5cdata%5cconfig.json' {
        $r = Invoke-Box $S $_; $r.code | Should -BeIn 400, 403, 404; $r.text | Should -Not -Match 'PRIVATE|param\(|OrgName'
    }
}

Describe 'Opening files' {
    It 'refuses <_>' -ForEach '\reports\..\out.html', '\reports\a.exe', '\out.html', '\reports\..\..\app\Start-Toolkit.ps1' {
        $r = Invoke-Box $S '/api/open' @{ kind = 'file'; path = "$Data$_" }; $r.code | Should -Be 403; $r.json.error | Should -Be 'bad-path'
    }
    It 'refuses a bad target' { (Invoke-Box $S '/api/open' @{ kind = 'rdp'; target = 'x /admin' }).code | Should -Be 400 }
    It 'hands a real report to the launcher, which runs without admin rights' {
        Set-Content "$Data\reports\ok.html" 'x'
        (Invoke-Box $S '/api/open' @{ kind = 'file'; path = "$Data\reports\ok.html" }).code | Should -Be 200
        $m = $S.reader.ReadLine() | ConvertFrom-Json; $m.do | Should -Be 'open'; $m.path | Should -Be "$Data\reports\ok.html"
    }
}

Describe 'Running tools' {
    It 'refuses a change or sensitive tool without a real confirmation' {
        foreach ($c in $null, $false, 'true', 1) { foreach ($t in 't-change', 't-secret') { $r = Invoke-Box $S '/api/run' @{ toolId = $t; confirmed = $c }; $r.code | Should -Be 400; $r.json.error | Should -Be 'needs-confirm' } }
        Test-Path "$Data\changed.txt" | Should -BeFalse
    }
    It 'runs a change tool after a confirmation' {
        $r = Invoke-Box $S '/api/run' @{ toolId = 't-change'; confirmed = $true }; (Wait-Tool $S $r.json.id).json.status | Should -Be 'OK'; Test-Path "$Data\changed.txt" | Should -BeTrue
    }
    It 'checks parameters and targets' {
        (Invoke-Box $S '/api/run' @{ toolId = 't-read' }).json.error | Should -Be 'missing-param'
        (Invoke-Box $S '/api/run' @{ toolId = 't-read'; params = @{ Days = '5; calc' } }).json.error | Should -Be 'bad-number'
        (Invoke-Box $S '/api/run' @{ toolId = 't-read'; target = 'a b'; params = @{ Days = '5' } }).json.error | Should -Be 'bad-target'
        (Invoke-Box $S '/api/run' @{ toolId = 't-dc' }).json.error | Should -Be 'no-dc'
        (Invoke-Box $S '/api/run' @{ toolId = 'nope' }).code | Should -Be 404
        (Invoke-Box $S '/api/run' @{ toolId = 't-escape' }).code | Should -Be 500; Test-Path "$Data\evil.txt" | Should -BeFalse
    }
    It 'reports a partial result, in the chosen language, and writes the log and history' {
        $r = Invoke-Box $S '/api/run' @{ toolId = 't-read'; lang = 'en'; params = @{ Days = '7' } }
        $j = (Wait-Tool $S $r.json.id).json
        $j.status | Should -Be 'PARTIAL'; $j.columns | Should -Be 'Days', 'Status', 'Extra'; $j.data[1][2] | Should -Be 'en'; $j.data[0].Count | Should -Be 3
        Get-Content "$Data\logs\toolkit-*.log" -Raw | Should -Match 't-read \| localhost \| Days=7 \| PARTIAL'
        (Invoke-Box $S '/api/bootstrap').json.history[0].status | Should -Be 'PARTIAL'
        $e = Invoke-Box $S '/api/export' @{ id = $r.json.id; format = 'csv' }; $e.code | Should -Be 200; Get-Content $e.json.path -Raw | Should -Match "'=1\+1"; [void]$S.reader.ReadLine()
    }
    It 'protects and forgets a sensitive result' {
        $r = Invoke-Box $S '/api/run' @{ toolId = 't-secret'; confirmed = $true }; $j = (Wait-Tool $S $r.json.id).json
        $j.secret | Should -BeTrue; $j.secretCols | Should -Be 0; $j.keepSeconds | Should -Be 300
        (Invoke-Box $S '/api/export' @{ id = $r.json.id; format = 'csv' }).json.error | Should -Be 'needs-confirm-sensitive'
        (Invoke-Box $S '/api/forget' @{ id = $r.json.id }).code | Should -Be 200
        (Invoke-Box $S "/api/job?id=$($r.json.id)").code | Should -Be 404
        Get-ChildItem $Data -Recurse -File | Get-Content -Raw | Should -Not -Match 'S3CR3T'
    }
}

Describe 'Settings' {
    It 'never returns the API key, and keeps it when it is left empty' {
        $c = Invoke-Box $S '/api/config'; $c.text | Should -Not -Match '0123456789abcdef'; $c.json.hasVtKey | Should -BeTrue
        $c.json.config.OrgName = 'New'; (Invoke-Box $S '/api/config' @{ config = $c.json.config }).code | Should -Be 200
        $f = Get-Content "$Data\config.json" -Raw | ConvertFrom-Json; $f.OrgName | Should -Be 'New'; $f.VirusTotalApiKey.Length | Should -Be 64
    }
    It 'names the wrong field' {
        $r = Invoke-Box $S '/api/config' @{ config = @{ Servers = @(@{ Name = 'bad name' }) } }; $r.code | Should -Be 400; $r.json.problems[0].field | Should -Be 'Servers[0].Name'
    }
    It 'saves preferences and reports health' {
        [void](Invoke-Box $S '/api/prefs' @{ lang = 'en'; favorites = @('t-read') }); $b = (Invoke-Box $S '/api/bootstrap').json; $b.lang | Should -Be 'en'; $b.favorites | Should -Be 't-read'
        [void](Invoke-Box $S '/api/prefs' @{ favorites = @() }); (Invoke-Box $S '/api/bootstrap').json.favorites.Count | Should -Be 0
        $h = (Invoke-Box $S '/api/health').json.items; ($h | Where-Object id -eq 'powershell').status | Should -Be 'ok'; $h.Count | Should -BeGreaterThan 9
    }
    It 'stops on quit' { [void](Invoke-Box $S '/api/quit' @{}); $S.proc.WaitForExit(8000) | Should -BeTrue }
}
