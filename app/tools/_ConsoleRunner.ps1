param([string]$Script, [string]$InFile, [string]$OutFile, [string]$Lang = 'he')
function T($he, $en) { if ($Lang -eq 'en') { $en } else { $he } }
# מריץ כלי בחלון גלוי (לכלים שצריכים התחברות אינטראקטיבית) ומחזיר את התוצאה כ-JSON
$Host.UI.RawUI.WindowTitle = (T 'ארגז כלים IT · ' 'IT Toolkit · ') + [IO.Path]::GetFileNameWithoutExtension($Script)
$p = @{}
if (Test-Path $InFile) {
    $j = Get-Content $InFile -Raw -Encoding UTF8 | ConvertFrom-Json
    foreach ($pr in $j.PSObject.Properties) { $p[$pr.Name] = $pr.Value }
}
try {
    $res = @(& $Script $p)
    if ($res.Count -eq 0) { $res = @([pscustomobject]@{ Status = 'ok'; (T 'פרטים' 'Details') = (T 'אין תוצאות' 'No results') }) }
    ConvertTo-Json -InputObject $res -Depth 4 | Set-Content -Path $OutFile -Encoding UTF8
} catch {
    $err = @([pscustomobject]@{ Status = 'error'; (T 'פרטים' 'Details') = $_.Exception.Message })
    ConvertTo-Json -InputObject $err -Depth 3 | Set-Content -Path $OutFile -Encoding UTF8
    Write-Host ''
    Write-Host ((T 'שגיאה: ' 'Error: ') + $_.Exception.Message) -ForegroundColor Red
    Write-Host (T 'השגיאה נשלחה לחלון הכלי. החלון ייסגר בעוד 8 שניות.' 'The error was sent to the toolkit window. This window closes in 8 seconds.')
    Start-Sleep -Seconds 8
}
