param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
. (Join-Path $PSScriptRoot '_M365.ps1')
Connect-TkExchange
$list = "$($P.List)".Trim()
if (-not $list) {
    Get-DistributionGroup -ResultSize Unlimited | Sort-Object DisplayName | ForEach-Object {
        [pscustomobject]@{ (T 'רשימה' 'List') = $_.DisplayName; (T 'כתובת' 'Address') = $_.PrimarySmtpAddress; (T 'חבר' 'Member') = ''; (T 'מייל' 'Email') = ''; (T 'סוג' 'Type') = (T 'רשימת תפוצה' 'Distribution list'); (T 'דרך' 'Via') = '' }
    }
    return
}
$seen = @{}
function Expand($id, $via) {
    foreach ($m in Get-DistributionGroupMember -Identity $id -ResultSize Unlimited) {
        if ("$($m.RecipientType)" -match 'Group') {
            if ($seen["g:$($m.PrimarySmtpAddress)"]) { continue }; $seen["g:$($m.PrimarySmtpAddress)"] = 1
            Expand "$($m.PrimarySmtpAddress)" $m.DisplayName
            continue
        }
        $k = "$($m.PrimarySmtpAddress)".ToLower()
        if ($k -and $seen[$k]) { continue }; if ($k) { $seen[$k] = 1 }
        $type = switch -Regex ("$($m.RecipientType)") { 'MailContact' { (T 'איש קשר חיצוני' 'External contact') } 'UserMailbox' { (T 'משתמש' 'User') } 'Shared' { (T 'תיבה משותפת' 'Shared mailbox') } default { "$($m.RecipientType)" } }
        [pscustomobject]@{ (T 'רשימה' 'List') = $list; (T 'כתובת' 'Address') = ''; (T 'חבר' 'Member') = $m.DisplayName; (T 'מייל' 'Email') = "$($m.PrimarySmtpAddress)"; (T 'סוג' 'Type') = $type; (T 'דרך' 'Via') = $via }
    }
}
Expand $list (T 'ישיר' 'Direct')
