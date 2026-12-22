param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
$lines = @(quser.exe 2>$null)
if ($lines.Count -le 1) {
    $u = (Get-CimInstance Win32_ComputerSystem).UserName
    [pscustomobject]@{ (T 'משתמש' 'User') = "$u"; (T 'סשן' 'Session') = 'console'; 'ID' = ''; (T 'מצב סשן' 'Session state') = ''; (T 'זמן סרק' 'Idle time') = ''; (T 'כניסה' 'Sign-in') = ''; (T 'הערה' 'Note') = (T 'quser לא החזיר נתונים' 'quser returned no data') }
    return
}
foreach ($l in $lines | Select-Object -Skip 1) {
    $t = $l.TrimStart(' ', '>')
    $parts = $t -split '\s{2,}'
    if ($parts.Count -eq 6) {
        [pscustomobject]@{ (T 'משתמש' 'User') = $parts[0]; (T 'סשן' 'Session') = $parts[1]; 'ID' = $parts[2]; (T 'מצב סשן' 'Session state') = $parts[3]; (T 'זמן סרק' 'Idle time') = $parts[4]; (T 'כניסה' 'Sign-in') = $parts[5]; (T 'הערה' 'Note') = '' }
    } elseif ($parts.Count -eq 5) {
        [pscustomobject]@{ (T 'משתמש' 'User') = $parts[0]; (T 'סשן' 'Session') = ''; 'ID' = $parts[1]; (T 'מצב סשן' 'Session state') = $parts[2]; (T 'זמן סרק' 'Idle time') = $parts[3]; (T 'כניסה' 'Sign-in') = $parts[4]; (T 'הערה' 'Note') = (T 'מנותק (Disconnected)' 'Disconnected') }
    } else {
        [pscustomobject]@{ (T 'משתמש' 'User') = $t; (T 'סשן' 'Session') = ''; 'ID' = ''; (T 'מצב סשן' 'Session state') = ''; (T 'זמן סרק' 'Idle time') = ''; (T 'כניסה' 'Sign-in') = ''; (T 'הערה' 'Note') = '' }
    }
}
