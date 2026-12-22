param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
try { $vols = @(Get-BitLockerVolume -ErrorAction Stop) } catch {
    [pscustomobject]@{ (T 'כונן' 'Drive') = ''; (T 'הצפנה' 'Encryption') = ''; (T 'אחוז' 'Percent') = ''; (T 'הגנה' 'Protection') = ''; (T 'מפתחות' 'Key protectors') = ''; Status = 'check'; (T 'פרטים' 'Details') = (T "BitLocker לא זמין במחשב הזה: $($_.Exception.Message)" "BitLocker is not available on this computer: $($_.Exception.Message)") }; return
}
foreach ($v in $vols) {
    $prot = @($v.KeyProtector | ForEach-Object { "$($_.KeyProtectorType)" }) -join ', '
    $st = 'ok'; $note = ''
    if ("$($v.ProtectionStatus)" -ne 'On') { $st = 'warn'; $note = (T 'הכונן לא מוגן' 'The drive is not protected') }
    if ($v.VolumeType -eq 'OperatingSystem' -and "$($v.ProtectionStatus)" -ne 'On') { $st = 'crit'; $note = (T 'כונן המערכת לא מוצפן או שההגנה מושהית' 'The system drive is not encrypted, or protection is suspended') }
    if ("$($v.ProtectionStatus)" -eq 'On' -and $prot -notmatch 'RecoveryPassword') { $st = 'warn'; $note = (T 'אין Recovery Password. אם יש תקלה, אין דרך לפתוח את הכונן.' 'There is no Recovery Password. If something fails, the drive cannot be unlocked.') }
    [pscustomobject]@{ (T 'כונן' 'Drive') = $v.MountPoint; (T 'הצפנה' 'Encryption') = "$($v.VolumeStatus)"; (T 'אחוז' 'Percent') = $v.EncryptionPercentage; (T 'הגנה' 'Protection') = "$($v.ProtectionStatus)"; (T 'מפתחות' 'Key protectors') = $prot; Status = $st; (T 'פרטים' 'Details') = $note }
}
