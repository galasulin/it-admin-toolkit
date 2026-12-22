param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
Import-Module ActiveDirectory -ErrorAction Stop
$sam = "$($P.User)".Trim()
$u = Get-ADUser -Identity $sam -Properties LockedOut, DisplayName -ErrorAction Stop
if (-not $u.LockedOut) { [pscustomobject]@{ (T 'משתמש' 'User') = "$sam ($($u.DisplayName))"; Status = 'ok'; (T 'פרטים' 'Details') = (T 'החשבון לא היה נעול' 'The account was not locked') }; return }
Unlock-ADAccount -Identity $sam -ErrorAction Stop
[pscustomobject]@{ (T 'משתמש' 'User') = "$sam ($($u.DisplayName))"; Status = 'done'; (T 'פרטים' 'Details') = (T 'הנעילה שוחררה. אם החשבון ננעל שוב, כנראה יש מכשיר עם סיסמה ישנה (טלפון, מיפוי כונן או משימה מתוזמנת).' 'The account was unlocked. If it locks again, a device probably still uses the old password (phone, mapped drive or scheduled task).') }
