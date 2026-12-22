param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
function Emit($prod, $key, $kind, $st) { [pscustomobject]@{ (T 'מוצר' 'Product') = $prod; (T '*מפתח' '*Key') = $key; (T 'מקור' 'Source') = $kind; (T 'מצב רישוי' 'License status') = $st } }
$oem = (Get-CimInstance SoftwareLicensingService -ErrorAction SilentlyContinue).OA3xOriginalProductKey
if ($oem) { Emit (T 'Windows (מפתח יצרן מוטמע ב-BIOS)' 'Windows (manufacturer key stored in BIOS)') $oem 'BIOS / OA3' '' }

# פענוח DigitalProductId מהרישום. במחשבים עם רישיון דיגיטלי זה יהיה מפתח גנרי.
function ConvertFrom-DigitalProductId([byte[]]$id) {
    if (-not $id -or $id.Length -lt 67) { return $null }
    $k = $id[52..66]; $chars = 'BCDFGHJKMPQRTVWXY2346789'; $isWin8 = ([math]::Floor($k[14] / 6)) -band 1
    $k[14] = ($k[14] -band 0xF7) -bor (($isWin8 -band 2) * 4)
    $out = ''
    for ($i = 24; $i -ge 0; $i--) {
        $cur = 0
        for ($j = 14; $j -ge 0; $j--) { $cur = $cur * 256 -bxor $k[$j]; $k[$j] = [math]::Floor($cur / 24); $cur = $cur % 24 }
        $out = $chars[$cur] + $out; $last = $cur
    }
    if ($isWin8 -eq 1) { $out = $out.Substring(1, $last) + 'N' + $out.Substring($last + 1) }
    return ($out -replace '(.{5})(?!$)', '$1-')
}
$dp = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue).DigitalProductId
$dec = ConvertFrom-DigitalProductId $dp
if ($dec) { Emit (T 'Windows (מותקן)' 'Windows (installed)') $dec (T 'רישום (DigitalProductId)' 'Registry (DigitalProductId)') (T 'אם המפתח מתחיל ב-VK7JG או ב-W269N זה רישיון דיגיטלי או KMS' 'A key that starts with VK7JG or W269N means a digital or KMS license') }

$stat = @{ 0 = (T 'לא מורשה' 'Unlicensed'); 1 = (T 'מורשה' 'Licensed'); 2 = (T 'תקופת חסד' 'Grace period'); 3 = (T 'חסד מורחב' 'Extended grace'); 4 = (T 'לא מקורי' 'Not genuine'); 5 = (T 'התראה' 'Notification'); 6 = (T 'חסד מורחב' 'Extended grace') }
foreach ($l in Get-CimInstance SoftwareLicensingProduct -Filter "PartialProductKey IS NOT NULL" -ErrorAction SilentlyContinue) {
    Emit $l.Name "XXXXX-XXXXX-XXXXX-XXXXX-$($l.PartialProductKey)" (T 'חמש תווים אחרונים (Windows / Office)' 'Last five characters (Windows / Office)') $stat[[int]$l.LicenseStatus]
}
