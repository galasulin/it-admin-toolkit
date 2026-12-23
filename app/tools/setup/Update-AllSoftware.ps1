param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
function Get-WingetPath {
    $c = Get-Command winget.exe -ErrorAction SilentlyContinue; if ($c) { return $c.Source }
    $d = Get-ChildItem "$env:ProgramFiles\WindowsApps" -Filter 'Microsoft.DesktopAppInstaller_*_x64__8wekyb3d8bbwe' -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending | Select-Object -First 1
    if ($d -and (Test-Path (Join-Path $d.FullName 'winget.exe'))) { return (Join-Path $d.FullName 'winget.exe') }
}
$wg = Get-WingetPath
if (-not $wg) { throw (T 'winget לא מותקן במחשב' 'winget is not installed on this computer') }
$only = @("$($P.Ids)" -split '[,; ]+' | Where-Object { $_ })
$common = '--silent', '--accept-package-agreements', '--accept-source-agreements', '--disable-interactivity'
if ($only.Count -gt 0) {
    foreach ($id in $only) {
        $o = & $wg upgrade --id $id --exact @common 2>&1 | Out-String
        # 0x8A15002B: אין גרסה חדשה יותר. זה מצב תקין, לא כישלון
        $st = switch ($LASTEXITCODE) { 0 { 'done' } -1978335189 { 'ok' } default { 'failed' } }
        [pscustomobject]@{ (T 'תוכנה' 'Application') = $id; Status = $st; (T 'פרטים' 'Details') = (($o -split "`r?`n") | Where-Object { $_.Trim() } | Select-Object -Last 1) }
    }
} else {
    $o = & $wg upgrade --all @common 2>&1 | Out-String
    $ok = ([regex]::Matches($o, 'Successfully installed|הותקן בהצלחה')).Count
    [pscustomobject]@{ (T 'תוכנה' 'Application') = (T 'הכול' 'All'); Status = $(if ($LASTEXITCODE -eq 0) { 'done' } else { 'warn' }); (T 'פרטים' 'Details') = (T "$ok עודכנו בהצלחה · קוד $LASTEXITCODE" "$ok updated successfully · exit code $LASTEXITCODE") }
}
