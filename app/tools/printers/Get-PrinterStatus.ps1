param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
$jobs = @{}
foreach ($j in Get-CimInstance Win32_PrintJob -ErrorAction SilentlyContinue) { $n = ($j.Name -split ',')[0]; $jobs[$n] = 1 + [int]$jobs[$n] }
$err = @{ 0 = ''; 1 = (T 'אחר' 'Other'); 2 = (T 'לא ידוע' 'Unknown'); 3 = (T 'נייר נתקע' 'Paper jam'); 4 = (T 'אין נייר' 'Out of paper'); 5 = (T 'טונר נמוך' 'Low toner'); 6 = (T 'אין טונר' 'Out of toner'); 7 = (T 'דלת פתוחה' 'Door open'); 8 = (T 'נייר תקוע' 'Paper stuck'); 9 = (T 'לא מחובר' 'Offline'); 10 = (T 'דרושה התערבות' 'Needs attention'); 11 = (T 'מגש פלט מלא' 'Output tray full') }
$printers = @(Get-CimInstance Win32_Printer -ErrorAction SilentlyContinue | Sort-Object Name)
if ($printers.Count -eq 0) { [pscustomobject]@{ (T 'מדפסת' 'Printer') = (T 'אין מדפסות מוגדרות' 'No printers are configured'); Status = '' }; return }
foreach ($item in $printers) {
    $q = [int]$jobs[$item.Name]
    $st = 'ok'; $d = $err[[int]$item.DetectedErrorState]
    if ($item.WorkOffline) { $st = 'warn'; $d = (T 'במצב Offline' 'In Offline mode') }
    elseif ([int]$item.DetectedErrorState -gt 2) { $st = 'warn' }
    if ($q -gt 5) { $st = 'warn'; $d = (T "$d · תור עמוס" "$d · busy queue").Trim(' ·') }
    [pscustomobject]@{ (T 'מדפסת' 'Printer') = $item.Name; (T 'ברירת מחדל' 'Default') = $(if ($item.Default) { (T 'כן' 'Yes') } else { '' }); (T 'פורט' 'Port') = $item.PortName; (T 'דרייבר' 'Driver') = $item.DriverName; (T 'משותפת' 'Shared as') = $(if ($item.Shared) { $item.ShareName } else { '' }); (T 'עבודות בתור' 'Queued jobs') = $q; Status = $st; (T 'פרטים' 'Details') = $d }
}
