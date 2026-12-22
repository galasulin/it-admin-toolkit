# התקנה, שדרוג והסרה בתיקיות זמניות (בלי הרשאות מנהל). ההתקנה המלאה, עם הרשאות ורישום, נבדקת ב-GitHub Actions.
BeforeAll {
    $App = Split-Path -Parent $PSScriptRoot
    $Tmp = Join-Path ([IO.Path]::GetFullPath($env:TEMP)) ('tk-inst-' + [guid]::NewGuid().ToString('N'))
    $Dest = Join-Path $Tmp 'Program'; $Data = Join-Path $Tmp 'Data'
    New-Item -ItemType Directory $Tmp | Out-Null
    function Invoke-Script([string]$file, [string[]]$a) {
        $o = & (Join-Path $PSHOME 'powershell.exe') -NoProfile -ExecutionPolicy Bypass -File $file @a
        [pscustomobject]@{ code = $LASTEXITCODE; out = "$o" }
    }
    function Install-Tk { param([string[]]$more = @()) Invoke-Script (Join-Path $App 'Install.ps1') (@('-Destination', $Dest, '-DataPath', $Data, '-FilesOnly') + $more) }
}
AfterAll { Remove-Item $Tmp -Recurse -Force -ErrorAction SilentlyContinue }

Describe 'Install and uninstall' {
    It 'installs the program and the data folder' {
        $r = Install-Tk; $r.code | Should -Be 0 -Because $r.out
        foreach ($f in 'Start-Toolkit.ps1', 'catalog.json', 'web\index.html', 'modules\Toolkit.Core.psm1', 'installed.json') { Join-Path $Dest $f | Should -Exist }
        foreach ($f in 'ui-src', 'tests', 'qa') { Join-Path $Dest $f | Should -Not -Exist }
        Join-Path $Data 'reports' | Should -Exist
    }
    It 'installs the licences, and the interface keeps the notice that must stay with it' {
        Join-Path $Dest 'LICENSE' | Should -Exist
        $n = Get-Content (Join-Path $Dest 'THIRD-PARTY-NOTICES.txt') -Raw -Encoding UTF8
        foreach ($p in 'react ', 'react-dom ', 'gsap ', 'lenis ', 'motion-dom ', 'framer-motion ', '@fontsource/ibm-plex-mono ', 'React Bits') { $n | Should -Match "(?m)^$([regex]::Escape($p))" }
        Get-Content (Get-ChildItem (Join-Path $Dest 'web\assets\*.js')).FullName -Raw -Encoding UTF8 | Should -Match 'https://gsap\.com/standard-license'
    }
    It 'points the installed copy at the data folder' {
        Import-Module (Join-Path $Dest 'modules\Toolkit.Core.psm1') -Force
        Get-TkDataRoot $Dest | Should -Be $Data
        Test-TkInstalled $Dest | Should -BeTrue
        Remove-Module Toolkit.Core
    }
    It 'keeps settings and reports on upgrade, and removes files that no longer exist' {
        Set-Content (Join-Path $Data 'config.json') '{"OrgName":"Mine"}'; Set-Content (Join-Path $Data 'reports\a.html') 'x'; Set-Content (Join-Path $Dest 'tools\old.ps1') '#'
        (Install-Tk).code | Should -Be 0
        Get-Content (Join-Path $Data 'config.json') -Raw | Should -Match 'Mine'
        Join-Path $Data 'reports\a.html' | Should -Exist
        Join-Path $Dest 'tools\old.ps1' | Should -Not -Exist
        "$Dest.old" | Should -Not -Exist; "$Dest.new" | Should -Not -Exist
    }
    It 'refuses a folder that holds something else' {
        $other = Join-Path $Tmp 'Other'; New-Item -ItemType Directory $other | Out-Null; Set-Content "$other\mine.txt" 'x'
        (Invoke-Script (Join-Path $App 'Install.ps1') @('-Destination', $other, '-DataPath', $Data, '-FilesOnly')).code | Should -Be 1
        "$other\mine.txt" | Should -Exist
    }
    It 'refuses a data folder that is a link' {
        $real = Join-Path $Tmp 'Real'; $link = Join-Path $Tmp 'Link'; New-Item -ItemType Directory $real | Out-Null; New-Item -ItemType Junction -Path $link -Target $real | Out-Null
        (Invoke-Script (Join-Path $App 'Install.ps1') @('-Destination', (Join-Path $Tmp 'P2'), '-DataPath', $link, '-FilesOnly')).code | Should -Be 1
        [IO.Directory]::Delete($link)
    }
    It 'imports settings from an older portable copy' {
        $old = Join-Path $Tmp 'Portable'; New-Item -ItemType Directory "$old\reports" | Out-Null; Set-Content "$old\config.json" '{"OrgName":"Old"}'; Set-Content "$old\reports\r.html" 'x'
        $r = Invoke-Script (Join-Path $App 'Install.ps1') @('-Destination', (Join-Path $Tmp 'P3'), '-DataPath', (Join-Path $Tmp 'D3'), '-ImportFrom', $old, '-FilesOnly')
        $r.code | Should -Be 0 -Because $r.out
        Get-Content (Join-Path $Tmp 'D3\config.json') -Raw | Should -Match 'Old'
        Join-Path $Tmp 'D3\reports\r.html' | Should -Exist
    }
    It 'keeps the data by default when uninstalling' {
        $r = Invoke-Script (Join-Path $Dest 'Uninstall.ps1') @('-Quiet', '-FilesOnly'); $r.code | Should -Be 0 -Because $r.out
        $Dest | Should -Not -Exist
        Join-Path $Data 'config.json' | Should -Exist
    }
    It 'deletes only its own data when asked to' {
        (Install-Tk).code | Should -Be 0
        Set-Content (Join-Path $Data 'someone-elses.txt') 'x'
        (Invoke-Script (Join-Path $Dest 'Uninstall.ps1') @('-RemoveData', '-Quiet', '-FilesOnly')).code | Should -Be 0
        Join-Path $Data 'config.json' | Should -Not -Exist
        Join-Path $Data 'reports' | Should -Not -Exist
        Join-Path $Data 'someone-elses.txt' | Should -Exist
    }
    It 'does not uninstall a portable copy' { (Invoke-Script (Join-Path $App 'Uninstall.ps1') @('-Quiet', '-FilesOnly')).code | Should -Be 1; Join-Path $App 'catalog.json' | Should -Exist }
}
