[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '', Justification = 'The one-time password is generated here and shown once; the AD cmdlets take a SecureString')]
param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
Import-Module ActiveDirectory -ErrorAction Stop
$first = "$($P.First)".Trim(); $last = "$($P.Last)".Trim(); $sam = "$($P.Sam)".Trim(); $tpl = "$($P.Template)".Trim()
if (-not ($first -and $sam -and $tpl)) { throw (T 'חסרים פרטים: שם פרטי, שם משתמש ומשתמש תבנית' 'Missing details: first name, user name and template user') }
if (Get-ADUser -Filter "SamAccountName -eq '$($sam -replace "'", "''")'" -ErrorAction SilentlyContinue) { throw (T "כבר קיים משתמש בשם $sam" "A user named $sam already exists") }
$t = Get-ADUser -Identity $tpl -Properties MemberOf, Department, Company, Office, StreetAddress, City, Title -ErrorAction Stop
$ou = ($t.DistinguishedName -split ',', 2)[1]
$upnSuffix = ($t.UserPrincipalName -split '@')[1]
if (-not $upnSuffix) { $upnSuffix = (Get-ADDomain).DNSRoot }
$name = ("$first $last").Trim()
$up = 'ABCDEFGHJKLMNPQRSTUVWXYZ'.ToCharArray(); $lo = 'abcdefghijkmnpqrstuvwxyz'.ToCharArray(); $dg = '23456789'.ToCharArray()
$rng = New-Object System.Security.Cryptography.RNGCryptoServiceProvider
function Pick($set) { $b = New-Object byte[] 4; $rng.GetBytes($b); $set[[BitConverter]::ToUInt32($b, 0) % $set.Length] }
$newPw = -join @((Pick $up), (Pick $up), (Pick $lo), (Pick $lo), (Pick $lo), (Pick $lo), (Pick $dg), (Pick $dg), (Pick $dg), (Pick $dg), '!', (Pick $lo))
$args2 = @{
    Name = $name; GivenName = $first; SamAccountName = $sam; UserPrincipalName = "$sam@$upnSuffix"; DisplayName = $name
    Path = $ou; Enabled = $true; ChangePasswordAtLogon = $true
    AccountPassword = (ConvertTo-SecureString $newPw -AsPlainText -Force)
}
if ($last) { $args2.Surname = $last }
foreach ($f in 'Department', 'Company', 'Office', 'StreetAddress', 'City', 'Title') { if ($t.$f) { $args2[$f] = $t.$f } }
New-ADUser @args2 -ErrorAction Stop
[pscustomobject]@{ (T 'פריט' 'Item') = (T 'משתמש חדש' 'New user'); (T 'ערך' 'Value') = "$sam · $name"; Status = 'done' }
[pscustomobject]@{ (T 'פריט' 'Item') = (T 'מיקום (OU)' 'Location (OU)'); (T 'ערך' 'Value') = $ou; Status = '' }
[pscustomobject]@{ (T 'פריט' 'Item') = (T 'סיסמה זמנית' 'Temporary password'); (T 'ערך' 'Value') = (T 'חובה להחליף בכניסה הראשונה' 'Must be changed at first sign-in'); Status = 'done'; (T '*סיסמה זמנית' '*Temporary password') = $newPw }
foreach ($g in @($t.MemberOf)) {
    try { Add-ADGroupMember -Identity $g -Members $sam -ErrorAction Stop; [pscustomobject]@{ (T 'פריט' 'Item') = (T 'נוסף לקבוצה' 'Added to group'); (T 'ערך' 'Value') = (($g -split ',')[0] -replace '^CN='); Status = 'done' } }
    catch { [pscustomobject]@{ (T 'פריט' 'Item') = (T 'נוסף לקבוצה' 'Added to group'); (T 'ערך' 'Value') = (($g -split ',')[0] -replace '^CN='); Status = 'failed'; (T 'פרטים' 'Details') = $_.Exception.Message } }
}
[pscustomobject]@{ (T 'פריט' 'Item') = (T 'לא לשכוח' 'Do not forget'); (T 'ערך' 'Value') = (T 'רישיון M365 (אחרי סנכרון AD Connect) · משתמש במערכות החיצוניות · שלוחה במרכזייה' 'M365 license (after AD Connect sync) · accounts in external systems · phone extension'); Status = 'check' }
