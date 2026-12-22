param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
. (Join-Path $PSScriptRoot '_M365.ps1')
Connect-TkExchange
$mb = "$($P.Mailbox)".Trim()
$targets = if ($mb) { @(Get-EXOMailbox -Identity $mb) } else { @(Get-EXOMailbox -ResultSize Unlimited -RecipientTypeDetails SharedMailbox) }
foreach ($t in $targets) {
    foreach ($item in Get-EXOMailboxPermission -Identity $t.PrimarySmtpAddress | Where-Object { $_.User -notmatch '^NT AUTHORITY|^S-1-5' -and -not $_.IsInherited }) {
        [pscustomobject]@{ (T 'תיבה' 'Mailbox') = $t.PrimarySmtpAddress; (T 'סוג תיבה' 'Mailbox type') = "$($t.RecipientTypeDetails)"; (T 'מי' 'Who') = $item.User; (T 'הרשאה' 'Permission') = ($item.AccessRights -join ', ') }
    }
    foreach ($item in Get-EXORecipientPermission -Identity $t.PrimarySmtpAddress | Where-Object { $_.Trustee -notmatch '^NT AUTHORITY' }) {
        [pscustomobject]@{ (T 'תיבה' 'Mailbox') = $t.PrimarySmtpAddress; (T 'סוג תיבה' 'Mailbox type') = "$($t.RecipientTypeDetails)"; (T 'מי' 'Who') = $item.Trustee; (T 'הרשאה' 'Permission') = 'SendAs' }
    }
    foreach ($s in @($t.GrantSendOnBehalfTo)) { if ($s) { [pscustomobject]@{ (T 'תיבה' 'Mailbox') = $t.PrimarySmtpAddress; (T 'סוג תיבה' 'Mailbox type') = "$($t.RecipientTypeDetails)"; (T 'מי' 'Who') = $s; (T 'הרשאה' 'Permission') = 'SendOnBehalf' } } }
}
