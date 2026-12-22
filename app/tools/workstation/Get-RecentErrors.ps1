param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
$days = 1; if ($P.Days) { $days = [double]$P.Days }
$since = (Get-Date).AddDays(-$days)
$ev = @(Get-WinEvent -FilterHashtable @{ LogName = 'System', 'Application'; Level = 1, 2; StartTime = $since } -MaxEvents 3000 -ErrorAction SilentlyContinue)
if ($ev.Count -eq 0) {
    [pscustomobject]@{ (T 'יומן' 'Log') = ''; (T 'מקור' 'Source') = ''; (T 'מזהה' 'ID') = ''; (T 'כמות' 'Count') = 0; (T 'אחרון' 'Latest') = ''; Status = 'ok'; (T 'הודעה' 'Message') = (T "אין שגיאות מאז $($since.ToString('dd/MM HH:mm'))" "No errors since $($since.ToString('dd/MM HH:mm'))") }
    return
}
$ev | Group-Object LogName, ProviderName, Id | Sort-Object Count -Descending | Select-Object -First 50 | ForEach-Object {
    $last = $_.Group | Sort-Object TimeCreated -Descending | Select-Object -First 1
    $lvl = 'warn'; if ($last.Level -eq 1) { $lvl = 'crit' }
    $msg = "$($last.Message)" -replace '\s+', ' '
    if ($msg.Length -gt 220) { $msg = $msg.Substring(0, 220) + '…' }
    [pscustomobject]@{
        (T 'יומן' 'Log') = $last.LogName; (T 'מקור' 'Source') = $last.ProviderName; (T 'מזהה' 'ID') = $last.Id; (T 'כמות' 'Count') = $_.Count
        (T 'אחרון' 'Latest') = $last.TimeCreated.ToString('dd/MM HH:mm'); Status = $lvl; (T 'הודעה' 'Message') = $msg
    }
}
