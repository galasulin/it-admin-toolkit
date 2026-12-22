param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
$min = 0; [int]::TryParse("$($P.Minutes)", [ref]$min) | Out-Null
if ("$($P.Minutes)".Trim() -in 'cancel', 'בטל') {
    shutdown.exe /a 2>&1 | Out-Null
    [pscustomobject]@{ (T 'פעולה' 'Action') = (T 'ביטול אתחול מתוזמן' 'Cancel scheduled restart'); Status = $(if ($LASTEXITCODE -eq 0) { 'done' } else { 'ok' }); (T 'פרטים' 'Details') = $(if ($LASTEXITCODE -ne 0) { (T 'לא היה אתחול מתוזמן' 'There was no scheduled restart') }) }
    return
}
if ($min -lt 1) { throw (T 'צריך מספר דקות (1 ומעלה), או cancel לביטול' 'Enter a number of minutes (1 or more), or cancel') }
$sec = $min * 60
$msg = (T "המחשב יופעל מחדש בעוד $min דקות לצורך תחזוקה. נא לשמור עבודה." "This computer will restart in $min minutes for maintenance. Please save your work.")
shutdown.exe /r /t $sec /c "$msg" /d p:4:1 2>&1 | Out-Null
$when = (Get-Date).AddMinutes($min).ToString('HH:mm')
[pscustomobject]@{ (T 'פעולה' 'Action') = (T 'אתחול מתוזמן' 'Scheduled restart'); Status = $(if ($LASTEXITCODE -eq 0) { 'done' } else { 'failed' }); (T 'פרטים' 'Details') = $(if ($LASTEXITCODE -ne 0) { "shutdown: $LASTEXITCODE" } else { (T "בשעה $when · המשתמש קיבל הודעה · לביטול: להריץ שוב ולהקליד בטל" "At $when · the user was notified · to cancel, run again and enter: cancel") }) }
