param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
. (Join-Path $PSScriptRoot '_M365.ps1')
Connect-TkGraph @('UserAuthenticationMethod.Read.All', 'User.Read.All', 'Directory.Read.All', 'AuditLog.Read.All')

# מנהלים: כל מי שחבר בתפקיד ניהולי פעיל ב-Entra
$admins = @{}
try {
    foreach ($r in Invoke-TkGraphAll 'https://graph.microsoft.com/v1.0/directoryRoles?$expand=members') {
        foreach ($m in @($r.members)) { if ($m.userPrincipalName) { $admins["$($m.userPrincipalName)".ToLower()] = $r.displayName } }
    }
} catch { Write-Error (T "רשימת המנהלים לא נקראה, ולכן העמודה 'מנהל' חלקית: $($_.Exception.Message)" "The admin list could not be read, so the 'Admin' column is incomplete: $($_.Exception.Message)") }

$rows = $null
try {
    # דרך מהירה: הדוח המרוכז (דורש Entra ID P1)
    $rows = Invoke-TkGraphAll 'https://graph.microsoft.com/v1.0/reports/authenticationMethods/userRegistrationDetails'
} catch { $rows = $null }

if ($rows) {
    foreach ($r in $rows | Sort-Object userDisplayName) {
        $isAdm = $r.isAdmin -or $admins.ContainsKey("$($r.userPrincipalName)".ToLower())
        $st = 'ok'; if (-not $r.isMfaRegistered) { $st = 'crit' }
        [pscustomobject]@{ (T 'משתמש' 'User') = $r.userDisplayName; 'UPN' = $r.userPrincipalName; (T 'MFA רשום' 'MFA registered') = $(if ($r.isMfaRegistered) { (T 'כן' 'Yes') } else { (T 'לא' 'No') }); (T 'שיטות' 'Methods') = (@($r.methodsRegistered) -join ', '); (T 'מנהל' 'Admin') = $(if ($isAdm) { (T 'כן' 'Yes') } else { '' }); Status = $st }
    }
    return
}

# דרך חלופית בלי P1: בודקים את שיטות האימות של כל משתמש פעיל עם רישיון
Write-Host (T 'הדוח המרוכז לא זמין בלי Entra ID P1. בודק משתמש אחרי משתמש (לוקח כדקה)...' 'The combined report needs Entra ID P1. Checking users one by one (about a minute)...') -ForegroundColor Cyan
$users = @(Invoke-TkGraphAll 'https://graph.microsoft.com/v1.0/users?$select=id,displayName,userPrincipalName,accountEnabled,assignedLicenses&$top=999' |
           Where-Object { $_.accountEnabled -and @($_.assignedLicenses).Count -gt 0 })
$names = @{ 'microsoftAuthenticatorAuthenticationMethod' = 'Authenticator'; 'phoneAuthenticationMethod' = (T 'טלפון' 'Phone'); 'fido2AuthenticationMethod' = 'FIDO2'
            'softwareOathAuthenticationMethod' = (T 'קוד OTP' 'OTP code'); 'windowsHelloForBusinessAuthenticationMethod' = 'Windows Hello'; 'emailAuthenticationMethod' = (T 'מייל' 'Email')
            'passwordAuthenticationMethod' = (T 'סיסמה' 'Password'); 'temporaryAccessPassAuthenticationMethod' = 'TAP' }
$strong = 'microsoftAuthenticator|phone|fido2|softwareOath|windowsHello'
$i = 0
foreach ($u in $users | Sort-Object displayName) {
    $i++; Write-Progress -Activity 'MFA' -Status $u.userPrincipalName -PercentComplete ($i / [math]::Max(1, $users.Count) * 100)
    $types = @(); $readErr = ''
    try { $types = @(Invoke-TkGraphAll "https://graph.microsoft.com/v1.0/users/$($u.id)/authentication/methods" | ForEach-Object { ("$($_.'@odata.type')" -replace '^#microsoft\.graph\.', '') }) } catch { $readErr = $_.Exception.Message }
    $has = [bool](@($types | Where-Object { $_ -match $strong }).Count)
    $isAdm = $admins.ContainsKey("$($u.userPrincipalName)".ToLower())
    $st = 'ok'; if ($readErr) { $st = 'error' } elseif (-not $has) { $st = 'crit' }
    $shown = @($types | ForEach-Object { $n = $names[$_]; if ($n) { $n } else { $_ } }) | Select-Object -Unique
    [pscustomobject]@{ (T 'משתמש' 'User') = $u.displayName; 'UPN' = $u.userPrincipalName; (T 'MFA רשום' 'MFA registered') = $(if ($has) { (T 'כן' 'Yes') } else { (T 'לא' 'No') }); (T 'שיטות' 'Methods') = ($shown -join ', '); (T 'מנהל' 'Admin') = $(if ($isAdm) { (T "כן ($($admins["$($u.userPrincipalName)".ToLower()]))" "Yes ($($admins["$($u.userPrincipalName)".ToLower()]))") } else { '' }); Status = $st }
}
