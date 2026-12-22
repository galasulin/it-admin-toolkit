param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
Import-Module ActiveDirectory -ErrorAction Stop
$sam = "$($P.User)".Trim()
$u = Get-ADUser -Identity $sam -Properties DisplayName, Description, MemberOf, Enabled -ErrorAction Stop
$by = "$env:USERDOMAIN\$env:USERNAME"
$desc = (T "הושבת $(Get-Date -Format 'dd/MM/yyyy') ע""י $by (IT-Toolkit)" "Disabled $(Get-Date -Format 'dd/MM/yyyy') by $by (IT-Toolkit)")
if ($u.Description) { $desc = (T "$desc · היה: $($u.Description)" "$desc · was: $($u.Description)") }
if ($desc.Length -gt 1000) { $desc = $desc.Substring(0, 1000) }
if ($u.Enabled) { Disable-ADAccount -Identity $sam -ErrorAction Stop; $r1 = 'done' } else { $r1 = 'ok'; $n1 = (T 'כבר היה מושבת' 'Was already disabled') }
Set-ADUser -Identity $sam -Description $desc -ErrorAction Stop
[pscustomobject]@{ (T 'פריט' 'Item') = (T 'השבתת חשבון' 'Account disabled'); (T 'ערך' 'Value') = "$sam ($($u.DisplayName))"; Status = $r1; (T 'פרטים' 'Details') = "$n1" }
[pscustomobject]@{ (T 'פריט' 'Item') = (T 'תיאור' 'Description'); (T 'ערך' 'Value') = $desc; Status = 'done' }
foreach ($g in @($u.MemberOf | ForEach-Object { ($_ -split ',')[0] -replace '^CN=' }) | Sort-Object) {
    [pscustomobject]@{ (T 'פריט' 'Item') = (T 'חבר בקבוצה (לא הוסר)' 'Group member (not removed)'); (T 'ערך' 'Value') = $g; Status = '' }
}
[pscustomobject]@{ (T 'פריט' 'Item') = (T 'לא לשכוח' 'Do not forget'); (T 'ערך' 'Value') = (T 'רישיון M365 · העברת מייל או Shared Mailbox · ציוד ומחשב · VPN · מערכות חיצוניות (CRM, מרכזייה)' 'M365 license · mail forwarding or Shared Mailbox · equipment and PC · VPN · external systems (CRM, phone system)'); Status = 'check' }
