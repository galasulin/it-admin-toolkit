# תקלות שנמצאו בהפעלה אמיתית של כלי השינוי. כל פקודה שמשנה משהו מוחלפת, והקבצים בתיקייה זמנית.
# רץ רק ב-CI: אלה כלי שינוי, ולא מריצים אותם על מחשב עבודה גם בתוך בדיקה.
BeforeDiscovery { $skip = -not $env:CI }
BeforeAll {
    $Tools = Join-Path (Split-Path -Parent $PSScriptRoot) 'tools'
    # מה שהתחליפים מחזירים: פקודה מוחלפת לא רואה משתנים של הבדיקה כשהיא נקראת מתוך כלי
    if (-not ('TkFake' -as [type])) { Add-Type 'public static class TkFake { public static object Users, Log, Reg; public static bool Answer; public static void Clear() { Users = Log = Reg = null; Answer = false; } }' }
    function Invoke-Change([string]$File, [hashtable]$P) { $P.Lang = 'en'; @(& (Join-Path $Tools $File) $P) }
    function Add-Old([string]$Path, [int]$Days = 30) { New-Item -ItemType Directory -Force (Split-Path $Path) | Out-Null; [IO.File]::WriteAllText($Path, 'x'); [IO.File]::SetLastWriteTime($Path, (Get-Date).AddDays(-$Days)) }
}

Describe 'Clear-TempFiles' -Skip:$skip {
    BeforeEach {
        $box = Join-Path $TestDrive ([guid]::NewGuid().ToString('N')); $users = "$box\Users"; $temp = "$users\dana\AppData\Local\Temp"
        Add-Old "$temp\old.txt"; [TkFake]::Users = $users; $real = $env:SystemRoot; $env:SystemRoot = "$box\Windows"
        Mock Get-ChildItem { Microsoft.PowerShell.Management\Get-ChildItem -LiteralPath ([TkFake]::Users) -Directory } -ParameterFilter { "$Path" -eq 'C:\Users' }
        Mock Get-CimInstance { [pscustomobject]@{ FreeSpace = 1GB } }
    }
    AfterEach { $env:SystemRoot = $real; [TkFake]::Clear() }
    It 'deletes an old file whose name has brackets, and not the newer files the name matches' {
        Add-Old "$temp\[ab].log"; Add-Old "$temp\a.log" 0; Add-Old "$temp\b.log" 0
        [void](Invoke-Change 'fixes\Clear-TempFiles.ps1' @{ Days = '7' })
        Test-Path "$temp\old.txt" | Should -BeFalse; Test-Path -LiteralPath "$temp\[ab].log" | Should -BeFalse
        Test-Path "$temp\a.log" | Should -BeTrue; Test-Path "$temp\b.log" | Should -BeTrue
    }
    It 'does not follow a temporary folder, or a folder above it, that links to another place' {
        Add-Old "$box\far\report.docx"; Add-Old "$box\far2\Temp\report.docx"
        New-Item -ItemType Junction -Path "$users\dana\AppData\Local\CrashDumps" -Target "$box\far" | Out-Null
        New-Item -ItemType Directory "$users\noa\AppData" -Force | Out-Null; New-Item -ItemType Junction -Path "$users\noa\AppData\Local" -Target "$box\far2" | Out-Null
        $r = Invoke-Change 'fixes\Clear-TempFiles.ps1' @{ Days = '7' }
        Test-Path "$box\far\report.docx" | Should -BeTrue; Test-Path "$box\far2\Temp\report.docx" | Should -BeTrue
        @($r | Where-Object Status -eq 'skipped').Count | Should -Be 2; Test-Path "$temp\old.txt" | Should -BeFalse
    }
}

Describe 'Reset-TeamsCache' -Skip:$skip {
    BeforeEach {
        [TkFake]::Users = Join-Path $TestDrive ([guid]::NewGuid().ToString('N')); $teams = "$([TkFake]::Users)\dana\AppData\Roaming\Microsoft\Teams"
        New-Item -ItemType Directory -Force "$([TkFake]::Users)\dana" | Out-Null
        Mock Get-ChildItem { Microsoft.PowerShell.Management\Get-ChildItem -LiteralPath ([TkFake]::Users) -Directory } -ParameterFilter { "$Path" -eq 'C:\Users' }
        Mock Get-CimInstance { }
    }
    AfterEach { [TkFake]::Clear() }
    It 'says so when there is nothing to reset' {
        (Invoke-Change 'fixes\Reset-TeamsCache.ps1' @{ User = 'dana' }).Status | Should -Be 'skipped'
        (Invoke-Change 'fixes\Reset-TeamsCache.ps1' @{ User = 'nobody' }).Status | Should -Be 'skipped'
    }
    It 'works twice in the same minute' {
        foreach ($i in 1, 2) { Add-Old "$teams\a.bin"; (Invoke-Change 'fixes\Reset-TeamsCache.ps1' @{ User = 'dana' }).Status | Should -Be 'done'; Start-Sleep -Milliseconds 1100 }
        @(Microsoft.PowerShell.Management\Get-ChildItem -LiteralPath (Split-Path $teams) -Directory).Count | Should -Be 2
    }
    It 'does not rename a folder behind a link to another place' {
        $far = Join-Path $TestDrive ([guid]::NewGuid().ToString('N')); Add-Old "$far\Teams\keep.bin"
        New-Item -ItemType Directory -Force "$([TkFake]::Users)\noa\AppData\Roaming" | Out-Null; New-Item -ItemType Junction -Path "$([TkFake]::Users)\noa\AppData\Roaming\Microsoft" -Target $far | Out-Null
        (Invoke-Change 'fixes\Reset-TeamsCache.ps1' @{ User = 'noa' }).Status | Should -Be 'skipped'
        Test-Path "$far\Teams\keep.bin" | Should -BeTrue
    }
}

Describe 'Backup names' {
    It 'have seconds, so a second run never collides' {
        $bad = Get-ChildItem $Tools -Recurse -Filter *.ps1 | Where-Object { (Get-Content $_.FullName -Raw -Encoding UTF8) -match "yyyyMMdd-HHmm'" }
        $bad.Name | Should -BeNullOrEmpty
    }
}

Describe 'Register-DailyReport' -Skip:$skip {
    BeforeEach { Mock Register-ScheduledTask { } }
    It 'refuses <_> and creates no task' -ForEach 'abc', '25:99', '24:00', '7:5', '' {
        { Invoke-Change 'reports\Register-DailyReport.ps1' @{ Time = $_; _Root = $TestDrive } } | Should -Throw '*Invalid time*'
        Should -Invoke Register-ScheduledTask -Times 0 -Exactly
    }
    It 'accepts <_>' -ForEach '07:30', '7:30', '23:59' { (Invoke-Change 'reports\Register-DailyReport.ps1' @{ Time = $_; _Root = $TestDrive }).Status | Should -Be 'done'; Should -Invoke Register-ScheduledTask -Times 1 -Exactly }
    It 'does not report done when Windows refuses the task' {
        Mock Register-ScheduledTask { Write-Error 'refused' }
        { Invoke-Change 'reports\Register-DailyReport.ps1' @{ Time = '07:30'; _Root = $TestDrive } } | Should -Throw
    }
}

Describe 'Start-WindowsUpgrade' -Skip:$skip {
    It 'refuses the version "<_>" instead of upgrading to Windows 10' -ForEach '12', 'Windows 11', '1', '' {
        Mock Get-CimInstance { [pscustomobject]@{ FreeSpace = 1GB } }; Mock Register-ScheduledTask { }; Mock Start-ScheduledTask { }
        { Invoke-Change 'setup\Start-WindowsUpgrade.ps1' @{ Target = $_ } } | Should -Throw '*10 or 11*'
    }
}

Describe 'Join-ComputerToDomain' -Skip:$skip {
    BeforeEach { Mock Add-Computer { }; Mock Rename-Computer { }; Mock Get-CimInstance { [pscustomobject]@{ PartOfDomain = $true; Domain = 'lab.test' } }; $cred = New-Object pscredential('lab\x', (New-Object securestring)) }
    It 'does not say "no change" when the computer is in another domain' {
        { Invoke-Change 'setup\Join-ComputerToDomain.ps1' @{ Domain = 'other.test'; NewName = 'PC-1'; DomainCred = $cred } } | Should -Throw '*already in the domain lab.test*'
        Should -Invoke Add-Computer -Times 0 -Exactly; Should -Invoke Rename-Computer -Times 0 -Exactly
    }
    It 'accepts the full and the short name of its own domain' -ForEach 'lab.test', 'LAB' { (Invoke-Change 'setup\Join-ComputerToDomain.ps1' @{ Domain = $_; DomainCred = $cred })[0].Status | Should -Be 'ok' }
}

Describe 'Update-AllSoftware' -Skip:$skip {
    It 'exit code <code> is <status>' -ForEach @{ code = 0; status = 'done' }, @{ code = -1978335189; status = 'ok' }, @{ code = -1978335212; status = 'failed' } {
        Set-Content "$TestDrive\winget.cmd" "@echo message`r`n@exit /b $code" -Encoding Ascii
        Mock Get-Command { [pscustomobject]@{ Source = "$TestDrive\winget.cmd" } } -ParameterFilter { "$Name" -eq 'winget.exe' }
        (Invoke-Change 'setup\Update-AllSoftware.ps1' @{ Ids = 'A.B' }).Status | Should -Be $status
    }
}

Describe 'System file repair' -Skip:$skip {
    BeforeEach {
        Mock Start-Process { [pscustomobject]@{ ExitCode = 0 } }
        Mock Get-Content { [TkFake]::Log }
        function Add-Line([string]$Text, [int]$Hours = 0) { [TkFake]::Log += "$((Get-Date).AddHours(-$Hours).AddSeconds(5).ToString('yyyy-MM-dd HH:mm:ss')), Info                  CSI    0000016c [SR] $Text" }
        function Get-SfcRow { @(Invoke-Change 'fixes\Repair-SystemFiles.ps1' @{}) | Where-Object { $_.Step -like 'SFC*' } }
        [TkFake]::Log = @(); Add-Line 'Verifying 100 components'
    }
    AfterEach { [TkFake]::Clear() }
    It 'says that files were repaired: <_>' -ForEach 'Repairing file \??\C:\Windows\System32\\sort.exe from store', 'Repairing corrupted file \??\C:\Windows\System32\\sort.exe from store', 'Repaired file \SystemRoot\x by copying from backup' {
        Add-Line $_; (Get-SfcRow).Details | Should -BeLike '*found and repaired*'
    }
    It 'does not report a repair from an earlier run' { Add-Line 'Repairing file x from store' 3; Add-Line 'Repaired file x' 3; (Get-SfcRow).Details | Should -BeLike '*No problems found*' }
    It 'fails when one file was repaired and another was not' {
        Add-Line 'Repairing corrupted file x from store'; Add-Line 'Cannot repair member file y'
        (Get-SfcRow).Status | Should -Be 'failed'
    }
}

Describe 'Add-NetworkPrinter' -Skip:$skip {
    BeforeAll { if (-not ('TkSpool' -as [type])) { Add-Type 'public static class TkSpool { public static int Code; public static bool Broken; public static int Open(string name) { if (Broken) throw new System.Exception(); return Code; } }' } }
    BeforeEach {
        [TkFake]::Answer = $true; [TkFake]::Reg = @('\\SRV\Desk'); [TkSpool]::Code = 0; [TkSpool]::Broken = $false
        Mock Start-Process { $o = [pscustomobject]@{ ExitCode = 0; Id = 0 }; $o | Add-Member ScriptMethod WaitForExit { param($ms) [TkFake]::Answer }; $o }
        Mock Restart-Service { }; Mock Stop-Process { }
        Mock Get-ChildItem { [TkFake]::Reg | ForEach-Object { $k = [pscustomobject]@{ P = $_ }; $k | Add-Member ScriptMethod GetValue { param($n) $this.P }; $k } }
    }
    AfterEach { [TkFake]::Clear() }
    It 'reports a printer Windows registered' { (Invoke-Change 'printers\Add-NetworkPrinter.ps1' @{ PrinterPath = '\\SRV\Desk' }).Status | Should -Be 'done' }
    It 'does not report done when nothing was registered' { [TkFake]::Reg = @(); (Invoke-Change 'printers\Add-NetworkPrinter.ps1' @{ PrinterPath = '\\SRV\Desk' }).Status | Should -Be 'failed' }
    It 'does not report done when Windows cannot connect to the printer' {
        [TkSpool]::Code = 1801
        (Invoke-Change 'printers\Add-NetworkPrinter.ps1' @{ PrinterPath = '\\SRV\Desk' }).Status | Should -Be 'warn'
    }
    It 'does not report done when the connection could not be checked' {
        [TkSpool]::Broken = $true
        $r = Invoke-Change 'printers\Add-NetworkPrinter.ps1' @{ PrinterPath = '\\SRV\Desk' }
        $r.Status | Should -Be 'warn'; $r.Details | Should -Match 'could not be checked'
    }
    It 'stops waiting when Windows does not answer' { [TkFake]::Answer = $false; { Invoke-Change 'printers\Add-NetworkPrinter.ps1' @{ PrinterPath = '\\SRV\Desk' } } | Should -Throw '*did not answer*' }
}
