param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
function Emit($n, $st, $d) { [pscustomobject]@{ (T 'שלב' 'Step') = $n; Status = $st; (T 'פרטים' 'Details') = "$d" } }
try { Set-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server' -Name fDenyTSConnections -Value 0 -Type DWord; Emit (T 'הפעלת RDP' 'Enable RDP') 'done' '' } catch { Emit (T 'הפעלת RDP' 'Enable RDP') 'failed' $_.Exception.Message }
try {
    # שם הקבוצה בעברית משתנה, לכן משתמשים במזהה הקבוע שלה
    Enable-NetFirewallRule -Group '@FirewallAPI.dll,-28752' -ErrorAction Stop
    Emit (T 'חומת אש' 'Firewall') 'done' (T 'קבוצת Remote Desktop הופעלה' 'The Remote Desktop group was enabled')
} catch { Emit (T 'חומת אש' 'Firewall') 'failed' $_.Exception.Message }
$nla = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp' -Name UserAuthentication -ErrorAction SilentlyContinue).UserAuthentication
if ($nla -eq 1) { Emit 'NLA' 'ok' (T 'פעיל' 'Active') } else { Emit 'NLA' 'warn' (T 'כבוי. מומלץ להפעיל (UserAuthentication=1)' 'Off. Turning it on is recommended (UserAuthentication=1)') }
