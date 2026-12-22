param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
Import-Module ActiveDirectory -ErrorAction Stop
$l = @(Search-ADAccount -LockedOut -UsersOnly)
if ($l.Count -eq 0) { [pscustomobject]@{ (T 'שם משתמש' 'User name') = ''; (T 'שם' 'Name') = (T 'אין משתמשים נעולים' 'No locked users'); Status = 'ok'; (T 'נעל ב' 'Locked at') = ''; (T 'ניסיונות שגויים' 'Bad attempts') = '' }; return }
foreach ($a in $l) {
    $u = Get-ADUser $a.SamAccountName -Properties DisplayName, AccountLockoutTime, badPwdCount, LastBadPasswordAttempt
    [pscustomobject]@{
        (T 'שם משתמש' 'User name') = $u.SamAccountName; (T 'שם' 'Name') = $u.DisplayName; Status = 'warn'
        (T 'נעל ב' 'Locked at') = $(if ($u.AccountLockoutTime) { $u.AccountLockoutTime.ToString('dd/MM HH:mm') } else { '' })
        (T 'ניסיונות שגויים' 'Bad attempts') = $u.badPwdCount
    }
}
