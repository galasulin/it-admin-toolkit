param([hashtable]$P = @{})
function T($he, $en) { if ($P.Lang -eq 'en') { $en } else { $he } }
if (-not (Get-Service -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^MSSQLSERVER$|^MSSQL\$' })) { [pscustomobject]@{ 'Instance' = $env:COMPUTERNAME; Status = 'na'; (T 'פרטים' 'Details') = (T 'אין SQL Server במחשב הזה. בחר ביעד שרת SQL.' 'There is no SQL Server on this computer. Choose a SQL server as the target.') }; return }
$instances = @('.'); if ($P.Instances) { $instances = @($P.Instances) }
$q = @"
SELECT j.name, j.enabled, s.last_run_outcome AS o, s.last_run_date AS d, s.last_run_time AS t, s.last_run_duration AS dur,
 (SELECT TOP 1 h.message FROM msdb.dbo.sysjobhistory h WHERE h.job_id=j.job_id AND h.step_id=0 ORDER BY h.instance_id DESC) AS msg,
 (SELECT COUNT(*) FROM msdb.dbo.sysjobhistory h WHERE h.job_id=j.job_id AND h.step_id=0 AND h.run_status=0
   AND msdb.dbo.agent_datetime(h.run_date,h.run_time) > DATEADD(day,-7,GETDATE())) AS fails7
FROM msdb.dbo.sysjobs j LEFT JOIN msdb.dbo.sysjobservers s ON s.job_id=j.job_id ORDER BY j.name
"@
$outc = @{ 0 = (T 'נכשל' 'Failed'); 1 = (T 'הצליח' 'Succeeded'); 2 = (T 'ניסיון חוזר' 'Retry'); 3 = (T 'בוטל' 'Cancelled'); 5 = (T 'לא ידוע' 'Unknown') }
foreach ($inst in $instances) {
    $cn = New-Object System.Data.SqlClient.SqlConnection "Server=$inst;Database=msdb;Integrated Security=True;Connect Timeout=10;Application Name=IT-Toolkit"
    try {
        $cn.Open(); $cmd = $cn.CreateCommand(); $cmd.CommandText = $q
        $dt = New-Object System.Data.DataTable; $dt.Load($cmd.ExecuteReader())
    } catch { [pscustomobject]@{ 'Instance' = $inst; 'Job' = ''; (T 'פעיל' 'Active') = ''; Status = 'error'; (T 'הרצה אחרונה' 'Last run') = ''; (T 'כישלונות 7 ימים' 'Failures in 7 days') = ''; (T 'פרטים' 'Details') = $_.Exception.Message }; continue }
    finally { $cn.Close() }
    $iname = ($inst -split '\\')[1]
    $svcName = 'SQLSERVERAGENT'; if ($iname -and $iname -ne 'MSSQLSERVER') { $svcName = "SQLAgent`$$iname" }
    $agent = Get-Service -Name $svcName -ErrorAction SilentlyContinue
    if ($agent -and $agent.Status -ne 'Running') { [pscustomobject]@{ 'Instance' = $inst; 'Job' = (T 'שירות SQL Agent' 'SQL Agent service'); (T 'פעיל' 'Active') = ''; Status = 'crit'; (T 'הרצה אחרונה' 'Last run') = ''; (T 'כישלונות 7 ימים' 'Failures in 7 days') = ''; (T 'פרטים' 'Details') = (T "השירות במצב $($agent.Status). אף Job לא ירוץ." "The service is $($agent.Status). No job will run.") } }
    foreach ($r in $dt.Rows) {
        $when = ''
        if (-not ($r.d -is [DBNull]) -and [int]$r.d -gt 0) {
            $ds = "$($r.d)"; $ts = ("{0:D6}" -f [int]$r.t)
            $when = "$($ds.Substring(6,2))/$($ds.Substring(4,2))/$($ds.Substring(0,4)) $($ts.Substring(0,2)):$($ts.Substring(2,2))"
        }
        $o = -1; if (-not ($r.o -is [DBNull])) { $o = [int]$r.o }
        $txt = $outc[$o]; if (-not $txt) { $txt = (T 'לא רץ' 'Has not run') }
        $st = 'ok'
        if ([int]$r.enabled -eq 0) { $st = 'na'; $txt = (T "מושבת · $txt" "Disabled · $txt") }
        elseif ($o -eq 0) { $st = 'crit' }
        elseif ([int]$r.fails7 -gt 0) { $st = 'warn' }
        $msg = "$($r.msg)"; if ($o -ne 0) { $msg = '' } elseif ($msg.Length -gt 200) { $msg = $msg.Substring(0, 200) + '…' }
        [pscustomobject]@{ 'Instance' = $inst; 'Job' = "$($r.name)"; (T 'פעיל' 'Active') = $(if ([int]$r.enabled) { (T 'כן' 'Yes') } else { (T 'לא' 'No') }); Status = $st; (T 'הרצה אחרונה' 'Last run') = "$when · $txt"; (T 'כישלונות 7 ימים' 'Failures in 7 days') = [int]$r.fails7; (T 'פרטים' 'Details') = $msg }
    }
}
