param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
$os = Get-CimInstance Win32_OperatingSystem
if ($os.ProductType -ne 1) { [pscustomobject]@{ (T 'שלב' 'Step') = (T 'נקודת שחזור' 'Restore point'); Status = 'failed'; (T 'פרטים' 'Details') = (T 'זה שרת. נקודות שחזור קיימות רק ב-Windows 10/11.' 'This is a server. Restore points exist only on Windows 10/11.') }; return }
try {
    Checkpoint-Computer -Description "IT-Toolkit $(Get-Date -Format 'dd/MM/yyyy HH:mm')" -RestorePointType MODIFY_SETTINGS -ErrorAction Stop -WarningAction Stop
    [pscustomobject]@{ (T 'שלב' 'Step') = (T 'נקודת שחזור' 'Restore point'); Status = 'done'; (T 'פרטים' 'Details') = (T 'נוצרה' 'Created') }
} catch {
    $m = $_.Exception.Message
    if ($m -match '1440|24') { $m = (T 'כבר נוצרה נקודת שחזור ב-24 השעות האחרונות (מגבלה של Windows).' 'A restore point was already created in the last 24 hours (a Windows limit).') }
    elseif ($m -match 'disabled|מושבת|service') { $m = (T "הגנת המערכת כבויה בכונן C. להפעיל: Enable-ComputerRestore -Drive C:\ · $m" "System protection is off on drive C. Turn it on with: Enable-ComputerRestore -Drive C:\ · $m") }
    [pscustomobject]@{ (T 'שלב' 'Step') = (T 'נקודת שחזור' 'Restore point'); Status = 'failed'; (T 'פרטים' 'Details') = $m }
}
Get-ComputerRestorePoint -ErrorAction SilentlyContinue | Select-Object -Last 5 | ForEach-Object {
    [pscustomobject]@{ (T 'שלב' 'Step') = (T 'קיימת' 'Existing'); Status = ''; (T 'פרטים' 'Details') = "$($_.Description) · $($_.ConvertToDateTime($_.CreationTime))" }
}
