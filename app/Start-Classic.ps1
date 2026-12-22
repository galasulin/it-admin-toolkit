#Requires -Version 5.1
# ארגז כלים IT · חלון קלאסי (WPF), למקרה שהממשק הראשי לא עולה
# הפעלה: Run-Classic.cmd
param(
    [ValidateSet('', 'he', 'en')][string]$Lang = '',
    [switch]$NoElevate,
    [string]$DataRoot = '',
    [string]$SelfTest = ''    # בדיקה אוטומטית: בונה את החלון, עובר על כל הכלים, שומר תמונה בנתיב הזה ויוצא
)
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path

$pr = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $NoElevate -and -not $pr.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    $a = "-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File `"$PSCommandPath`""; if ($Lang) { $a += " -Lang $Lang" }
    Start-Process (Join-Path $PSHOME 'powershell.exe') -Verb RunAs -ArgumentList $a
    return
}

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, Microsoft.VisualBasic
trap {
    if ($SelfTest) { Write-Error $_; exit 1 }
    [System.Windows.MessageBox]::Show("$($_.Exception.Message)`n`n$($_.InvocationInfo.PositionMessage)", 'IT Toolkit', 'OK', 'Error') | Out-Null
    break
}
Get-ChildItem (Join-Path $Root 'modules'), (Join-Path $Root 'tools') -Recurse -File -ErrorAction SilentlyContinue | Unblock-File -ErrorAction SilentlyContinue
Import-Module (Join-Path $Root 'modules\Toolkit.Core.psm1') -Force
if (-not $DataRoot) { $DataRoot = Get-TkDataRoot $Root }
if (-not $Lang) { $Lang = (Get-TkPref -DataRoot $DataRoot).lang }
if (-not $Lang) { $Lang = 'he' }
function T($he, $en) { if ($Lang -eq 'en') { $en } else { $he } }

$ConfigState = Get-TkConfig -DataRoot $DataRoot
$Config  = $ConfigState.config
$Catalog = Get-TkCatalog -Root $Root

# הטקסטים הקבועים בחלון כתובים בעברית ב-XAML ומוחלפים כאן
$english = [ordered]@{
    'ייצוא לאקסל (CSV)' = 'Export to Excel (CSV)'; 'ייצוא דוח HTML' = 'Export HTML report'; 'תיקיית לוגים ודוחות' = 'Reports folder'
    'פתיחת שולחן עבודה מרוחק ליעד' = 'Open Remote Desktop to the target'; 'Computer Management מול היעד' = 'Computer Management for the target'
    'בחר כלי מהרשימה' = 'Choose a tool from the list'; 'ארגז כלים IT' = 'IT Toolkit'; 'בדוק חיבור' = 'Test connection'; 'ניהול מחשב' = 'Manage'
    'הרשאות...' = 'Run as...'; 'משתמש נוכחי' = 'Current user'; 'חיפוש כלי' = 'Find a tool'; 'יעד:' = 'Target:'; 'הרץ' = 'Run'; 'עצור' = 'Stop'; 'העתק' = 'Copy'; 'מוכן' = 'Ready'
}
$x = Get-Content (Join-Path $Root 'ui\MainWindow.xaml') -Raw -Encoding UTF8
if ($Lang -eq 'en') { $x = $x.Replace('FlowDirection="RightToLeft"', 'FlowDirection="LeftToRight"'); foreach ($k in $english.Keys) { $x = $x.Replace($k, $english[$k]) } }
[xml]$xaml = $x
$win = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
$ui = @{}
foreach ($n in 'txtTitle', 'txtSubtitle', 'cmbTarget', 'btnTest', 'btnRdp', 'btnMgmt', 'btnCred', 'txtCred', 'txtSearch', 'tvTools', 'txtToolTitle', 'txtToolDesc',
               'bdRisk', 'txtRisk', 'txtRunOn', 'btnRun', 'btnStop', 'btnHtml', 'btnCsv', 'btnCopy', 'btnLogs', 'dgResults', 'txtLog', 'pbBusy', 'txtStatus') { $ui[$n] = $win.FindName($n) }

$script:Tool = $null; $script:Job = $null; $script:JobMeta = $null; $script:Cred = $null; $script:Table = $null; $script:Status = 'OK'; $script:Errors = @()
$brush = { param($hex) (New-Object System.Windows.Media.BrushConverter).ConvertFromString($hex) }

function Add-UiLog([string]$m) { $ui.txtLog.AppendText("$(Get-Date -Format 'HH:mm:ss')  $m`r`n"); $ui.txtLog.ScrollToEnd() }
function Show-Msg([string]$text, [string]$icon = 'Information', [string]$buttons = 'OK') {
    [System.Windows.MessageBox]::Show($win, $text, (T 'ארגז כלים IT' 'IT Toolkit'), $buttons, $icon, 'None', $(if ($Lang -eq 'en') { 'None' } else { 'RtlReading' }))
}

# --- כותרת ויעדים ---
$ui.txtTitle.Text = (@((T 'ארגז כלים IT' 'IT Toolkit'), "$($Config.OrgName)") | Where-Object { $_ }) -join ' · '
$ui.txtSubtitle.Text = (T 'מחובר כ: ' 'Signed in as: ') + "$env:USERDOMAIN\$env:USERNAME · $env:COMPUTERNAME · v$(Get-TkVersion $Root)"
$targets = @('localhost') + @($Config.Servers | ForEach-Object { "$($_.Name)" }) + @("$($Config.DomainController)") + @($Config.Targets) | Where-Object { $_ } | Select-Object -Unique
foreach ($t in $targets) { [void]$ui.cmbTarget.Items.Add("$t") }
$ui.cmbTarget.Text = 'localhost'

# --- עץ הכלים ---
function Show-ToolTree([string]$filter) {
    $ui.tvTools.Items.Clear()
    foreach ($cat in $Catalog.categories) {
        $tools = @($Catalog.tools | Where-Object { $_.category -eq $cat.id })
        if ($filter) { $w = [System.Management.Automation.WildcardPattern]::Escape($filter); $tools = @($tools | Where-Object { "$($_.title.he) $($_.title.en) $($_.desc.he) $($_.desc.en) $($_.id)" -like "*$w*" }) }
        if ($tools.Count -eq 0) { continue }
        $node = New-Object System.Windows.Controls.TreeViewItem
        $node.Header = "$($cat.$Lang)  ($($tools.Count))"; $node.FontWeight = 'SemiBold'
        $node.IsExpanded = [bool]$filter -or ($cat.id -eq $Catalog.categories[0].id)
        foreach ($t in $tools) {
            $leaf = New-Object System.Windows.Controls.TreeViewItem
            $mark = ''; if ($t.risk -eq 'change') { $mark = '  ✎' } elseif ($t.risk -eq 'sensitive') { $mark = '  🔒' }
            $leaf.Header = $t.title.$Lang + $mark; $leaf.Tag = $t.id; $leaf.FontWeight = 'Normal'; $leaf.Padding = '2,3'
            [void]$node.Items.Add($leaf)
        }
        [void]$ui.tvTools.Items.Add($node)
    }
}

function Select-Tool($tool) {
    $script:Tool = $tool
    $ui.txtToolTitle.Text = $tool.title.$Lang; $ui.txtToolDesc.Text = $tool.desc.$Lang
    switch ($tool.risk) {
        'change'    { $ui.txtRisk.Text = (T 'מבצע שינוי · יבקש אישור' 'Makes a change · asks for confirmation'); $ui.bdRisk.Background = (& $brush '#FFE7C2') }
        'sensitive' { $ui.txtRisk.Text = (T 'מידע רגיש · מוצג רק על המסך' 'Sensitive data · shown on screen only'); $ui.bdRisk.Background = (& $brush '#F3D9FA') }
        default     { $ui.txtRisk.Text = (T 'קריאה בלבד · לא משנה כלום' 'Read only · changes nothing'); $ui.bdRisk.Background = (& $brush '#D7F2DF') }
    }
    switch ($tool.runOn) {
        'dc'      { $ui.txtRunOn.Text = (T "רץ על: בקר הדומיין ($($Config.DomainController))" "Runs on: the domain controller ($($Config.DomainController))") }
        'local'   { $ui.txtRunOn.Text = (T 'רץ מ: המחשב הזה' 'Runs from: this computer') }
        'console' { $ui.txtRunOn.Text = (T 'רץ מ: המחשב הזה, בחלון נפרד להתחברות ל-Office 365' 'Runs from: this computer, in a separate window to sign in to Office 365') }
        default   { $ui.txtRunOn.Text = (T 'רץ על: היעד שנבחר למעלה' 'Runs on: the target chosen above') }
    }
    $ui.btnRun.IsEnabled = ($null -eq $script:Job)
}
function Find-Tool($id) { $Catalog.tools | Where-Object { $_.id -eq $id } | Select-Object -First 1 }

$ui.tvTools.Add_SelectedItemChanged({ $s = $ui.tvTools.SelectedItem; if ($s -and $s.Tag) { $t = Find-Tool $s.Tag; if ($t) { Select-Tool $t } } })
$ui.txtSearch.Add_TextChanged({ Show-ToolTree $ui.txtSearch.Text.Trim() })

# --- הרצה ---
function Invoke-SelectedTool($tool) {
    $title = $tool.title.$Lang
    if ($script:Job) { Show-Msg (T 'כלי אחר עדיין רץ. מחכים שיסתיים או לוחצים "עצור".' 'Another tool is still running. Wait for it to finish or press "Stop".') 'Warning'; return }
    $asked = "$($ui.cmbTarget.Text)".Trim()
    if ($asked -and -not (Test-TkTargetName $asked)) { Show-Msg (T 'שם היעד לא תקין. מותר שם מחשב או כתובת, בלי רווחים.' 'The target name is not valid. Use a computer name or address without spaces.') 'Warning'; return }
    $target = Get-TkTarget $Config $tool $asked
    if ($tool.runOn -eq 'dc' -and -not $target) { Show-Msg (T 'לא הוגדר בקר דומיין. מוסיפים אותו במסך ההגדרות של הממשק הראשי.' 'No domain controller is set. Add it in the settings screen of the main window.') 'Warning'; return }

    $p = @{}
    foreach ($par in @($tool.params)) {
        if (-not $par) { continue }
        $label = $par.label.$Lang
        if ($par.type -eq 'credential') {
            $c = Get-Credential -Message $label
            if (-not $c) { Add-UiLog ((T 'בוטל: ' 'Cancelled: ') + $title); return }
            $p[$par.name] = $c; continue
        }
        if ($par.type -eq 'yesno') {
            $a = Show-Msg $label 'Question' 'YesNoCancel'
            if ("$a" -eq 'Cancel') { Add-UiLog ((T 'בוטל: ' 'Cancelled: ') + $title); return }
            $p[$par.name] = $(if ("$a" -eq 'Yes') { 'yes' } else { 'no' }); continue
        }
        $v = "$([Microsoft.VisualBasic.Interaction]::InputBox($label, $title, "$($par.default)"))".Trim()
        if ($par.required -and -not $v) { Add-UiLog ((T 'בוטל: ' 'Cancelled: ') + $title); return }
        if ($v -and $par.type -eq 'number' -and $v -notmatch '\A\d{1,6}\z') { Show-Msg (T "צריך מספר שלם: $label" "A whole number is needed: $label") 'Warning'; return }
        $p[$par.name] = $v
    }
    $shown = Get-TkUserParam $tool $p
    Add-TkConfigParam -Config $Config -Tool $tool -Target $target -Requested $asked -Params $p -Lang $Lang

    if ($tool.risk -ne 'read') {
        $what = $tool.desc.$Lang; if ($tool.actions) { $what = $tool.actions.$Lang }
        $head = (T 'לבצע את הפעולה?' 'Run this action?')
        if ($tool.risk -eq 'sensitive') { $head = (T 'הכלי יציג מידע רגיש על המסך. כדאי לוודא שאף אחד לא רואה אותו.' 'The tool shows sensitive data on the screen. Make sure nobody else can see it.') }
        $msg = "$head`n`n" + (T 'כלי: ' 'Tool: ') + $title + "`n" + (T 'יעד: ' 'Target: ') + $target + "`n`n" + (T 'מה יקרה:' 'What will happen:') + "`n$what"
        if ($shown.Count) { $msg += "`n`n" + (@($shown.Keys | ForEach-Object { "$_ = $($shown[$_])" }) -join "`n") }
        if ("$(Show-Msg $msg 'Warning' 'YesNo')" -ne 'Yes') { Add-UiLog ((T 'בוטל: ' 'Cancelled: ') + $title); return }
    }

    try { $script:Job = Start-TkTool -Root $Root -DataRoot $DataRoot -Tool $tool -Target $target -Params $p -Credential $script:Cred }
    catch { Add-UiLog ((T 'שגיאה בהפעלה: ' 'Could not start: ') + $_.Exception.Message); return }
    $script:JobMeta = @{ Tool = $tool; Target = $target; Shown = $shown; Start = Get-Date }
    $ui.btnRun.IsEnabled = $false; $ui.btnStop.IsEnabled = $true; $ui.pbBusy.Visibility = 'Visible'
    Add-UiLog ((T 'התחלה: ' 'Started: ') + "$title → $target")
    $timer.Start()
}

function Complete-Run {
    $meta = $script:JobMeta
    $r = Receive-TkJob $script:Job; $script:Job = $null
    $t = ConvertTo-TkTable $r.output $Lang
    $script:Table = $t; $script:Errors = $r.errors
    $script:Status = Get-TkRunStatus -JobState $r.state -ErrorCount $r.errors.Count -Codes $t.codes -RowCount $t.data.Count
    $meta.Secret = $meta.Tool.risk -eq 'sensitive' -or $t.secretCols.Count -gt 0
    # DataTable מציג את כל העמודות, גם כשהן לא מופיעות בשורה הראשונה
    $dt = New-Object System.Data.DataTable
    foreach ($c in $t.columns) { $n = $c; $k = 2; while ($dt.Columns.Contains($n)) { $n = "$c ($k)"; $k++ }; [void]$dt.Columns.Add($n) }
    for ($i = 0; $i -lt $t.data.Count; $i++) {
        $row = $dt.NewRow()
        for ($c = 0; $c -lt $t.columns.Count; $c++) { $v = $t.data[$i][$c]; if ($c -eq $t.statusCol) { $v = Get-TkStatusLabel $v $Lang }; $row[$c] = "$v" }
        $dt.Rows.Add($row)
    }
    [void]$dt.Columns.Add('__class'); for ($i = 0; $i -lt $t.data.Count; $i++) { $dt.Rows[$i]['__class'] = Get-TkStatusClass $t.codes[$i] }
    $ui.dgResults.ItemsSource = $dt.DefaultView
    $has = $t.data.Count -gt 0
    $ui.btnHtml.IsEnabled = $has; $ui.btnCsv.IsEnabled = $has; $ui.btnCopy.IsEnabled = $has
    $ui.btnRun.IsEnabled = $true; $ui.btnStop.IsEnabled = $false; $ui.pbBusy.Visibility = 'Collapsed'
    foreach ($e in $r.errors) { Add-UiLog ((T 'שגיאה: ' 'Error: ') + $e) }
    if (($r.errors -join ' ') -match 'WinRM|WS-Management|cannot connect|לא ניתן להתחבר|Access is denied|הגישה נדחתה') { Add-UiLog (T '"בדוק חיבור" על היעד מראה מה חוסם.' '"Test connection" on the target shows what blocks it.') }
    $word = switch ($script:Status) { 'OK' { T 'הצליח' 'Succeeded' } 'PARTIAL' { T 'חלקי: חלק מהפעולה נכשל' 'Partial: some of it failed' } 'FAILED' { T 'נכשל' 'Failed' } default { T 'נעצר' 'Stopped' } }
    $done = "$($meta.Tool.title.$Lang) · $word · " + (T "$($t.data.Count) שורות" "$($t.data.Count) rows")
    Add-UiLog $done; $ui.txtStatus.Text = $done
    try {
        $saved = Save-TkAutoReport -DataRoot $DataRoot -ToolId $meta.Tool.id -Table $t -Status $script:Status -Errors $r.errors
        if ($saved) { Add-UiLog ((T 'נשמר: ' 'Saved: ') + $saved) }
        Write-TkLog -DataRoot $DataRoot -ToolId $meta.Tool.id -Target $meta.Target -UserParams $meta.Shown -Status $script:Status -Rows $t.data.Count -ErrorText ($r.errors -join ' ')
        Add-TkHistory -DataRoot $DataRoot -ToolId $meta.Tool.id -Target $meta.Target -UserParams $meta.Shown -Status $script:Status -Rows $t.data.Count
    } catch { Add-UiLog ((T 'הלוג לא נכתב: ' 'The log was not written: ') + $_.Exception.Message) }
    if ($meta.Secret) { $secretTimer.Stop(); $secretTimer.Start() }
}

function Clear-Result {
    $script:Table = $null; $ui.dgResults.ItemsSource = $null
    foreach ($b in 'btnHtml', 'btnCsv', 'btnCopy') { $ui[$b].IsEnabled = $false }
}
$secretTimer = New-Object System.Windows.Threading.DispatcherTimer
$secretTimer.Interval = [TimeSpan]::FromMinutes(5)
$secretTimer.Add_Tick({ $secretTimer.Stop(); if ($script:JobMeta.Secret -and -not $script:Job) { Clear-Result; Add-UiLog (T 'התוצאה הרגישה נמחקה מהמסך אחרי חמש דקות.' 'The sensitive result was cleared after five minutes.') } })

$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(500)
$timer.Add_Tick({
    if (-not $script:Job) { $timer.Stop(); return }
    if ("$($script:Job.State)" -in 'Running', 'NotStarted') {
        $sec = [int]((Get-Date) - $script:JobMeta.Start).TotalSeconds
        $ui.txtStatus.Text = "$($script:JobMeta.Tool.title.$Lang) → $($script:JobMeta.Target) ... " + (T "$sec שניות" "$sec seconds")
        return
    }
    $timer.Stop()
    try { Complete-Run } catch { Add-UiLog ((T 'שגיאה: ' 'Error: ') + $_.Exception.Message); $ui.btnRun.IsEnabled = $true; $ui.pbBusy.Visibility = 'Collapsed' }
})

# שמות עמודות עם סוגריים, נקודה או לוכסן שוברים את ה-Binding האוטומטי של WPF, ולכן מבריחים אותם עם ^
$ui.dgResults.Add_AutoGeneratingColumn({
    param($s, $e)
    $name = "$($e.PropertyName)"
    if ($name -eq '__class') { $e.Cancel = $true; return }
    if ($e.Column -is [System.Windows.Controls.DataGridBoundColumn]) { $e.Column.Binding = New-Object System.Windows.Data.Binding ('[' + ($name -replace '([\[\]\^,])', '^$1') + ']'); $e.Column.SortMemberPath = $name }
    $e.Column.Header = $name
    $e.Column.MaxWidth = 520
})
$ui.dgResults.Add_LoadingRow({
    param($s, $e)
    $hex = switch ("$($e.Row.Item['__class'])") { 'crit' { '#FDE8E8' } 'warn' { '#FFF4E0' } default { '#FFFFFF' } }
    $e.Row.Background = (& $brush $hex)
})

$ui.btnRun.Add_Click({ if ($script:Tool) { try { Invoke-SelectedTool $script:Tool } catch { Add-UiLog $_.Exception.Message } } })
$ui.btnStop.Add_Click({ if ($script:Job) { Stop-Job $script:Job; Add-UiLog (T 'נשלחה בקשת עצירה.' 'Stop requested.') } })
$ui.btnTest.Add_Click({ $t = Find-Tool 'net-winrm'; Select-Tool $t; try { Invoke-SelectedTool $t } catch { Add-UiLog $_.Exception.Message } })
$ui.btnRdp.Add_Click({ $t = "$($ui.cmbTarget.Text)".Trim(); if ((Test-TkTargetName $t) -and -not (Test-TkLocal $t)) { Start-Process mstsc.exe "/v:$t" } })
$ui.btnMgmt.Add_Click({ $t = "$($ui.cmbTarget.Text)".Trim(); if (Test-TkLocal $t) { Start-Process compmgmt.msc } elseif (Test-TkTargetName $t) { Start-Process compmgmt.msc "/computer=$t" } })
$ui.btnCred.Add_Click({
    $script:Cred = Get-Credential -Message (T 'משתמש להרצה מרחוק (למשל DOMAIN\user). ביטול = חזרה למשתמש הנוכחי.' 'User for remote runs (for example DOMAIN\user). Cancel = back to the current user.')
    $ui.txtCred.Text = $(if ($script:Cred) { $script:Cred.UserName } else { T 'משתמש נוכחי' 'Current user' })
})

function Export-Result([string]$kind) {
    if (-not $script:Table) { return }
    if ($script:JobMeta.Secret -and "$(Show-Msg (T 'התוצאה כוללת מידע רגיש (סיסמאות או מפתחות). לשמור אותה בקובץ על הדיסק?' 'The result has sensitive data (passwords or keys). Save it to a file on the disk?') 'Warning' 'YesNo')" -ne 'Yes') { return }
    $base = Join-Path (Get-TkFolder $DataRoot 'reports') ((Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + $script:JobMeta.Tool.id)
    if ($kind -eq 'csv') { $path = Export-TkCsv -Table $script:Table -Path "$base.csv" }
    else { $path = Export-TkHtml -Table $script:Table -Title "$($script:JobMeta.Tool.title.$Lang) · $($script:JobMeta.Target)" -Path "$base.html" -Status $script:Status -Errors $script:Errors }
    Add-UiLog ((T 'נשמר: ' 'Saved: ') + $path); Open-TkAsUser $path
}
$ui.btnHtml.Add_Click({ Export-Result 'html' })
$ui.btnCsv.Add_Click({ Export-Result 'csv' })
$ui.btnCopy.Add_Click({
    if (-not $script:Table) { return }
    $lines = @((@($script:Table.columns | ForEach-Object { Protect-TkCsvValue $_ }) -join "`t"))
    foreach ($r in ConvertTo-TkRow $script:Table) { $lines += (@($r.PSObject.Properties | ForEach-Object { Protect-TkCsvValue ("$($_.Value)" -replace '[\t\r\n]+', ' ') }) -join "`t") }
    [System.Windows.Clipboard]::SetText($lines -join "`r`n")
    Add-UiLog (T 'הועתק. אפשר להדביק באקסל או במייל.' 'Copied. You can paste it into Excel or an email.')
})
$ui.btnLogs.Add_Click({ Open-TkAsUser (Get-TkFolder $DataRoot 'reports') })
$win.Add_Closing({ if ($script:Job) { Stop-Job $script:Job -ErrorAction SilentlyContinue; Remove-Job $script:Job -Force -ErrorAction SilentlyContinue } })

Show-ToolTree ''
Add-UiLog (T "נטענו $(@($Catalog.tools).Count) כלים. נתונים: $DataRoot" "$(@($Catalog.tools).Count) tools loaded. Data: $DataRoot")
if ($ConfigState.state -ne 'ok') { Add-UiLog ((T 'ההגדרות לא מלאות. ממלאים אותן במסך ההגדרות של הממשק הראשי. ' 'The settings are not complete. Fill them in on the settings screen of the main window. ') + (@($ConfigState.problems | ForEach-Object { "$($_.field) $($_.code)" }) -join ', ')) }

if ($SelfTest) {
    foreach ($t in $Catalog.tools) { Select-Tool $t; if (-not $ui.txtToolTitle.Text -or -not $ui.txtToolDesc.Text) { throw "empty text: $($t.id)" } }
    Select-Tool (Find-Tool 'ws-disk'); $win.ShowInTaskbar = $false; $win.WindowStartupLocation = 'Manual'; $win.Left = -5000; $win.Show()
    Invoke-SelectedTool $script:Tool
    $end = (Get-Date).AddSeconds(40)
    while ($script:Job -and (Get-Date) -lt $end) { $win.Dispatcher.Invoke([action] {}, 'Background'); Start-Sleep -Milliseconds 100 }
    $win.Dispatcher.Invoke([action] {}, 'ApplicationIdle')
    $rt = New-Object System.Windows.Media.Imaging.RenderTargetBitmap ([int]$win.ActualWidth), ([int]$win.ActualHeight), 96, 96, ([System.Windows.Media.PixelFormats]::Pbgra32)
    $rt.Render($win); $enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder; $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($rt))
    $fs = [IO.File]::Create($SelfTest); $enc.Save($fs); $fs.Close(); $win.Close()
    "tools=$(@($Catalog.tools).Count) rows=$($script:Table.data.Count) columns=$($ui.dgResults.Columns.Count) status=$($script:Status)"
    exit 0
}
[void]$win.ShowDialog()
