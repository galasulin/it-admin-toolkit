param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
# רץ על ה-DC. מחפש לפי שם מחשב, או לפי 8 התווים הראשונים של ה-Key ID שמופיע במסך השחזור
Import-Module ActiveDirectory -ErrorAction Stop
$q = "$($P.Query)".Trim()
if (-not $q) { throw (T 'לא הוזן שם מחשב או Key ID' 'No computer name or Key ID was entered') }
$objs = @()
if ($q -match '^[0-9A-Fa-f]{8}') {
    $objs = @(Get-ADObject -Filter "objectClass -eq 'msFVE-RecoveryInformation' -and Name -like '*{$($q.Substring(0,8))*'" -Properties 'msFVE-RecoveryPassword', whenCreated)
}
if ($objs.Count -eq 0) {
    $c = Get-ADComputer -Filter "Name -eq '$($q -replace "'", "''")'" -ErrorAction SilentlyContinue
    if ($c) { $objs = @(Get-ADObject -SearchBase $c.DistinguishedName -Filter "objectClass -eq 'msFVE-RecoveryInformation'" -Properties 'msFVE-RecoveryPassword', whenCreated) }
}
if ($objs.Count -eq 0) { [pscustomobject]@{ (T 'מחשב' 'Computer') = $q; 'Key ID' = ''; (T '*מפתח שחזור' '*Recovery key') = ''; Status = 'check'; (T 'פרטים' 'Details') = (T 'לא נמצא מפתח ב-AD. ייתכן שהמחשב לא מגבה ל-AD (צריך GPO).' 'No key was found in AD. The computer may not back up to AD (this needs a GPO).'); (T 'נשמר ב' 'Saved at') = '' }; return }
foreach ($o in $objs | Sort-Object whenCreated -Descending) {
    $comp = (($o.DistinguishedName -split ',')[1]) -replace '^CN='
    $kid = ([regex]::Match($o.Name, '\{([0-9A-Fa-f\-]+)\}')).Groups[1].Value
    [pscustomobject]@{ (T 'מחשב' 'Computer') = $comp; 'Key ID' = $kid; (T '*מפתח שחזור' '*Recovery key') = $o.'msFVE-RecoveryPassword'; (T 'נשמר ב' 'Saved at') = $o.whenCreated.ToString('dd/MM/yyyy HH:mm') }
}
