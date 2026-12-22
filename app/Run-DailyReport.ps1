# הרצה בלי חלון של צ'קליסט הבוקר (המשימה המתוזמנת מפעילה אותו). שומר דוח, פותח אותו, ומודיע אם יש בעיות.
param([string]$DataRoot = '', [switch]$Quiet)
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
Import-Module (Join-Path $Root 'modules\Toolkit.Core.psm1') -Force
if (-not $DataRoot) { $DataRoot = Get-TkDataRoot $Root }
$lang = (Get-TkPref -DataRoot $DataRoot).lang; if (-not $lang) { $lang = 'he' }
$tool = (Get-TkCatalog $Root).tools | Where-Object { $_.id -eq 'rep-daily' }
$job = Start-TkTool -Root $Root -DataRoot $DataRoot -Tool $tool -Target 'localhost' -Params @{ Lang = $lang }
$null = Wait-Job $job -Timeout 3600
if ("$($job.State)" -eq 'Running') { Stop-Job $job }
$r = Receive-TkJob $job
$t = ConvertTo-TkTable $r.output $lang
$status = Get-TkRunStatus -JobState $r.state -ErrorCount $r.errors.Count -Codes $t.codes -RowCount $t.data.Count
$path = Save-TkAutoReport -DataRoot $DataRoot -ToolId 'rep-daily' -Table $t -Status $status -Errors $r.errors
$cls = @($t.codes | ForEach-Object { Get-TkStatusClass $_ })
$bad = @($cls | Where-Object { $_ -eq 'crit' }).Count; $warn = @($cls | Where-Object { $_ -eq 'warn' }).Count
Write-TkLog -DataRoot $DataRoot -ToolId 'rep-daily (scheduled)' -Target 'all' -Status $status -Rows $t.data.Count -ErrorText "critical=$bad warn=$warn $($r.errors -join ' ')"
Add-TkHistory -DataRoot $DataRoot -ToolId 'rep-daily' -Target 'localhost' -Status $status -Rows $t.data.Count
if ($Quiet) { return }
if ($path) { Open-TkAsUser $path }
if ($bad -gt 0 -or $warn -gt 0 -or $status -ne 'OK') {
    Add-Type -AssemblyName PresentationFramework
    $msg = Get-TkText "צ'קליסט בוקר: $bad בעיות קריטיות, $warn אזהרות." "Morning checklist: $bad critical, $warn warnings." $lang
    if (-not $path) { $msg = Get-TkText "צ'קליסט הבוקר לא הצליח לרוץ: $($r.errors | Select-Object -First 1)" "The morning checklist could not run: $($r.errors | Select-Object -First 1)" $lang }
    [System.Windows.MessageBox]::Show($msg, (Get-TkText 'ארגז כלים IT' 'IT Toolkit' $lang), 'OK', 'Warning', 'OK', $(if ($lang -eq 'en') { 'None' } else { 'RtlReading' })) | Out-Null
}
