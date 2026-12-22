param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
$days = 60; if ($P.Days) { $days = [int]$P.Days }
$certs = @(Get-ChildItem Cert:\LocalMachine\My -ErrorAction SilentlyContinue)
if ($certs.Count -eq 0) { [pscustomobject]@{ (T 'תעודה' 'Certificate') = (T 'אין תעודות בחנות LocalMachine\My' 'There are no certificates in LocalMachine\My'); (T 'מנפיק' 'Issuer') = ''; (T 'פג תוקף' 'Expires') = ''; (T 'ימים שנותרו' 'Days left') = ''; Status = 'ok'; 'Thumbprint' = '' }; return }
foreach ($c in $certs | Sort-Object NotAfter) {
    $left = [int]($c.NotAfter - (Get-Date)).TotalDays
    $st = 'ok'; if ($left -lt 0) { $st = 'crit' } elseif ($left -lt 14) { $st = 'crit' } elseif ($left -lt $days) { $st = 'warn' }
    $name = $c.FriendlyName; if (-not $name) { $name = $c.Subject }
    [pscustomobject]@{ (T 'תעודה' 'Certificate') = $name; (T 'מנפיק' 'Issuer') = ($c.Issuer -replace '^CN=([^,]+).*', '$1'); (T 'פג תוקף' 'Expires') = $c.NotAfter.ToString('dd/MM/yyyy'); (T 'ימים שנותרו' 'Days left') = $left; Status = $st; 'Thumbprint' = $c.Thumbprint }
}
