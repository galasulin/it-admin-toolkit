#Requires -Version 5.1
# PSScriptAnalyzer על כל הריפו. יוצא עם קוד 1 אם יש ממצא. הכללים הכבויים מנומקים ב-PSScriptAnalyzerSettings.psd1
param([string]$ModulePath = 'PSScriptAnalyzer')
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
Import-Module $ModulePath -ErrorAction Stop
$found = @()
foreach ($f in Get-ChildItem $repo -Recurse -Include *.ps1, *.psm1, *.psd1 -File | Where-Object { $_.FullName -notmatch '\\(node_modules|\.git)\\' }) {
    $r = @(Invoke-ScriptAnalyzer -Path $f.FullName -Settings (Join-Path $repo 'PSScriptAnalyzerSettings.psd1'))
    # ב-Pester משתנים מוגדרים בבלוק אחד ונקראים בבלוק אחר, ופונקציות עזר בבדיקות לא צריכות WhatIf
    if ($f.Name -like '*.Tests.ps1') { $r = @($r | Where-Object { $_.RuleName -notin 'PSUseDeclaredVarsMoreThanAssignments', 'PSUseShouldProcessForStateChangingFunctions' }) }
    $found += $r
}
$found | ForEach-Object { "$($_.Severity) $($_.RuleName) $($_.ScriptPath.Substring($repo.Length + 1)):$($_.Line) $($_.Message)" }
"$($found.Count) findings"
if ($found.Count) { exit 1 }
