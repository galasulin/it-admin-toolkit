param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
$new = "$($P.NewName)".Trim().ToUpper()
$dom = "$($P.Domain)".Trim()
$cred = $P.DomainCred
$cs = Get-CimInstance Win32_ComputerSystem
function Emit($n, $s, $d) { [pscustomobject]@{ (T 'שלב' 'Step') = $n; Status = $s; (T 'פרטים' 'Details') = "$d" } }
if ($new -and $new.Length -gt 15) { throw (T 'שם מחשב מוגבל ל-15 תווים' 'A computer name is limited to 15 characters') }
if ($new -and $new -notmatch '^[A-Z0-9\-]+$') { throw (T 'שם מחשב: רק אותיות באנגלית, ספרות ומקף' 'Computer name: only English letters, digits and hyphens') }
if ($dom -and $cs.PartOfDomain -and $dom -ne $cs.Domain -and $cs.Domain -notlike "$dom.*") { throw (T "המחשב כבר בדומיין $($cs.Domain). כדי לעבור ל-$dom צריך קודם להוציא אותו מהדומיין. לא בוצע שינוי." "The computer is already in the domain $($cs.Domain). To move it to $dom, remove it from that domain first. Nothing was changed.") }
$args2 = @{ Force = $true; ErrorAction = 'Stop' }
if ($dom -and -not $cs.PartOfDomain) {
    if (-not $cred) { throw (T 'חסר משתמש לצירוף לדומיין' 'A user for joining the domain is missing') }
    $args2.DomainName = $dom; $args2.Credential = $cred
    if ($new -and $new -ne $env:COMPUTERNAME) { $args2.NewName = $new }
    if ($P.OU) { $args2.OUPath = "$($P.OU)" }
    Add-Computer @args2
    Emit (T 'צירוף לדומיין' 'Join domain') 'done' (T "$dom$(if ($args2.NewName) { " · שם חדש: $new" })" "$dom$(if ($args2.NewName) { " · new name: $new" })")
} elseif ($new -and $new -ne $env:COMPUTERNAME) {
    $r = @{ NewName = $new; Force = $true; ErrorAction = 'Stop' }
    if ($cs.PartOfDomain -and $cred) { $r.DomainCredential = $cred }
    Rename-Computer @r
    Emit (T 'שינוי שם' 'Rename') 'done' "$env:COMPUTERNAME → $new"
} else { Emit (T 'אין שינוי' 'No change') 'ok' (T "המחשב כבר בדומיין $($cs.Domain) עם השם $env:COMPUTERNAME" "The computer is already in the domain $($cs.Domain) with the name $env:COMPUTERNAME") }
Emit (T 'הבא בתור' 'Next step') 'check' (T 'נדרש אתחול כדי שהשינוי ייכנס לתוקף. הכלי לא מאתחל לבד. אפשר להשתמש ב"אתחול מתוזמן".' 'A restart is needed for the change to take effect. The tool does not restart by itself. You can use "Scheduled restart".')
