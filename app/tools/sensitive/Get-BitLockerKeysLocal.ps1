param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
try { $vols = @(Get-BitLockerVolume -ErrorAction Stop) } catch { [pscustomobject]@{ (T 'כונן' 'Drive') = ''; 'Key ID' = ''; (T '*מפתח שחזור' '*Recovery key') = ''; Status = 'check'; (T 'פרטים' 'Details') = (T "BitLocker לא זמין: $($_.Exception.Message)" "BitLocker is not available: $($_.Exception.Message)"); (T 'גובה ל-AD?' 'Backed up to AD?') = '' }; return }
foreach ($v in $vols) {
    $rp = @($v.KeyProtector | Where-Object { "$($_.KeyProtectorType)" -eq 'RecoveryPassword' })
    if ($rp.Count -eq 0) { [pscustomobject]@{ (T 'כונן' 'Drive') = $v.MountPoint; 'Key ID' = ''; (T '*מפתח שחזור' '*Recovery key') = ''; Status = 'check'; (T 'פרטים' 'Details') = (T 'אין Recovery Password לכונן הזה' 'This drive has no Recovery Password'); (T 'גובה ל-AD?' 'Backed up to AD?') = '' }; continue }
    foreach ($k in $rp) {
        [pscustomobject]@{ (T 'כונן' 'Drive') = $v.MountPoint; 'Key ID' = "$($k.KeyProtectorId)".Trim('{}'); (T '*מפתח שחזור' '*Recovery key') = $k.RecoveryPassword; (T 'גובה ל-AD?' 'Backed up to AD?') = (T 'לבדוק בכלי "מפתח BitLocker מה-AD"' 'Check with the tool "BitLocker recovery key from AD"') }
    }
}
