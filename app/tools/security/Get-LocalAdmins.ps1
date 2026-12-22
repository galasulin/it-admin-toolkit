param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
$grpName = (New-Object System.Security.Principal.SecurityIdentifier 'S-1-5-32-544').Translate([System.Security.Principal.NTAccount]).Value.Split('\')[-1]
$members = @()
try {
    $members = Get-LocalGroupMember -SID 'S-1-5-32-544' -ErrorAction Stop | ForEach-Object { [pscustomobject]@{ N = $_.Name; T = "$($_.ObjectClass)"; S = "$($_.PrincipalSource)"; SID = "$($_.SID)" } }
} catch {
    # Get-LocalGroupMember נכשל כשיש SID יתום. נופלים ל-ADSI
    $g = [ADSI]"WinNT://$env:COMPUTERNAME/$grpName,group"
    foreach ($m in @($g.Invoke('Members'))) {
        $path = $m.GetType().InvokeMember('ADsPath', 'GetProperty', $null, $m, $null)
        $cls = $m.GetType().InvokeMember('Class', 'GetProperty', $null, $m, $null)
        $members += [pscustomobject]@{ N = ($path -replace '^WinNT://', '' -replace '/', '\'); T = $cls; S = ''; SID = '' }
    }
}
foreach ($m in $members) {
    $st = 'check'
    if ($m.SID -match '-500$' -or $m.N -match '\\(Domain Admins|מנהלי תחום)$' -or $m.SID -match '-512$') { $st = 'ok' }
    if ($m.N -match '^S-1-') { $st = 'warn' }
    [pscustomobject]@{ (T 'חבר' 'Member') = $m.N; (T 'סוג' 'Type') = $m.T; (T 'מקור' 'Source') = $m.S; Status = $st; (T 'הערה' 'Note') = $(if ($st -eq 'check') { (T 'האם הוא באמת צריך הרשאות מנהל?' 'Does this account really need admin rights?') } elseif ($st -eq 'warn') { (T 'SID יתום (חשבון שנמחק)' 'Orphaned SID (deleted account)') } else { '' }) }
}
