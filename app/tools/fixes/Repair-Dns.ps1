param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
function Step($n, [scriptblock]$b) {
    try { $o = & $b; [pscustomobject]@{ (T 'שלב' 'Step') = $n; Status = 'done'; (T 'פרטים' 'Details') = "$o".Trim() } }
    catch { [pscustomobject]@{ (T 'שלב' 'Step') = $n; Status = 'failed'; (T 'פרטים' 'Details') = $_.Exception.Message } }
}
Step (T 'ניקוי DNS Cache' 'Clear DNS cache') { Clear-DnsClientCache; 'OK' }
Step (T 'רישום מחדש ב-DNS' 'Re-register in DNS') { ipconfig.exe /registerdns | Out-Null; (T 'נשלחה בקשת רישום. עשוי לקחת עד 15 דקות.' 'Registration was requested. It can take up to 15 minutes.') }
Step (T 'שרתי DNS מוגדרים' 'Configured DNS servers') { (Get-DnsClientServerAddress -AddressFamily IPv4 | Where-Object { $_.ServerAddresses } | ForEach-Object { "$($_.InterfaceAlias): $($_.ServerAddresses -join ', ')" }) -join ' | ' }
