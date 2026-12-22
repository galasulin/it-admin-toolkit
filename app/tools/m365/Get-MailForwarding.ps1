param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
# העברת מייל לכתובת חיצונית היא סימן קלאסי לתיבה שנפרצה
. (Join-Path $PSScriptRoot '_M365.ps1')
Connect-TkExchange
$domains = @(Get-AcceptedDomain | ForEach-Object { "$($_.DomainName)".ToLower() })
$found = 0
foreach ($m in Get-EXOMailbox -ResultSize Unlimited -Properties ForwardingSmtpAddress, ForwardingAddress, DeliverToMailboxAndForward) {
    $fw = "$($m.ForwardingSmtpAddress)" -replace '^smtp:', ''
    if (-not $fw -and $m.ForwardingAddress) { $fw = "$($m.ForwardingAddress)" }
    if (-not $fw) { continue }
    $found++
    $ext = ($fw -match '@') -and ($domains -notcontains ($fw.Split('@')[-1].ToLower()))
    [pscustomobject]@{ (T 'תיבה' 'Mailbox') = $m.PrimarySmtpAddress; (T 'מועבר אל' 'Forwards to') = $fw; (T 'סוג' 'Type') = (T 'העברה ברמת התיבה' 'Mailbox-level forwarding'); (T 'שומר עותק' 'Keeps a copy') = $(if ($m.DeliverToMailboxAndForward) { (T 'כן' 'Yes') } else { (T 'לא' 'No') }); Status = $(if ($ext) { 'crit' } else { 'check' }) }
}
if ("$($P.Rules)" -in 'yes', 'כן') {
    Write-Host (T 'סורק כללי Inbox בכל התיבות. זה עשוי לקחת כמה דקות...' 'Scanning Inbox rules in every mailbox. This can take a few minutes...') -ForegroundColor Cyan
    foreach ($m in Get-EXOMailbox -ResultSize Unlimited) {
        foreach ($r in Get-InboxRule -Mailbox $m.PrimarySmtpAddress -ErrorAction SilentlyContinue | Where-Object { $_.Enabled -and ($_.ForwardTo -or $_.ForwardAsAttachmentTo -or $_.RedirectTo) }) {
            $found++
            $to = (@($r.ForwardTo) + @($r.ForwardAsAttachmentTo) + @($r.RedirectTo) | Where-Object { $_ }) -join ', '
            [pscustomobject]@{ (T 'תיבה' 'Mailbox') = $m.PrimarySmtpAddress; (T 'מועבר אל' 'Forwards to') = $to; (T 'סוג' 'Type') = (T "כלל Inbox: $($r.Name)" "Inbox rule: $($r.Name)"); (T 'שומר עותק' 'Keeps a copy') = ''; Status = 'check' }
        }
    }
}
if ($found -eq 0) { [pscustomobject]@{ (T 'תיבה' 'Mailbox') = (T 'אין העברות מייל' 'No mail forwarding'); (T 'מועבר אל' 'Forwards to') = ''; (T 'סוג' 'Type') = ''; (T 'שומר עותק' 'Keeps a copy') = ''; Status = 'ok' } }
