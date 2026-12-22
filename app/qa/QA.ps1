#Requires -Version 5.1
<#
.SYNOPSIS
Runs every read-only local tool on this computer and writes a summary to qa\qa-results.json.
.DESCRIPTION
Never runs a tool that changes something, and never starts a tool that is meant for a server, a domain controller or Office 365.
On a domain computer, prn-status asks the print servers and sec-admins looks up domain names; leave them out with -Only.
Sensitive tools are skipped unless -IncludeSensitive is given, and then only their row count and columns are kept.
#>
param([switch]$NoElevate, [switch]$IncludeSensitive, [string[]]$Only, [ValidateSet('he', 'en')][string]$Lang = 'en', [string]$OutFile = '')
$QaDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$Root = Split-Path -Parent $QaDir
if (-not $OutFile) { $OutFile = Join-Path $QaDir 'qa-results.json' }
$pr = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $NoElevate -and -not $pr.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    $a = "-NoProfile -ExecutionPolicy Bypass -NoExit -File `"$PSCommandPath`" -Lang $Lang"; if ($IncludeSensitive) { $a += ' -IncludeSensitive' }
    Start-Process (Join-Path $PSHOME 'powershell.exe') -Verb RunAs -ArgumentList $a; return
}
$Only = @($Only | ForEach-Object { "$_" -split ',' } | Where-Object { $_ })
Import-Module (Join-Path $Root 'modules\Toolkit.Core.psm1') -Force -ErrorAction Stop
$data = Join-Path $env:TEMP ('tk-qa-' + [guid]::NewGuid().ToString('N')); New-Item -ItemType Directory $data | Out-Null
$cfg = (Get-TkConfig -DataRoot $data).config
$skip = 'net-scan', 'sens-vt', 'rep-daily', 'rep-inventory'      # פונים לרשת או לשרתים
$risk = @('read'); if ($IncludeSensitive) { $risk += 'sensitive' }
$queue = New-Object System.Collections.Queue
foreach ($t in (Get-TkCatalog $Root).tools) { if ($t.risk -in $risk -and $t.runOn -in 'target', 'local' -and $t.id -notin $skip -and (-not $Only -or $t.id -in $Only)) { $queue.Enqueue($t) } }
$results = @(); $live = @(); $total = $queue.Count
try {
    while ($queue.Count -or $live.Count) {
        while ($queue.Count -and $live.Count -lt 3) {
            $t = $queue.Dequeue(); $p = @{}
            foreach ($par in @($t.params)) { if ($par) { $p[$par.name] = "$($par.default)" } }
            Add-TkConfigParam -Config $cfg -Tool $t -Target 'localhost' -Requested 'localhost' -Params $p -Lang $Lang
            $live += @{ t = $t; sw = [Diagnostics.Stopwatch]::StartNew(); job = (Start-TkTool -Root $Root -DataRoot $data -Tool $t -Target 'localhost' -Params $p) }
        }
        Start-Sleep -Milliseconds 200
        foreach ($x in @($live | Where-Object { "$($_.job.State)" -notin 'Running', 'NotStarted' -or $_.sw.Elapsed.TotalSeconds -gt 300 })) {
            if ("$($x.job.State)" -eq 'Running') { Stop-Job $x.job }
            $r = Receive-TkJob $x.job; $tb = ConvertTo-TkTable $r.output $Lang
            $st = Get-TkRunStatus -JobState $r.state -ErrorCount $r.errors.Count -Codes $tb.codes -RowCount $tb.data.Count
            $bad = @($tb.codes | Where-Object { $_ -and $_ -notin (Get-TkStatusCode) } | Select-Object -Unique)
            $results += [ordered]@{ id = $x.t.id; status = $st; seconds = [math]::Round($x.sw.Elapsed.TotalSeconds, 1); rows = $tb.data.Count; columns = $tb.columns; codes = @($tb.codes | Where-Object { $_ } | Group-Object | ForEach-Object { "$($_.Name):$($_.Count)" }); unknownCodes = $bad; errors = @($r.errors | Select-Object -First 3) }
            Write-Host ('{0,-20} {1,-8} {2,4} rows {3,6}s  {4}' -f $x.t.id, $st, $tb.data.Count, [math]::Round($x.sw.Elapsed.TotalSeconds, 1), ($r.errors | Select-Object -First 1)) -ForegroundColor $(if ($st -eq 'OK' -and -not $bad) { 'Green' } else { 'Yellow' })
            $live = @($live | Where-Object { $_ -ne $x })
        }
    }
} finally { Remove-Item $data -Recurse -Force -ErrorAction SilentlyContinue }
Write-TkFile $OutFile (ConvertTo-Json @{ when = (Get-Date).ToString('s'); version = (Get-TkVersion $Root); admin = $pr.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator); lang = $Lang; tools = $results } -Depth 6)
Write-Host "$total tools · $(@($results | Where-Object { $_.status -eq 'OK' }).Count) OK · $OutFile"
