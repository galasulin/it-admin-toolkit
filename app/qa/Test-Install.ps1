#Requires -Version 5.1
# התקנה אמיתית כמנהל, הרצה מהעותק המותקן והסרה. מיועד ל-GitHub Actions או למכונה וירטואלית, ולכן דורש CI=true או -Force.
param([Parameter(Mandatory = $true)][string]$Zip, [switch]$Force)
$ErrorActionPreference = 'Stop'
if (-not $env:CI -and -not $Force) { throw 'This installs to Program Files. Run it on a test machine, with -Force.' }
$ps = Join-Path $PSHOME 'powershell.exe'
$dir = Join-Path $env:TEMP 'tk-zip'; Expand-Archive $Zip $dir -Force
$src = (Get-ChildItem $dir -Directory | Select-Object -First 1).FullName
$dest = Join-Path $env:ProgramFiles 'IT-Toolkit'; $data = Join-Path $env:ProgramData 'IT-Toolkit'
function Assert($what, $ok) { if (-not $ok) { throw "FAILED: $what" }; "ok  $what" }

# מישהו יצר מראש את תיקיית הנתונים עם הגדרות משלו: ההתקנה לא סומכת עליהן
New-Item -ItemType Directory $data | Out-Null; Set-Content "$data\config.json" '{"OrgName":"planted"}'
& $ps -NoProfile -ExecutionPolicy Bypass -File "$src\Install.ps1"
Assert 'install exits with 0' ($LASTEXITCODE -eq 0)
Assert 'planted settings are not used' (-not (Test-Path "$data\config.json") -and (Test-Path "$data\config.untrusted.json"))
$write = [Security.AccessControl.FileSystemRights]'WriteData, AppendData, Delete, ChangePermissions, TakeOwnership'
$ok = 'S-1-5-18', 'S-1-5-32-544', 'S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464', 'S-1-3-0'
foreach ($p in $dest, "$dest\Start-Toolkit.ps1", "$dest\tools", $data, "$data\reports", "$data\config.untrusted.json") {
    $r = @((Get-Acl $p).GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier]) | Where-Object { $_.AccessControlType -eq 'Allow' -and ($_.FileSystemRights -band $write) -and $_.IdentityReference.Value -notin $ok })
    Assert "only administrators can change $p" ($r.Count -eq 0)
}
Assert 'Start menu shortcut' (Test-Path (Join-Path ([Environment]::GetFolderPath('CommonPrograms')) 'IT Toolkit.lnk'))
$reg = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\IT-Toolkit'
Assert 'listed in installed apps with the version' ($reg.DisplayVersion -eq (Get-Content "$dest\VERSION" -Raw).Trim())

# הרצה מהעותק המותקן
$out = Join-Path $env:TEMP 'tk-url.txt'
$proc = Start-Process $ps -PassThru -WindowStyle Hidden -RedirectStandardOutput $out -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$dest\Start-Toolkit.ps1`" -NoBrowser"
$url = ''; $end = (Get-Date).AddSeconds(60)
while (-not $url -and (Get-Date) -lt $end) { Start-Sleep -Milliseconds 300; if ((Get-Content $out -Raw -ErrorAction SilentlyContinue) -match 'http://\S+') { $url = $Matches[0] } }
Assert 'the server starts' ($url)
$base, $code = $url -split '/#c='
$t = (Invoke-RestMethod "$base/api/session" -Method Post -ContentType 'application/json' -Body (@{ code = $code } | ConvertTo-Json)).token
$b = Invoke-RestMethod "$base/api/bootstrap" -Headers @{ 'X-Tk-Token' = $t }
Assert 'it knows it is installed, elevated, and has 67 tools' ($b.installed -and $b.admin -and $b.tools.Count -eq 67)
Invoke-RestMethod "$base/api/quit" -Method Post -ContentType 'application/json' -Headers @{ 'X-Tk-Token' = $t } -Body '{}' | Out-Null
[void]$proc.WaitForExit(20000); Assert 'the server stops' $proc.HasExited

Set-Content "$data\config.json" '{"OrgName":"Mine"}'
& $ps -NoProfile -ExecutionPolicy Bypass -File "$src\Install.ps1"; Assert 'upgrade exits with 0' ($LASTEXITCODE -eq 0)
Assert 'upgrade keeps the settings' ((Get-Content "$data\config.json" -Raw) -match 'Mine')
& $ps -NoProfile -ExecutionPolicy Bypass -File "$dest\Uninstall.ps1" -Quiet; Assert 'uninstall exits with 0' ($LASTEXITCODE -eq 0)
Assert 'the program is gone and the data stays' (-not (Test-Path $dest) -and (Test-Path "$data\config.json") -and -not (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\IT-Toolkit'))
