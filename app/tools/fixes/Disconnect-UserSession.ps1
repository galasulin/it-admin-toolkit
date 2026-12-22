param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
$id = "$($P.SessionId)".Trim()
if ($id -notmatch '^\d+$') { [pscustomobject]@{ (T 'פעולה' 'Action') = (T 'ניתוק סשן' 'Sign out session'); Status = 'failed'; (T 'פרטים' 'Details') = (T 'צריך מספר סשן (ID). להריץ קודם "מי מחובר עכשיו".' 'A session ID is required. Run "Who is signed in" first.') }; return }
logoff.exe $id 2>&1 | Out-Null
[pscustomobject]@{ (T 'פעולה' 'Action') = (T "Log off לסשן $id" "Sign out session $id"); Status = $(if ($LASTEXITCODE -eq 0) { 'done' } else { 'failed' }); (T 'פרטים' 'Details') = $(if ($LASTEXITCODE -ne 0) { "logoff: $LASTEXITCODE" } else { (T 'קבצים פתוחים שלא נשמרו אצל המשתמש אבדו.' 'Any files the user had not saved are lost.') }) }
