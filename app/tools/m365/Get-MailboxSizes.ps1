param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
. (Join-Path $PSScriptRoot '_M365.ps1')
Connect-TkExchange
$i = 0
$all = @(Get-EXOMailbox -ResultSize Unlimited -Properties ProhibitSendQuota)
foreach ($m in $all) {
    $i++; Write-Progress -Activity (T 'גודל תיבות' 'Mailbox sizes') -Status $m.PrimarySmtpAddress -PercentComplete ($i / [math]::Max(1, $all.Count) * 100)
    $s = Get-EXOMailboxStatistics -Identity $m.PrimarySmtpAddress -Properties LastLogonTime -ErrorAction SilentlyContinue
    $gb = 0; if ("$($s.TotalItemSize)" -match '\(([\d,]+) bytes\)') { $gb = [math]::Round(([double]($Matches[1] -replace ',', '')) / 1GB, 2) }
    $q = 0; if ("$($m.ProhibitSendQuota)" -match '\(([\d,]+) bytes\)') { $q = [math]::Round(([double]($Matches[1] -replace ',', '')) / 1GB, 1) }
    $pct = 0; if ($q -gt 0) { $pct = [math]::Round($gb / $q * 100) }
    $st = 'ok'; if ($pct -ge 95) { $st = 'crit' } elseif ($pct -ge 85) { $st = 'warn' }
    $last = ''; if ($s.LastLogonTime) { $last = ([datetime]$s.LastLogonTime).ToString('dd/MM/yyyy') }
    if ($s.LastLogonTime -and ((Get-Date) - [datetime]$s.LastLogonTime).TotalDays -gt 90 -and $st -eq 'ok') { $st = 'check' }
    [pscustomobject]@{ (T 'תיבה' 'Mailbox') = $m.PrimarySmtpAddress; (T 'שם' 'Name') = $m.DisplayName; (T 'סוג' 'Type') = "$($m.RecipientTypeDetails)"; (T 'גודל GB' 'Size GB') = $gb; (T 'מכסה GB' 'Quota GB') = $q; (T 'ניצול %' 'Used %') = $pct; (T 'פריטים' 'Items') = $s.ItemCount; (T 'כניסה אחרונה' 'Last sign-in') = $last; Status = $st }
}
