param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
$hosts = @("$($P.Hosts)" -split '[,; ]+' | Where-Object { $_ })
if ($hosts.Count -eq 0) { $hosts = @('localhost') }
$ports = @("$($P.Ports)" -split '[,; ]+' | Where-Object { $_ -match '^\d+$' } | ForEach-Object { [int]$_ })
$names = @{ 3389 = 'RDP'; 445 = (T 'SMB (שיתופים)' 'SMB (shares)'); 5985 = 'WinRM'; 5986 = 'WinRM HTTPS'; 1433 = 'SQL Server'; 80 = 'HTTP'; 443 = 'HTTPS'; 53 = 'DNS'; 389 = 'LDAP'; 636 = 'LDAPS'; 88 = 'Kerberos'; 135 = 'RPC'; 22 = 'SSH'; 21 = 'FTP'; 25 = 'SMTP'; 587 = 'SMTP Submission' }
function Emit($h, $c, $s, $d) { [pscustomobject]@{ (T 'יעד' 'Target') = $h; (T 'בדיקה' 'Check') = $c; Status = $s; (T 'פרטים' 'Details') = "$d" } }
foreach ($h in $hosts) {
    try { $ips = @([System.Net.Dns]::GetHostAddresses($h) | Where-Object { $_.AddressFamily -eq 'InterNetwork' } | ForEach-Object { $_.IPAddressToString }); Emit $h 'DNS' 'ok' ($ips -join ', ') }
    catch { Emit $h 'DNS' 'crit' (T 'השם לא מתורגם לכתובת' 'The name does not resolve to an address'); continue }
    $ping = New-Object System.Net.NetworkInformation.Ping
    $ok = 0; $ms = @()
    for ($i = 0; $i -lt 3; $i++) { try { $r = $ping.Send($h, 1000); if ($r.Status -eq 'Success') { $ok++; $ms += $r.RoundtripTime } } catch { Write-Verbose "ping $h failed" } }
    if ($ok -gt 0) { Emit $h 'Ping' $(if ($ok -eq 3) { 'ok' } else { 'warn' }) ((T "{0}/3 · ממוצע {1} ms" "{0}/3 · average {1} ms") -f $ok, [math]::Round(($ms | Measure-Object -Average).Average)) }
    else { Emit $h 'Ping' 'check' (T 'אין תשובה. ייתכן שחומת האש חוסמת ICMP, וזה לא בהכרח תקלה.' 'No reply. A firewall may be blocking ICMP, so this is not necessarily a fault.') }
    foreach ($port in $ports) {
        $c = New-Object System.Net.Sockets.TcpClient
        $open = $false
        try { $a = $c.BeginConnect($h, $port, $null, $null); if ($a.AsyncWaitHandle.WaitOne(1500)) { $c.EndConnect($a); $open = $true } } catch { $open = $false } finally { $c.Close() }
        $n = $names[$port]; if (-not $n) { $n = '' }
        Emit $h (T "פורט $port $n" "Port $port $n").Trim() $(if ($open) { 'ok' } else { 'warn' }) $(if ($open) { (T 'פתוח' 'Open') } else { (T 'סגור / חסום' 'Closed / blocked') })
    }
}
