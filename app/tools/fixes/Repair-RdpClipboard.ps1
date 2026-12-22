param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
function Emit($n, $st, $d) { [pscustomobject]@{ (T 'שלב' 'Step') = $n; Status = $st; (T 'פרטים' 'Details') = "$d" } }
$k = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp'
try {
    $old = (Get-ItemProperty $k -Name fDisableClip -ErrorAction SilentlyContinue).fDisableClip
    Set-ItemProperty -Path $k -Name fDisableClip -Value 0 -Type DWord -Force
    Emit (T 'fDisableClip ב-RDP-Tcp' 'fDisableClip in RDP-Tcp') 'done' (T "היה: $old · עכשיו: 0" "Was: $old · now: 0")
} catch { Emit (T 'fDisableClip ב-RDP-Tcp' 'fDisableClip in RDP-Tcp') 'failed' $_.Exception.Message }
$pk = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\Terminal Services'
$pv = (Get-ItemProperty $pk -Name fDisableClip -ErrorAction SilentlyContinue).fDisableClip
if ($pv -eq 1) { Emit (T 'מדיניות GPO' 'Group Policy') 'crit' (T 'יש GPO שחוסם העתקה (fDisableClip=1). צריך לתקן ב-Group Policy, אחרת השינוי יחזור.' 'A Group Policy blocks copying (fDisableClip=1). Fix it in Group Policy, or the change will be reverted.') }
elseif ($null -ne $pv) { Emit (T 'מדיניות GPO' 'Group Policy') 'ok' "fDisableClip=$pv" }
else { Emit (T 'מדיניות GPO' 'Group Policy') 'ok' (T 'אין מדיניות שחוסמת' 'No policy blocks it') }
$rc = @(Get-Process rdpclip -ErrorAction SilentlyContinue)
Emit 'rdpclip' '' (T "$($rc.Count) תהליכים פעילים" "$($rc.Count) running processes")
Emit (T 'הבא בתור' 'Next step') '' (T 'המשתמש מבצע Sign Out מלא (לא Disconnect) ומתחבר מחדש.' 'The user signs out fully (not Disconnect) and connects again.')
