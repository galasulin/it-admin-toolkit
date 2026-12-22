param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
$wide = 'Everyone|Authenticated Users|Domain Users|כולם|משתמשים מאומתים'
$shares = @(Get-SmbShare -ErrorAction SilentlyContinue | Where-Object { $_.Name -notmatch '\$$' })
if ($shares.Count -eq 0) { [pscustomobject]@{ (T 'שיתוף' 'Share') = (T 'אין שיתופים (חוץ משיתופי מערכת כמו C$)' 'No shares (other than system shares such as C$)'); (T 'נתיב' 'Path') = ''; (T 'חשבון' 'Account') = ''; (T 'הרשאה' 'Permission') = ''; (T 'סוג' 'Type') = ''; Status = 'ok' }; return }
foreach ($s in $shares) {
    foreach ($a in Get-SmbShareAccess -Name $s.Name -ErrorAction SilentlyContinue) {
        $st = 'ok'
        if ($a.AccountName -match $wide -and $a.AccessRight -in 'Full', 'Change' -and $a.AccessControlType -eq 'Allow') { $st = 'check' }
        [pscustomobject]@{ (T 'שיתוף' 'Share') = $s.Name; (T 'נתיב' 'Path') = $s.Path; (T 'חשבון' 'Account') = $a.AccountName; (T 'הרשאה' 'Permission') = "$($a.AccessRight)"; (T 'סוג' 'Type') = "$($a.AccessControlType)"; Status = $st }
    }
}
