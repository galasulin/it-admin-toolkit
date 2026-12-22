param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
# ייצוא הפרופילים ל-XML (לא תלוי בשפת Windows), קריאה ומחיקה מיידית של הקבצים הזמניים
$tmp = Join-Path $env:TEMP ("wlan-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmp | Out-Null
try {
    netsh.exe wlan export profile key=clear folder="$tmp" | Out-Null
    $files = @(Get-ChildItem $tmp -Filter *.xml -ErrorAction SilentlyContinue)
    if ($files.Count -eq 0) { [pscustomobject]@{ (T 'רשת' 'Network') = (T 'אין פרופילי WiFi שמורים (או שאין כרטיס אלחוטי)' 'No saved WiFi profiles (or no wireless adapter)'); (T '*סיסמה' '*Password') = ''; (T 'אבטחה' 'Security') = ''; (T 'התחברות אוטומטית' 'Connects automatically') = '' }; return }
    foreach ($f in $files) {
        [xml]$x = Get-Content $f.FullName -Raw
        $w = $x.WLANProfile
        [pscustomobject]@{
            (T 'רשת' 'Network') = $w.SSIDConfig.SSID.name
            (T '*סיסמה' '*Password') = "$($w.MSM.security.sharedKey.keyMaterial)"
            (T 'אבטחה' 'Security') = "$($w.MSM.security.authEncryption.authentication)"
            (T 'התחברות אוטומטית' 'Connects automatically') = "$($w.connectionMode)"
        }
    }
} finally { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }
