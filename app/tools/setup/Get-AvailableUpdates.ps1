param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
function Get-WingetPath {
    $c = Get-Command winget.exe -ErrorAction SilentlyContinue; if ($c) { return $c.Source }
    $d = Get-ChildItem "$env:ProgramFiles\WindowsApps" -Filter 'Microsoft.DesktopAppInstaller_*_x64__8wekyb3d8bbwe' -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending | Select-Object -First 1
    if ($d -and (Test-Path (Join-Path $d.FullName 'winget.exe'))) { return (Join-Path $d.FullName 'winget.exe') }
}
$wg = Get-WingetPath
if (-not $wg) { throw (T 'winget לא מותקן במחשב' 'winget is not installed on this computer') }
$lines = @(& $wg upgrade --include-unknown --accept-source-agreements --disable-interactivity 2>&1 | ForEach-Object { "$_" })
$hdr = -1
for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i] -match '^-{10,}') { $hdr = $i; break } }
if ($hdr -lt 1) { [pscustomobject]@{ (T 'תוכנה' 'Application') = (T 'אין עדכונים זמינים (או ש-winget לא החזיר רשימה)' 'No updates available (or winget returned no list)'); (T 'מזהה' 'ID') = ''; (T 'גרסה נוכחית' 'Current version') = ''; (T 'גרסה זמינה' 'Available version') = ''; Status = 'ok' }; return }
$head = $lines[$hdr - 1]
$cols = @([regex]::Matches($head, '\S+(?:\s\S+)*') | ForEach-Object { $_.Index })
foreach ($l in $lines[($hdr + 1)..($lines.Count - 1)]) {
    if ($l -match 'upgrades available|עדכונים זמינים|^\s*$' -or $l.Length -lt $cols[-1]) { continue }
    $f = @(); for ($c = 0; $c -lt $cols.Count; $c++) { $s = $cols[$c]; $e = $(if ($c + 1 -lt $cols.Count) { $cols[$c + 1] } else { $l.Length }); if ($s -lt $l.Length) { $f += $l.Substring($s, [math]::Min($e, $l.Length) - $s).Trim() } else { $f += '' } }
    [pscustomobject]@{ (T 'תוכנה' 'Application') = $f[0]; (T 'מזהה' 'ID') = $f[1]; (T 'גרסה נוכחית' 'Current version') = $f[2]; (T 'גרסה זמינה' 'Available version') = $f[3]; Status = 'warn' }
}
