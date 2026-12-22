param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
# בודק קבצים מול VirusTotal. ברירת המחדל שולחת רק את ה-Hash (SHA256), כך שהקובץ עצמו לא יוצא מהמחשב.
# העלאת קובץ שלא מוכר ל-VirusTotal קורית רק אם בחרת "כן". אז הקובץ נשמר אצלם ונגיש למנויים שלהם.
$key = "$($P._VtKey)"
if (-not $key) { throw (T 'חסר VirusTotalApiKey בקובץ config.json (מפתח חינמי: virustotal.com > API key)' 'VirusTotalApiKey is missing in the settings (free key: virustotal.com > API key)') }
$path = "$($P.Path)".Trim('"', ' ')
if (-not (Test-Path $path)) { throw (T "הנתיב לא קיים: $path" "The path does not exist: $path") }
$upload = ("$($P.Upload)".Trim() -in 'yes', 'כן')
$files = @(Get-Item $path | Where-Object { -not $_.PSIsContainer })
if ($files.Count -eq 0) { $files = @(Get-ChildItem $path -File -Recurse -ErrorAction SilentlyContinue | Select-Object -First 50) }
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$h = @{ 'x-apikey' = $key }
$n = 0
foreach ($f in $files) {
    if ($n -gt 0 -and ($n % 4) -eq 0) { Start-Sleep -Seconds 61 }   # מגבלת המפתח החינמי: 4 בקשות בדקה
    $n++
    $sha = (Get-FileHash $f.FullName -Algorithm SHA256).Hash.ToLower()
    $row = [ordered]@{ (T 'קובץ' 'File') = $f.FullName; 'SHA256' = $sha; (T 'זיהויים' 'Detections') = ''; Status = ''; (T 'פרטים' 'Details') = '' }
    try {
        $r = Invoke-RestMethod -Uri "https://www.virustotal.com/api/v3/files/$sha" -Headers $h -ErrorAction Stop
        $s = $r.data.attributes.last_analysis_stats
        $bad = [int]$s.malicious; $sus = [int]$s.suspicious; $tot = $bad + $sus + [int]$s.undetected + [int]$s.harmless
        $row[(T 'זיהויים' 'Detections')] = "$bad/$tot"
        $row['Status'] = $(if ($bad -ge 3) { 'crit' } elseif ($bad -gt 0 -or $sus -gt 0) { 'warn' } else { 'ok' })
        $row[(T 'פרטים' 'Details')] = "https://www.virustotal.com/gui/file/$sha"
    } catch {
        $code = 0; if ($_.Exception.Response) { $code = [int]$_.Exception.Response.StatusCode }
        if ($code -eq 404 -and $upload) {
            if ($f.Length -gt 32MB) { $row['Status'] = 'check'; $row[(T 'פרטים' 'Details')] = (T 'לא מוכר ל-VirusTotal, וגדול מ-32MB להעלאה' 'Unknown to VirusTotal, and larger than the 32MB upload limit') }
            else {
                Add-Type -AssemblyName System.Net.Http
                $cl = New-Object System.Net.Http.HttpClient
                $cl.DefaultRequestHeaders.Add('x-apikey', $key)
                $mp = New-Object System.Net.Http.MultipartFormDataContent
                $fs = [System.IO.File]::OpenRead($f.FullName)
                $mp.Add((New-Object System.Net.Http.StreamContent $fs), 'file', $f.Name)
                $resp = $cl.PostAsync('https://www.virustotal.com/api/v3/files', $mp).Result
                $fs.Close()
                $row['Status'] = 'check'
                $row[(T 'פרטים' 'Details')] = $(if ($resp.IsSuccessStatusCode) { (T "הועלה לסריקה. להריץ שוב בעוד 2-3 דקות, או לבדוק כאן: https://www.virustotal.com/gui/file/$sha" "Uploaded for scanning. Run again in 2-3 minutes, or check here: https://www.virustotal.com/gui/file/$sha") } else { (T "ההעלאה נכשלה: $([int]$resp.StatusCode)" "The upload failed: $([int]$resp.StatusCode)") })
            }
        } elseif ($code -eq 404) { $row['Status'] = 'check'; $row[(T 'פרטים' 'Details')] = (T 'הקובץ לא מוכר ל-VirusTotal. אפשר להריץ שוב עם העלאה = כן' 'The file is unknown to VirusTotal. Run again with upload = Yes') }
        elseif ($code -eq 401) { $row['Status'] = 'error'; $row[(T 'פרטים' 'Details')] = (T 'מפתח ה-API לא תקין' 'The API key is not valid') }
        elseif ($code -eq 429) { $row['Status'] = 'error'; $row[(T 'פרטים' 'Details')] = (T 'עברת את מכסת הבקשות של המפתח החינמי' 'The free key''s request quota was exceeded') }
        else { $row['Status'] = 'error'; $row[(T 'פרטים' 'Details')] = $_.Exception.Message }
    }
    [pscustomobject]$row
}
