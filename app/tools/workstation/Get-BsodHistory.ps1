param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
$since = (Get-Date).AddDays(-90)
$rows = @()
$bug = Get-WinEvent -FilterHashtable @{ LogName = 'System'; Id = 1001; StartTime = $since } -ErrorAction SilentlyContinue |
       Where-Object { $_.ProviderName -match 'WER-SystemErrorReporting|BugCheck' }
foreach ($e in $bug) {
    $m = "$($e.Message)" -replace '\s+', ' '
    $code = ''; if ($m -match '0x[0-9a-fA-F]{8}') { $code = $Matches[0] }
    $rows += [pscustomobject]@{ (T 'תאריך' 'Date') = $e.TimeCreated.ToString('yyyy-MM-dd HH:mm'); (T 'סוג' 'Type') = (T 'מסך כחול (BugCheck)' 'Blue screen (BugCheck)'); (T 'קוד' 'Code') = $code; Status = 'crit'; (T 'פרטים' 'Details') = $m.Substring(0, [math]::Min(200, $m.Length)) }
}
$kp = Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-Kernel-Power'; Id = 41; StartTime = $since } -ErrorAction SilentlyContinue
foreach ($e in $kp) {
    $rows += [pscustomobject]@{ (T 'תאריך' 'Date') = $e.TimeCreated.ToString('yyyy-MM-dd HH:mm'); (T 'סוג' 'Type') = (T 'כיבוי לא תקין (Kernel-Power 41)' 'Unexpected shutdown (Kernel-Power 41)'); (T 'קוד' 'Code') = ''; Status = 'warn'; (T 'פרטים' 'Details') = (T 'נפילת חשמל, תקיעה או כיבוי בכוח' 'Power loss, freeze or forced shutdown') }
}
$dump = Join-Path $env:SystemRoot 'Minidump'
if (Test-Path $dump) {
    foreach ($f in Get-ChildItem $dump -Filter *.dmp -ErrorAction SilentlyContinue) {
        $rows += [pscustomobject]@{ (T 'תאריך' 'Date') = $f.LastWriteTime.ToString('yyyy-MM-dd HH:mm'); (T 'סוג' 'Type') = (T 'קובץ Minidump' 'Minidump file'); (T 'קוד' 'Code') = ''; Status = 'check'; (T 'פרטים' 'Details') = "$($f.FullName) ($([math]::Round($f.Length/1KB)) KB)" }
    }
}
if ($rows.Count -eq 0) { $rows += [pscustomobject]@{ (T 'תאריך' 'Date') = ''; (T 'סוג' 'Type') = (T 'אין קריסות ב-90 יום' 'No crashes in 90 days'); (T 'קוד' 'Code') = ''; Status = 'ok'; (T 'פרטים' 'Details') = '' } }
$rows | Sort-Object (T 'תאריך' 'Date') -Descending
