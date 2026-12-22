# בדיקות לליבה. לא מריצות אף כלי אמיתי ולא פונות לרשת.
BeforeAll {
    $App = Split-Path -Parent $PSScriptRoot
    Import-Module (Join-Path $App 'modules\Toolkit.Core.psm1') -Force
    function New-Dir { $d = Join-Path $TestDrive ([guid]::NewGuid().ToString('N')); New-Item -ItemType Directory -Path $d | Out-Null; $d }
}

Describe 'Report paths' {
    BeforeAll {
        $base = New-Dir
        $rep = Join-Path $base 'reports'; New-Item -ItemType Directory -Path $rep, "$base\reports-evil" | Out-Null
        foreach ($f in 'a.html', 'a.csv', 'a.exe', 'a.html.exe') { Set-Content (Join-Path $rep $f) 'x' }
        Set-Content "$base\out.html" 'x'; Set-Content "$base\out.exe" 'x'; Set-Content "$base\reports-evil\a.html" 'x'
    }
    It 'accepts html and csv inside the folder' {
        Resolve-TkReport "$rep\a.html" $rep | Should -Be "$rep\a.html"
        Resolve-TkReport "$rep\A.CSV" $rep | Should -Not -BeNullOrEmpty
    }
    It 'rejects <_>' -ForEach '\..\out.html', '\..\out.exe', '\..\..\..\..\Windows\System32\calc.exe', '/../out.html', '\a.exe', '\a.html.exe', '\missing.html', '', '\a.html:s.csv' {
        Resolve-TkReport "$rep$_" $rep | Should -BeNullOrEmpty
    }
    It 'rejects a sibling folder that shares the prefix' { Resolve-TkReport "$base\reports-evil\a.html" $rep | Should -BeNullOrEmpty }
    It 'rejects the folder itself and empty input' { Test-TkPathInside $rep $rep | Should -BeFalse; Test-TkPathInside '' $rep | Should -BeFalse }
}

Describe 'CSV safety' {
    It 'neutralises <_>' -ForEach '=1+1', '+cmd', '-cmd|x', '@SUM(A1)', ' =1+1', "`t=1", '=HYPERLINK("http://x")', '-1+1', '+1-1*2' {
        Protect-TkCsvValue $_ | Should -Be ("'" + $_)
    }
    It 'keeps <_> as is' -ForEach '-5', '-5.25', '+3', '-1,234.5', '-12%', 'abc', '10-20', 'a=b', '', '22/12/2026' {
        Protect-TkCsvValue $_ | Should -Be $_
    }
}

Describe 'Table' {
    BeforeAll {
        $rows = [pscustomobject]@{ Name = 'a'; Status = 'ok' }, [pscustomobject]@{ Name = 'b'; Status = 'crit'; '*Secret' = 's1'; Extra = '=1+1' }
        $t = ConvertTo-TkTable $rows 'en'
        $dir = New-Dir
    }
    It 'takes the union of all columns' { $t.columns | Should -Be 'Name', 'Status', 'Secret', 'Extra'; $t.data[0].Count | Should -Be 4 }
    It 'marks secret columns and status codes' { $t.secretCols | Should -Be 2; $t.codes | Should -Be 'ok', 'crit'; $t.statusCol | Should -Be 1 }
    It 'handles no output, plain strings and one row' {
        (ConvertTo-TkTable $null).data.Count | Should -Be 0
        (ConvertTo-TkTable 'x' 'en').columns | Should -Be 'Output'
        (ConvertTo-TkTable $rows[0] 'en').data[0].Count | Should -Be 2
    }
    It 'exports every column to CSV, with labels and safe values' {
        $c = Get-Content (Export-TkCsv $t "$dir\x.csv") -Encoding UTF8
        $c[0] | Should -Be '"Name","Status","Secret","Extra"'
        $c[2] | Should -Be '"b","Critical","s1","''=1+1"'
    }
    It 'exports every column to HTML, escaped, with the partial note' {
        $x = ConvertTo-TkTable ([pscustomobject]@{ A = '<script>1</script>'; Status = 'warn' }) 'he'
        $h = Get-Content (Export-TkHtml $x '<b>t' "$dir\x.html" -Status 'PARTIAL' -Errors '<i>e') -Raw -Encoding UTF8
        $h | Should -Not -Match '<script>|<b>t|<i>e'; $h | Should -Match 'תוצאה חלקית'; $h | Should -Match 'dir="rtl"'; $h | Should -Match "default-src 'none'"
        InModuleScope Toolkit.Core { Format-TkBidi '41.2 GB פנוי <b>' } | Should -Be ('<bdi dir="rtl">' + [char]0x2066 + '41.2 GB' + [char]0x2069 + ' פנוי &lt;b&gt;</bdi>')
        InModuleScope Toolkit.Core { Format-TkBidi 'D:' } | Should -Be '<bdi>D:</bdi>'
        (Get-Content (Export-TkHtml $t 't' "$dir\y.html") -Raw -Encoding UTF8) | Should -Match 'Extra'
    }
}

Describe 'Run status' {
    It '<want> for <state>, errors=<e>, codes=<c>' -ForEach @(
        @{ want = 'OK'; state = 'Completed'; e = 0; c = @('ok', 'crit') }
        @{ want = 'OK'; state = 'Completed'; e = 0; c = @() }
        @{ want = 'PARTIAL'; state = 'Completed'; e = 1; c = @('ok') }
        @{ want = 'PARTIAL'; state = 'Completed'; e = 0; c = @('ok', 'unreachable') }
        @{ want = 'PARTIAL'; state = 'Failed'; e = 1; c = @('', 'done') }
        @{ want = 'FAILED'; state = 'Completed'; e = 0; c = @('failed') }
        @{ want = 'FAILED'; state = 'Failed'; e = 0; c = @() }
        @{ want = 'FAILED'; state = 'Completed'; e = 2; c = @() }
        @{ want = 'STOPPED'; state = 'Stopped'; e = 0; c = @('ok') }
    ) { Get-TkRunStatus -JobState $state -ErrorCount $e -Codes $c -RowCount $c.Count | Should -Be $want }
    It 'maps every code to a label in both languages' {
        foreach ($k in Get-TkStatusCode) { Get-TkStatusLabel $k 'he' | Should -Match '[א-ת]'; Get-TkStatusLabel $k 'en' | Should -Match '^[A-Za-z ]+$' }
        Get-TkStatusClass 'unreachable' | Should -Be 'crit'; Get-TkStatusClass 'קריטי' | Should -Be ''
    }
}

Describe 'Log and history' {
    It 'keeps one line and eight fields for a forged value' {
        $d = New-Dir
        Write-TkLog -DataRoot $d -ToolId "x`r`n2026-01-01 00:00:00 | EVIL" -Target "a|b" -UserParams @{ q = "1`n2|3$([char]0x2028)4" } -Status 'OK' -Rows 1 -ErrorText "e`r`ne|e"
        $l = @(Get-Content (Get-ChildItem "$d\logs\toolkit-*.log").FullName -Encoding UTF8)
        $l.Count | Should -Be 1; ($l[0] -split ' \| ').Count | Should -Be 8; $l[0] | Should -Not -Match ([char]0x2028)
    }
    It 'stores history newest first and never stores credentials' {
        $d = New-Dir
        $tool = [pscustomobject]@{ params = @([pscustomobject]@{ name = 'Name' }, [pscustomobject]@{ name = 'JoinCred'; type = 'credential' }) }
        $sec = New-Object Security.SecureString; 'pw'.ToCharArray() | ForEach-Object { $sec.AppendChar($_) }
        $up = Get-TkUserParam $tool @{ Name = 'n1'; JoinCred = (New-Object PSCredential 'user1', $sec); _VtKey = 'KEY' }
        $up.Keys | Should -Be 'Name', 'JoinCred'; $up.JoinCred | Should -Be 'user1'
        Add-TkHistory $d 't1' 'pc' $up 'OK' 1; Add-TkHistory $d 't2' 'pc' $null 'FAILED' 0
        $h = @(Get-TkHistory $d); $h.Count | Should -Be 2; $h[0].id | Should -Be 't2'; $h[1].params.Name | Should -Be 'n1'
        Get-Content "$d\logs\history.jsonl" -Raw | Should -Not -Match 'KEY|pw'
    }
}

Describe 'Config' {
    It 'reports a missing file' { (Get-TkConfig (New-Dir)).state | Should -Be 'missing' }
    It 'recognises the example' { $d = New-Dir; Copy-Item (Join-Path $App 'config.example.json') "$d\config.json"; $c = Get-TkConfig $d; $c.problems | Should -BeNullOrEmpty; $c.state | Should -Be 'example' }
    It 'reports broken JSON without leaking the content' {
        $d = New-Dir; Set-Content "$d\config.json" "{`n `"VirusTotalApiKey`": `"SECRETKEY`",`n oops" -Encoding UTF8
        $c = Get-TkConfig $d; $c.state | Should -Be 'broken'; (ConvertTo-Json $c.problems) | Should -Not -Match 'SECRETKEY'
    }
    It 'points at <field> (<code>)' -ForEach @(
        @{ json = '{"DomainController":"a b"}'; field = 'DomainController'; code = 'bad-name' }
        @{ json = '{"Servers":[{"Name":"OK1"},{"Name":"x;calc"}]}'; field = 'Servers[1].Name'; code = 'bad-name' }
        @{ json = '{"Servers":[{"Roles":["SQL"]}]}'; field = 'Servers[0].Name'; code = 'missing' }
        @{ json = '{"Servers":[{"Name":"A","SqlInstances":["a b"]}]}'; field = 'Servers[0].SqlInstances'; code = 'bad-instance' }
        @{ json = '{"Targets":["ok","../x"]}'; field = 'Targets[1]'; code = 'bad-name' }
        @{ json = '{"BackupFolders":[{"Path":"backup"}]}'; field = 'BackupFolders[0].Path'; code = 'bad-path' }
        @{ json = '{"StandardApps":["Google.Chrome","a b"]}'; field = 'StandardApps[1]'; code = 'bad-app' }
        @{ json = '{"VirusTotalApiKey":"123"}'; field = 'VirusTotalApiKey'; code = 'bad-key' }
        @{ json = '{"DiskWarnPercent":"abc"}'; field = 'DiskWarnPercent'; code = 'bad-number' }
        @{ json = '{"DiskWarnPercent":10,"DiskCriticalPercent":15}'; field = 'DiskCriticalPercent'; code = 'crit-above-warn' }
    ) {
        $d = New-Dir; Set-Content "$d\config.json" $json -Encoding UTF8
        $c = Get-TkConfig $d; $c.state | Should -Be 'invalid'; @($c.problems).Count | Should -Be 1
        $c.problems[0].field | Should -Be $field; $c.problems[0].code | Should -Be $code
    }
    It 'saves valid settings, keeps unknown fields and the previous file' {
        $d = New-Dir; Set-Content "$d\config.json" '{"OrgName":"Old","MyField":7}' -Encoding UTF8
        @(Save-TkConfig $d ([pscustomobject]@{ OrgName = 'New'; Servers = @([pscustomobject]@{ Name = 'S1' }) })).Count | Should -Be 0
        $c = (Get-TkConfig $d).config; $c.OrgName | Should -Be 'New'; $c.MyField | Should -Be 7; $c.Servers[0].Name | Should -Be 'S1'
        Get-Content "$d\config.previous.json" -Raw | Should -Match 'Old'
    }
    It 'does not write invalid settings' { $d = New-Dir; @(Save-TkConfig $d ([pscustomobject]@{ DomainController = 'a b' })).Count | Should -Be 1; Test-Path "$d\config.json" | Should -BeFalse }
}

Describe 'Prefs, targets and data folder' {
    It 'filters preferences' { $d = New-Dir; Save-TkPref $d 'xx' @('ws-disk', 'ws-disk', '<b>'); $p = Get-TkPref $d; $p.lang | Should -Be 'he'; $p.favorites | Should -Be 'ws-disk' }
    It 'accepts target <_>' -ForEach 'PC-01', 'srv.example.local', '.', 'a' { Test-TkTargetName $_ | Should -BeTrue }
    It 'rejects target <_>' -ForEach 'a b', '-x', 'a;b', "a`n", '..\x', '/v:x', '' { Test-TkTargetName $_ | Should -BeFalse }
    It 'uses the app folder when portable and the recorded folder when installed' {
        $d = New-Dir; Get-TkDataRoot $d | Should -Be $d
        Set-Content "$d\installed.json" '{"dataRoot":"C:\\Data\\X"}' -Encoding UTF8; Get-TkDataRoot $d | Should -Be 'C:\Data\X'
        Set-Content "$d\installed.json" '{}' -Encoding UTF8; Get-TkDataRoot $d | Should -Be (Join-Path $env:ProgramData 'IT-Toolkit')
    }
    It 'saves the morning summary with status codes' {
        $d = New-Dir; $t = ConvertTo-TkTable ([pscustomobject]@{ S = 'srv'; C = 'c'; I = 'item'; Status = 'crit'; D = 'why' }) 'en'
        Save-TkAutoReport $d 'rep-daily' $t | Should -Match 'daily-.*\.html$'
        $x = Get-TkDaily $d; $x.crit | Should -Be 1; $x.top[0].status | Should -Be 'crit'; $x.top[0].details | Should -Be 'why'
    }
}
