param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
Import-Module ActiveDirectory -ErrorAction Stop
$g = "$($P.Group)".Trim()
$grp = Get-ADGroup -Identity $g -ErrorAction Stop
foreach ($m in Get-ADGroupMember -Identity $grp -Recursive -ErrorAction Stop | Sort-Object Name) {
    $en = ''; $last = ''
    if ($m.objectClass -eq 'user') {
        $u = Get-ADUser $m -Properties Enabled, LastLogonDate
        $en = $(if ($u.Enabled) { (T 'כן' 'Yes') } else { (T 'לא' 'No') })
        if ($u.LastLogonDate) { $last = $u.LastLogonDate.ToString('dd/MM/yyyy') }
    }
    [pscustomobject]@{ (T 'קבוצה' 'Group') = $grp.Name; (T 'חבר' 'Member') = $m.Name; (T 'שם משתמש' 'User name') = $m.SamAccountName; (T 'סוג' 'Type') = $m.objectClass; (T 'פעיל' 'Active') = $en; (T 'כניסה אחרונה' 'Last sign-in') = $last }
}
