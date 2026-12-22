# הקטלוג מול הקבצים, התרגום, ושום מילה בעברית מחוץ ל-T
BeforeDiscovery {
    $App = Split-Path -Parent $PSScriptRoot
    $tools = (Get-Content (Join-Path $App 'catalog.json') -Raw -Encoding UTF8 | ConvertFrom-Json).tools | ForEach-Object { @{ t = $_; id = $_.id } }
    $files = Get-ChildItem (Join-Path $App 'tools') -Recurse -Filter *.ps1 | ForEach-Object { @{ path = $_.FullName; name = $_.Name } }
}
BeforeAll {
    $App = Split-Path -Parent $PSScriptRoot
    Import-Module (Join-Path $App 'modules\Toolkit.Core.psm1') -Force
    $Catalog = Get-TkCatalog $App
}

Describe 'Catalog' {
    It 'has unique ids and known categories' {
        @($Catalog.tools.id | Group-Object | Where-Object Count -gt 1).Count | Should -Be 0
        @($Catalog.tools | Where-Object { $_.category -notin $Catalog.categories.id }).Count | Should -Be 0
        foreach ($c in $Catalog.categories) { @($Catalog.tools | Where-Object category -eq $c.id).Count | Should -BeGreaterThan 0 }
    }
    It 'uses the same status codes, classes and labels in the web UI' {
        $js = Get-Content (Join-Path $App 'ui-src\src\i18n.jsx') -Raw -Encoding UTF8
        foreach ($k in Get-TkStatusCode) { $js | Should -Match ([regex]::Escape("${k}: ['$(Get-TkStatusClass $k)', '$(Get-TkStatusLabel $k 'he')', '$(Get-TkStatusLabel $k 'en')']")) }
    }
    It 'lists every tool file' {
        $used = $Catalog.tools.file | ForEach-Object { $_.Replace('/', '\').ToLower() }
        $extra = Get-ChildItem (Join-Path $App 'tools') -Recurse -Filter *.ps1 | Where-Object { $_.Name -notlike '_*' } | ForEach-Object { $_.FullName.Substring((Join-Path $App 'tools\').Length).ToLower() } | Where-Object { $_ -notin $used }
        $extra | Should -BeNullOrEmpty
    }
}

Describe 'Tool <id>' -ForEach $tools {
    It 'is complete' {
        Test-Path (Join-Path $App "tools\$($t.file)") | Should -BeTrue
        $t.risk | Should -BeIn 'read', 'change', 'sensitive'
        $t.runOn | Should -BeIn 'target', 'local', 'dc', 'console'
        foreach ($k in 'title', 'desc') { $t.$k.he | Should -Match '[א-ת]'; $t.$k.en | Should -Match '[A-Za-z]'; $t.$k.en | Should -Not -Match '[א-ת]' }
        if ($t.risk -eq 'change') { $t.actions.he | Should -Not -BeNullOrEmpty; $t.actions.en | Should -Not -BeNullOrEmpty }
    }
    It 'has parameters the script really reads' {
        $src = Get-Content (Join-Path $App "tools\$($t.file)") -Raw -Encoding UTF8
        foreach ($p in @($t.params)) { if (-not $p) { continue }
            $src | Should -Match ([regex]::Escape("`$P.$($p.name)"))
            $p.label.he | Should -Match '[א-ת]'; $p.label.en | Should -Not -Match '[א-ת]'; $p.label.en | Should -Not -BeNullOrEmpty
            if ($p.type -eq 'yesno') { $p.default | Should -BeIn 'yes', 'no' }
        }
    }
}

Describe 'Script <name>' -ForEach $files {
    BeforeAll { $tok = $null; $err = $null; $ast = [Management.Automation.Language.Parser]::ParseFile($path, [ref]$tok, [ref]$err) }
    It 'parses' { $err | Should -BeNullOrEmpty }
    It 'has every Hebrew text inside T with an English text beside it' {
        $bad = $ast.FindAll({ param($n) $n -is [Management.Automation.Language.StringConstantExpressionAst] -or $n -is [Management.Automation.Language.ExpandableStringExpressionAst] }, $true) | Where-Object { $_.Value -match '[א-ת]' } | Where-Object {
            $n = $_; $ok = $false
            while ($n) {
                if ($n -is [Management.Automation.Language.CommandAst] -and $n.GetCommandName() -eq 'T') {
                    $ok = $n.CommandElements.Count -eq 3 -and $n.CommandElements[2].Extent.Text -notmatch '[א-ת]'; break
                }
                $n = $n.Parent
            }
            # תבנית חיפוש בפלט של Windows (אנגלית|עברית), או ערך ישן שעדיין מתקבל בקלט ('כן', 'בטל')
            -not $ok -and $_.Value -notin 'כן', 'בטל' -and $_.Value -notmatch '[A-Za-z]{4}.*\|\S'
        }
        @($bad | ForEach-Object { "$($_.Extent.StartLineNumber): $($_.Value)" }) | Should -BeNullOrEmpty
    }
    It 'uses only known status codes' {
        $known = Get-TkStatusCode
        $src = Get-Content $path -Raw -Encoding UTF8
        foreach ($m in [regex]::Matches($src, "\bStatus = '([^']*)'")) { if ($m.Groups[1].Value) { $m.Groups[1].Value | Should -BeIn $known } }
    }
}
