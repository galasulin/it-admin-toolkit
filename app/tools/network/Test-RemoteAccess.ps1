param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
$t = "$($P.Target)".Trim()
function Emit($c, $s, $d) { [pscustomobject]@{ (T 'בדיקה' 'Check') = $c; Status = $s; (T 'פרטים' 'Details') = "$d" } }
if (-not $t -or $t -in '.', 'localhost', '127.0.0.1', $env:COMPUTERNAME) { Emit (T 'יעד' 'Target') 'ok' (T 'זה המחשב הזה. אין צורך בגישה מרחוק.' 'This is the local computer. Remote access is not needed.'); return }
$cred = $P._Cred
try { [void][System.Net.Dns]::GetHostAddresses($t); Emit 'DNS' 'ok' (T "$t מתורגם" "$t resolves") } catch { Emit 'DNS' 'crit' (T 'השם לא מתורגם. לבדוק שם או DNS.' 'The name does not resolve. Check the name or DNS.'); return }
$c = New-Object System.Net.Sockets.TcpClient; $open = $false
try { $a = $c.BeginConnect($t, 5985, $null, $null); if ($a.AsyncWaitHandle.WaitOne(2000)) { $c.EndConnect($a); $open = $true } } catch { $open = $false } finally { $c.Close() }
if (-not $open) {
    Emit (T 'פורט 5985 (WinRM)' 'Port 5985 (WinRM)') 'crit' (T 'סגור. אפשרויות: המחשב כבוי, חומת אש חוסמת, או ש-WinRM לא מופעל.' 'Closed. The computer may be off, a firewall may be blocking it, or WinRM is not enabled.')
    Emit (T 'פתרון' 'Fix') 'check' (T 'על המחשב עצמו כמנהל: Enable-PSRemoting -Force · או בכל הארגון דרך GPO: Computer Config > Policies > Admin Templates > Windows Components > WinRM Service > Allow remote server management' 'On that computer, as administrator: Enable-PSRemoting -Force · or for the whole organisation through GPO: Computer Config > Policies > Admin Templates > Windows Components > WinRM Service > Allow remote server management')
    return
}
Emit (T 'פורט 5985 (WinRM)' 'Port 5985 (WinRM)') 'ok' (T 'פתוח' 'Open')
try {
    $a = @{ ComputerName = $t; ScriptBlock = { "$env:COMPUTERNAME|$((Get-CimInstance Win32_OperatingSystem).Caption)|$($PSVersionTable.PSVersion)" }; ErrorAction = 'Stop' }
    if ($cred) { $a.Credential = $cred }
    $r = (Invoke-Command @a) -split '\|'
    Emit (T 'הרצה מרחוק' 'Remote run') 'ok' (T "עובד · $($r[0]) · $($r[1]) · PowerShell $($r[2])" "Works · $($r[0]) · $($r[1]) · PowerShell $($r[2])")
} catch {
    $m = $_.Exception.Message
    $hint = ''
    if ($m -match 'Access is denied|הגישה נדחתה') { $hint = (T 'אין הרשאה. ללחוץ "הרשאות..." ולהזין משתמש Domain Admin.' 'Access denied. Choose "Credentials" and enter a Domain Admin user.') }
    elseif ($m -match 'Kerberos|TrustedHosts') { $hint = (T 'בעיית אימות. להשתמש בשם המלא (FQDN) של המחשב ולא ב-IP.' 'Authentication problem. Use the full computer name (FQDN) and not an IP address.') }
    Emit (T 'הרצה מרחוק' 'Remote run') 'crit' "$hint $m".Trim()
}
