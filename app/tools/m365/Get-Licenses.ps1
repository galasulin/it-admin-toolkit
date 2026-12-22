param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
. (Join-Path $PSScriptRoot '_M365.ps1')
Connect-TkGraph @('Organization.Read.All', 'User.Read.All', 'AuditLog.Read.All')
$names = @{ 'O365_BUSINESS_PREMIUM' = 'Microsoft 365 Business Standard'; 'SPB' = 'Microsoft 365 Business Premium'; 'O365_BUSINESS_ESSENTIALS' = 'Microsoft 365 Business Basic'; 'EXCHANGESTANDARD' = 'Exchange Online (Plan 1)'; 'EXCHANGEENTERPRISE' = 'Exchange Online (Plan 2)'; 'ENTERPRISEPACK' = 'Office 365 E3'; 'SPE_E3' = 'Microsoft 365 E3'; 'FLOW_FREE' = 'Power Automate Free'; 'POWER_BI_STANDARD' = 'Power BI Free'; 'TEAMS_EXPLORATORY' = 'Teams Exploratory'; 'O365_BUSINESS' = 'Microsoft 365 Apps for Business' }
$skus = Invoke-TkGraphAll 'https://graph.microsoft.com/v1.0/subscribedSkus'
$skuName = @{}
foreach ($s in $skus) {
    $n = $names["$($s.skuPartNumber)"]; if (-not $n) { $n = $s.skuPartNumber }
    $skuName["$($s.skuId)"] = $n
    $tot = [int]$s.prepaidUnits.enabled; $used = [int]$s.consumedUnits
    $st = 'ok'; if ($tot -gt 0 -and $used -ge $tot) { $st = 'warn' }
    if ($tot -gt 0 -and $tot -lt 1000 -and ($tot - $used) -ge 3) { $st = 'check' }   # מוצרים חינמיים מגיעים עם אלפי יחידות, לא בזבוז
    [pscustomobject]@{ (T 'סוג' 'Type') = (T 'רישיון' 'License'); (T 'שם' 'Name') = $n; (T 'פרט' 'Detail') = (T "בשימוש $used מתוך $tot · פנויים $($tot - $used)" "$used of $tot in use · $($tot - $used) free"); (T 'כניסה אחרונה' 'Last sign-in') = ''; Status = $st }
}
$sel = 'displayName,userPrincipalName,accountEnabled,assignedLicenses'
$users = @()
try { $users = Invoke-TkGraphAll "https://graph.microsoft.com/v1.0/users?`$select=$sel,signInActivity&`$top=999" } catch { $users = Invoke-TkGraphAll "https://graph.microsoft.com/v1.0/users?`$select=$sel&`$top=999" }
foreach ($u in $users | Where-Object { @($_.assignedLicenses).Count -gt 0 } | Sort-Object displayName) {
    $lic = (@($u.assignedLicenses) | ForEach-Object { $skuName["$($_.skuId)"] }) -join ', '
    $last = ''; $d = $u.signInActivity.lastSignInDateTime
    if ($d) { $last = ([datetime]$d).ToString('dd/MM/yyyy') }
    $st = 'ok'
    if (-not $u.accountEnabled) { $st = 'crit' } elseif ($d -and ((Get-Date) - [datetime]$d).TotalDays -gt 60) { $st = 'check' }
    [pscustomobject]@{ (T 'סוג' 'Type') = (T 'משתמש' 'User'); (T 'שם' 'Name') = "$($u.displayName) · $($u.userPrincipalName)"; (T 'פרט' 'Detail') = $lic + $(if (-not $u.accountEnabled) { (T ' · חשבון חסום עם רישיון (כסף מבוזבז)' ' · blocked account with a license (wasted cost)') } else { '' }); (T 'כניסה אחרונה' 'Last sign-in') = $last; Status = $st }
}
