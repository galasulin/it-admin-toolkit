#Requires -Version 5.1
<#
.SYNOPSIS
Installs IT Toolkit to Program Files, with settings, logs and reports in ProgramData.
.DESCRIPTION
The program files can be changed only by administrators, so code that runs elevated cannot be replaced by a standard user.
Running it again upgrades the program and keeps the settings, logs and reports.
.PARAMETER ImportFrom
A folder of an older portable copy. Its settings, logs and reports are copied when the installed copy has none.
.EXAMPLE
.\Install.ps1
#>
param(
    [string]$Destination = (Join-Path $env:ProgramFiles 'IT-Toolkit'),
    [string]$DataPath = (Join-Path ([Environment]::GetFolderPath('CommonApplicationData')) 'IT-Toolkit'),
    [string]$ImportFrom = '',
    [string]$ForUserSid = '',
    [switch]$NoShortcut,
    [switch]$FilesOnly       # העתקת קבצים בלבד, בלי הרשאות, קיצור דרך או רישום (לבדיקות)
)
$ErrorActionPreference = 'Stop'
$Src = Split-Path -Parent $MyInvocation.MyCommand.Path
$me = [Security.Principal.WindowsIdentity]::GetCurrent()
if (-not $ForUserSid) { $ForUserSid = $me.User.Value }
if ($ForUserSid -notmatch '\AS-1-[\d\-]+\z') { throw 'ForUserSid is not a valid SID.' }

if (-not $FilesOnly -and -not (New-Object Security.Principal.WindowsPrincipal($me)).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    # המשתמש שפתח את ההתקנה (ולא חשבון המנהל שאישר) הוא זה שיקבל הרשאת קריאה לדוחות
    $a = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" -Destination `"$Destination`" -DataPath `"$DataPath`" -ForUserSid $ForUserSid"
    if ($ImportFrom) { $a += " -ImportFrom `"$ImportFrom`"" }; if ($NoShortcut) { $a += ' -NoShortcut' }
    $p = Start-Process (Join-Path $PSHOME 'powershell.exe') -Verb RunAs -ArgumentList $a -Wait -PassThru
    if ($p.ExitCode -eq 0) { Write-Host "ההתקנה הסתיימה. הכלי נמצא בתפריט התחל בשם IT Toolkit.`nInstalled. Open IT Toolkit from the Start menu." -ForegroundColor Green } else { Write-Host 'ההתקנה לא הושלמה. / The installation did not finish.' -ForegroundColor Red }
    exit $p.ExitCode
}

function Test-Link([string]$p) { (Test-Path -LiteralPath $p) -and ((Get-Item -LiteralPath $p -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) }

try {
    $Destination = [IO.Path]::GetFullPath($Destination).TrimEnd('\'); $DataPath = [IO.Path]::GetFullPath($DataPath).TrimEnd('\')
    if ($Destination.Length -lt 6 -or $DataPath.Length -lt 6) { throw 'Choose a folder, not a drive.' }
    if ($Src -eq $Destination) { throw 'Run Install.cmd from the extracted ZIP, not from the installed copy.' }
    $marker = Join-Path $Destination 'installed.json'
    if ((Test-Path $Destination) -and -not (Test-Path $marker) -and @(Get-ChildItem $Destination -Force).Count) { throw "The folder $Destination is not empty and is not an IT Toolkit installation." }
    if (Test-Path $marker) { $old = Get-Content $marker -Raw -Encoding UTF8 | ConvertFrom-Json; if (-not $PSBoundParameters.ContainsKey('DataPath') -and $old.dataRoot) { $DataPath = "$($old.dataRoot)" } }
    $version = (Get-Content (Join-Path $Src 'VERSION') -Raw).Trim()

    # ---------- קבצי התוכנה: מעתיקים לתיקייה חדשה ומחליפים בבת אחת ----------
    $new = "$Destination.new"; $prev = "$Destination.old"
    foreach ($d in $new, $prev) { if (Test-Path $d) { Remove-Item $d -Recurse -Force } }
    New-Item -ItemType Directory -Path $new -Force | Out-Null
    foreach ($i in 'modules', 'tools', 'ui', 'web', 'catalog.json', 'config.example.json', 'VERSION', 'README.md', 'README.en.md', 'Run.cmd', 'Run-Classic.cmd', 'Run-DailyReport.ps1', 'Start-Toolkit.ps1', 'Start-Classic.ps1', 'Uninstall.ps1', 'Uninstall.cmd') {
        Copy-Item (Join-Path $Src $i) $new -Recurse -Force
    }
    # ב-ZIP הרישיונות ליד המתקין; בריפו הם תיקייה אחת למעלה
    foreach ($i in 'LICENSE', 'THIRD-PARTY-NOTICES.txt') {
        $from = @((Join-Path $Src $i), (Join-Path (Split-Path $Src) $i)) | Where-Object { Test-Path $_ } | Select-Object -First 1
        if (-not $from) { throw "Missing file: $i" }
        Copy-Item $from $new
    }
    Get-ChildItem $new -Recurse -File | Unblock-File
    [IO.File]::WriteAllText((Join-Path $new 'installed.json'), (ConvertTo-Json @{ product = 'IT-Toolkit'; version = $version; installedAt = (Get-Date).ToString('s'); dataRoot = $DataPath; userSid = $ForUserSid }), (New-Object Text.UTF8Encoding $false))

    # ---------- תיקיית הנתונים ----------
    if (Test-Link $DataPath) { throw "$DataPath is a link. Remove it and run the installation again." }
    $fresh = -not (Test-Path $DataPath)
    New-Item -ItemType Directory -Path $DataPath -Force | Out-Null
    if (-not $FilesOnly) {
        # כל משתמש יכול ליצור תיקיות ב-ProgramData. לוקחים בעלות ומאפסים הרשאות לפני שכותבים או סומכים על משהו שם.
        $trusted = $fresh -or (Test-Path $marker)
        $links = @(Get-ChildItem $DataPath -Recurse -Force -ErrorAction SilentlyContinue | Where-Object { $_.Attributes -band [IO.FileAttributes]::ReparsePoint })
        if ($links.Count) { throw "$DataPath contains links ($($links[0].FullName)). Remove them and run the installation again." }
        $sys = Join-Path $env:SystemRoot 'System32\icacls.exe'
        & $sys $DataPath /setowner '*S-1-5-32-544' /T /C /Q | Out-Null
        & $sys $DataPath /inheritance:r /grant:r '*S-1-5-18:(OI)(CI)F' '*S-1-5-32-544:(OI)(CI)F' "*${ForUserSid}:(OI)(CI)RX" | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "The permissions of $DataPath could not be set." }
        if (@(Get-ChildItem $DataPath -Force).Count) { & $sys "$DataPath\*" /reset /T /C /Q | Out-Null }
        if (-not $trusted -and (Test-Path "$DataPath\config.json")) { Move-Item "$DataPath\config.json" "$DataPath\config.untrusted.json" -Force; Write-Warning "A settings file from an unknown source was renamed to config.untrusted.json." }
    }
    foreach ($d in 'logs', 'reports') { New-Item -ItemType Directory -Path (Join-Path $DataPath $d) -Force | Out-Null }
    [IO.File]::WriteAllText((Join-Path $DataPath '.it-toolkit'), 'IT-Toolkit data folder')

    # ---------- ייבוא מהעתק נייד ----------
    foreach ($from in @($ImportFrom, $Src | Where-Object { $_ })) {
        foreach ($f in 'config.json', 'prefs.json') { if ((Test-Path (Join-Path $from $f)) -and -not (Test-Path (Join-Path $DataPath $f))) { Copy-Item (Join-Path $from $f) $DataPath; Write-Host "  + $f" } }
        foreach ($d in 'logs', 'reports') { if (Test-Path (Join-Path $from $d)) { Get-ChildItem (Join-Path $from $d) -File | Where-Object { -not (Test-Path (Join-Path "$DataPath\$d" $_.Name)) } | Copy-Item -Destination (Join-Path $DataPath $d) } }
    }

    if (Test-Path $Destination) { Rename-Item $Destination (Split-Path $prev -Leaf) }
    try { Rename-Item $new (Split-Path $Destination -Leaf) } catch { if (Test-Path $prev) { Rename-Item $prev (Split-Path $Destination -Leaf) }; throw }
    if (Test-Path $prev) { Remove-Item $prev -Recurse -Force -ErrorAction SilentlyContinue }

    if (-not $FilesOnly) {
        if (-not $NoShortcut) {
            $lnk = Join-Path ([Environment]::GetFolderPath('CommonPrograms')) 'IT Toolkit.lnk'
            $s = (New-Object -ComObject WScript.Shell).CreateShortcut($lnk)
            $s.TargetPath = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
            $s.Arguments = "-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File `"$Destination\Start-Toolkit.ps1`""
            $s.WorkingDirectory = $Destination; $s.WindowStyle = 7; $s.IconLocation = (Join-Path $env:SystemRoot 'System32\imageres.dll') + ',109'; $s.Save()
        }
        $k = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\IT-Toolkit'
        New-Item $k -Force | Out-Null
        $u = "`"$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe`" -NoProfile -ExecutionPolicy Bypass -File `"$Destination\Uninstall.ps1`""
        foreach ($v in @{ DisplayName = 'IT Toolkit'; DisplayVersion = $version; Publisher = 'Gal Asulin'; InstallLocation = $Destination; UninstallString = $u; QuietUninstallString = "$u -KeepData -Quiet" }.GetEnumerator()) { Set-ItemProperty $k $v.Key $v.Value }
        foreach ($n in 'NoModify', 'NoRepair') { Set-ItemProperty $k $n 1 -Type DWord }
        $task = Get-ScheduledTask -TaskName 'IT-Toolkit Daily Report' -ErrorAction SilentlyContinue
        if ($task -and "$($task.Actions.Arguments)" -notlike "*$Destination*") { Write-Host "הדוח היומי עדיין מצביע על ההעתק הישן. מריצים שוב את `"הפעלת דוח בוקר אוטומטי`".`nThe daily report still points to the old copy. Run `"Turn on the automatic morning report`" again." -ForegroundColor Yellow }
    }
    Write-Host "IT Toolkit $version`n  $Destination`n  $DataPath" -ForegroundColor Green
    exit 0
} catch {
    Write-Host "$($_.Exception.Message)" -ForegroundColor Red
    if (-not $FilesOnly) { Start-Sleep -Seconds 6 }
    exit 1
}
