#Requires -Version 5.1
<#
.SYNOPSIS
Removes IT Toolkit. Settings, logs and reports are kept unless you choose to delete them.
.EXAMPLE
.\Uninstall.ps1
#>
param([switch]$KeepData, [switch]$RemoveData, [switch]$Quiet, [switch]$FilesOnly)
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$marker = Join-Path $Root 'installed.json'
if (-not (Test-Path $marker)) { Write-Host 'This is a portable copy. Delete its folder to remove it. / זה העתק נייד. מוחקים את התיקייה שלו.' -ForegroundColor Yellow; exit 1 }
$info = Get-Content $marker -Raw -Encoding UTF8 | ConvertFrom-Json
if ($info.product -ne 'IT-Toolkit') { Write-Host 'installed.json is not valid.' -ForegroundColor Red; exit 1 }
$data = "$($info.dataRoot)"

if (-not $KeepData -and -not $RemoveData -and -not $Quiet) {
    Write-Host "ההגדרות, הלוגים והדוחות נמצאים ב: $data`nSettings, logs and reports are in: $data`n"
    $a = Read-Host 'למחוק גם אותם? להקליד DELETE למחיקה, או Enter כדי להשאיר / Delete them too? Type DELETE, or press Enter to keep them'
    if ($a -ceq 'DELETE') { $RemoveData = $true }
}
$me = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $FilesOnly -and -not $me.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    $arg = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" -Quiet"; if ($RemoveData) { $arg += ' -RemoveData' } else { $arg += ' -KeepData' }
    $p = Start-Process (Join-Path $PSHOME 'powershell.exe') -Verb RunAs -ArgumentList $arg -Wait -PassThru
    exit $p.ExitCode
}
try {
    Set-Location $env:SystemRoot
    if (-not $FilesOnly) {
        Get-ScheduledTask -TaskName 'IT-Toolkit Daily Report' -ErrorAction SilentlyContinue | Where-Object { "$($_.Actions.Arguments)" -like "*$Root*" } | Unregister-ScheduledTask -Confirm:$false
        Remove-Item (Join-Path ([Environment]::GetFolderPath('CommonPrograms')) 'IT Toolkit.lnk') -ErrorAction SilentlyContinue
        Remove-Item 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\IT-Toolkit' -Recurse -ErrorAction SilentlyContinue
    }
    if ($RemoveData -and $data -and (Test-Path (Join-Path $data '.it-toolkit'))) {
        # רק מה שהכלי יצר. גיבויים של תור ההדפסה או קובץ שהמשתמש שם בתיקייה נשארים.
        foreach ($i in 'config.json', 'config.previous.json', 'config.untrusted.json', 'prefs.json', 'logs', 'reports', '.it-toolkit') { Remove-Item (Join-Path $data $i) -Recurse -Force -ErrorAction SilentlyContinue }
        if (-not @(Get-ChildItem $data -Force).Count) { Remove-Item $data -Force } else { Write-Host "Kept other files in $data" }
    }
    Remove-Item $Root -Recurse -Force
    Write-Host 'IT Toolkit הוסר. / IT Toolkit was removed.' -ForegroundColor Green
    if (-not $RemoveData) { Write-Host "Kept: $data" }
    exit 0
} catch { Write-Host "$($_.Exception.Message)" -ForegroundColor Red; exit 1 }
