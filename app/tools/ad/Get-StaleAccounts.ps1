param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
Import-Module ActiveDirectory -ErrorAction Stop
$days = 90; if ($P.Days) { $days = [int]$P.Days }
$ts = New-TimeSpan -Days $days
foreach ($a in Search-ADAccount -AccountInactive -TimeSpan $ts -UsersOnly | Where-Object { $_.Enabled }) {
    [pscustomobject]@{ (T 'סוג' 'Type') = (T 'משתמש' 'User'); (T 'שם' 'Name') = $a.SamAccountName; (T 'כניסה אחרונה' 'Last sign-in') = $(if ($a.LastLogonDate) { $a.LastLogonDate.ToString('dd/MM/yyyy') } else { (T 'אף פעם' 'Never') }); Status = 'check'; 'OU' = ($a.DistinguishedName -split ',', 2)[1] }
}
foreach ($a in Search-ADAccount -AccountInactive -TimeSpan $ts -ComputersOnly | Where-Object { $_.Enabled }) {
    [pscustomobject]@{ (T 'סוג' 'Type') = (T 'מחשב' 'Computer'); (T 'שם' 'Name') = $a.Name; (T 'כניסה אחרונה' 'Last sign-in') = $(if ($a.LastLogonDate) { $a.LastLogonDate.ToString('dd/MM/yyyy') } else { (T 'אף פעם' 'Never') }); Status = 'check'; 'OU' = ($a.DistinguishedName -split ',', 2)[1] }
}
