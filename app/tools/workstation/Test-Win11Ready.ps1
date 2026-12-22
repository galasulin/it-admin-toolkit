param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
function Row($req, $found, [bool]$ok, $note = '') {
    $st = 'ok'; if (-not $ok) { $st = 'crit' }
    [pscustomobject]@{ (T 'דרישה' 'Requirement') = $req; (T 'נמצא' 'Found') = "$found"; Status = $st; (T 'הערה' 'Note') = $note }
}
$cs = Get-CimInstance Win32_ComputerSystem
$os = Get-CimInstance Win32_OperatingSystem
$cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
$ram = [math]::Round($cs.TotalPhysicalMemory / 1GB, 1)
Row (T 'זיכרון 4GB ומעלה' '4GB of memory or more') "$ram GB" ($ram -ge 3.8)
$c = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='$($env:SystemDrive)'"
$sz = [math]::Round($c.Size / 1GB)
Row (T 'דיסק מערכת 64GB ומעלה' 'System disk of 64GB or more') "$sz GB" ($sz -ge 64)
Row (T 'מערכת 64 ביט' '64-bit system') $os.OSArchitecture ($os.OSArchitecture -match '64')
$tpmTxt = (T 'לא נמצא' 'Not found'); $tpmOk = $false
try {
    $t = Get-CimInstance -Namespace 'root\cimv2\security\microsofttpm' -ClassName Win32_Tpm -ErrorAction Stop
    if ($t) { $tpmTxt = (T "SpecVersion $($t.SpecVersion) · מופעל: $($t.IsEnabled_InitialValue)" "SpecVersion $($t.SpecVersion) · enabled: $($t.IsEnabled_InitialValue)"); $tpmOk = ("$($t.SpecVersion)" -match '^2\.0') }
} catch { $tpmTxt = (T "לא ניתן לבדוק: $($_.Exception.Message)" "Could not be checked: $($_.Exception.Message)") }
Row 'TPM 2.0' $tpmTxt $tpmOk (T 'אם לא נמצא, לבדוק ב-BIOS: PTT (Intel) או fTPM (AMD)' 'If it was not found, check the BIOS: PTT (Intel) or fTPM (AMD)')
$sb = (T 'לא נתמך (BIOS ישן / Legacy)' 'Not supported (old BIOS / Legacy)'); $sbOk = $false; $uefi = $false
try { $v = Confirm-SecureBootUEFI -ErrorAction Stop; $uefi = $true; $sbOk = [bool]$v; if ($v) { $sb = (T 'פעיל' 'Active') } else { $sb = (T 'כבוי' 'Off') } } catch {
    if ("$_" -match 'not supported|אינו נתמך') { $sb = (T 'לא נתמך (Legacy BIOS)' 'Not supported (Legacy BIOS)') } else { $uefi = $true; $sb = (T 'לא ידוע' 'Unknown') }
}
Row 'UEFI' $(if ($uefi) { (T 'כן' 'Yes') } else { (T 'לא (Legacy)' 'No (Legacy)') }) $uefi (T 'מעבר מ-Legacy ל-UEFI: mbr2gpt' 'Moving from Legacy to UEFI: mbr2gpt')
Row 'Secure Boot' $sb $sbOk
[pscustomobject]@{ (T 'דרישה' 'Requirement') = (T 'מעבר נתמך' 'Supported processor'); (T 'נמצא' 'Found') = "$($cpu.Name)".Trim(); Status = 'check'; (T 'הערה' 'Note') = (T 'Intel דור 8 ומעלה, AMD Ryzen 2000 ומעלה (לאמת ברשימת Microsoft)' 'Intel 8th gen or later, AMD Ryzen 2000 or later (verify in the Microsoft list)') }
