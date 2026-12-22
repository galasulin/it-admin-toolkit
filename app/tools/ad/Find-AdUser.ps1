param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
Import-Module ActiveDirectory -ErrorAction Stop
$q = ("$($P.User)".Trim()) -replace "'", "''"
if (-not $q) { throw (T 'לא הוזן שם משתמש' 'No user name was entered') }
$props = 'DisplayName', 'Enabled', 'LockedOut', 'LastLogonDate', 'PasswordLastSet', 'PasswordExpired', 'PasswordNeverExpires', 'MemberOf', 'Title', 'Department', 'mail', 'Description', 'whenCreated', 'badPwdCount', 'AccountExpirationDate'
$users = @(Get-ADUser -Filter "SamAccountName -like '*$q*' -or Name -like '*$q*' -or DisplayName -like '*$q*' -or mail -like '*$q*'" -Properties $props -ResultSetSize 50)
if ($users.Count -eq 0) { [pscustomobject]@{ (T 'שם משתמש' 'User name') = ''; (T 'שם' 'Name') = (T "לא נמצא משתמש שמתאים ל-$q" "No user matches $q"); Status = '' }; return }
foreach ($u in $users) {
    $st = 'ok'
    if (-not $u.Enabled) { $st = 'disabled' } elseif ($u.LockedOut) { $st = 'warn' } elseif ($u.PasswordExpired) { $st = 'warn' }
    $grp = @($u.MemberOf | ForEach-Object { ($_ -split ',')[0] -replace '^CN=' }) | Sort-Object
    $ou = ($u.DistinguishedName -split ',', 2)[1]
    [pscustomobject]@{
        (T 'שם משתמש' 'User name') = $u.SamAccountName; (T 'שם' 'Name') = $u.DisplayName; Status = $st
        (T 'פעיל' 'Active') = $(if ($u.Enabled) { (T 'כן' 'Yes') } else { (T 'לא' 'No') }); (T 'נעול' 'Locked') = $(if ($u.LockedOut) { (T 'כן' 'Yes') } else { (T 'לא' 'No') })
        (T 'כניסה אחרונה' 'Last sign-in') = $(if ($u.LastLogonDate) { $u.LastLogonDate.ToString('dd/MM/yyyy HH:mm') } else { (T 'אף פעם' 'Never') })
        (T 'סיסמה שונתה' 'Password changed') = $(if ($u.PasswordLastSet) { $u.PasswordLastSet.ToString('dd/MM/yyyy') } else { (T 'חייב להחליף' 'Must change') })
        (T 'סיסמה לא פגה' 'Password never expires') = $(if ($u.PasswordNeverExpires) { (T 'כן' 'Yes') } else { (T 'לא' 'No') })
        (T 'ניסיונות שגויים' 'Bad attempts') = $u.badPwdCount
        (T 'תפקיד / מחלקה' 'Title / department') = ("$($u.Title) / $($u.Department)").Trim(' /')
        (T 'מייל' 'Email') = $u.mail; (T 'תיאור' 'Description') = $u.Description; 'OU' = $ou
        (T 'קבוצות' 'Groups') = ($grp -join ', ')
    }
}
