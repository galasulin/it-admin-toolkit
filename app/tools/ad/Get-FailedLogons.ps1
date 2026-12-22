param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
# רץ על ה-DC: ניסיונות כניסה שנכשלו (Kerberos 4771, NTLM 4776, נעילות 4740)
$hours = 24; if ($P.Hours) { $hours = [int]$P.Hours }
$since = (Get-Date).AddHours(-$hours)
$ev = @(Get-WinEvent -FilterHashtable @{ LogName = 'Security'; Id = 4771, 4776, 4740, 4625; StartTime = $since } -MaxEvents 5000 -ErrorAction SilentlyContinue)
$rows = foreach ($e in $ev) {
    $x = [xml]$e.ToXml(); $d = @{}
    foreach ($n in $x.Event.EventData.Data) { $d[$n.Name] = $n.'#text' }
    if ($e.Id -eq 4776 -and $d.Status -eq '0x0') { continue }
    $user = $d.TargetUserName; if (-not $user) { $user = $d.TargetUser }
    $src = $d.IpAddress; if (-not $src -or $src -eq '-') { $src = $d.Workstation }; if (-not $src) { $src = $d.TargetDomainName }
    [pscustomobject]@{ U = $user; S = ("$src" -replace '^::ffff:', ''); Id = $e.Id; T = $e.TimeCreated }
}
$kind = @{ 4771 = 'Kerberos'; 4776 = 'NTLM'; 4740 = (T 'נעילה' 'Lockout'); 4625 = (T 'כניסה נכשלה' 'Failed sign-in') }
if (-not $rows) { [pscustomobject]@{ (T 'משתמש' 'User') = ''; (T 'מקור' 'Source') = ''; (T 'סוג' 'Type') = ''; (T 'כמות' 'Count') = 0; (T 'אחרון' 'Latest') = ''; Status = 'ok' }; return }
$rows | Group-Object U, S, Id | Sort-Object Count -Descending | Select-Object -First 60 | ForEach-Object {
    $f = $_.Group[0]
    $st = 'ok'; if ($f.Id -eq 4740 -or $_.Count -ge 20) { $st = 'crit' } elseif ($_.Count -ge 5) { $st = 'warn' }
    [pscustomobject]@{ (T 'משתמש' 'User') = $f.U; (T 'מקור' 'Source') = $f.S; (T 'סוג' 'Type') = $kind[[int]$f.Id]; (T 'כמות' 'Count') = $_.Count; (T 'אחרון' 'Latest') = ($_.Group | Sort-Object T -Descending | Select-Object -First 1).T.ToString('dd/MM HH:mm'); Status = $st }
}
