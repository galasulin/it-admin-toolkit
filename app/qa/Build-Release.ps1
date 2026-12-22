#Requires -Version 5.1
# בונה ZIP נקי ו-SHA-256 מתוך הקבצים שב-git בלבד, כך שהגדרות, לוגים, דוחות ו-node_modules לא יכולים להיכנס
param([Parameter(Mandatory = $true)][string]$OutDir)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$version = (Get-Content (Join-Path $repo 'app\VERSION') -Raw).Trim()
$name = "IT-Toolkit-$version"
$stage = Join-Path ([IO.Path]::GetTempPath()) ('tk-rel-' + [guid]::NewGuid().ToString('N')); $top = Join-Path $stage $name
New-Item -ItemType Directory -Path $OutDir, $top -Force | Out-Null
$OutDir = (Resolve-Path $OutDir).ProviderPath
try {
    $files = & git -C $repo ls-files
    if ($LASTEXITCODE -ne 0) { throw 'git ls-files failed' }
    foreach ($f in $files) {
        $to = switch -Regex ($f) {
            '^app/(ui-src|tests|qa)/|/\.gitignore$' { $null; break }
            '^app/(.+)$' { $Matches[1]; break }
            '^(ad|endpoint|m365|network|outlook|sql|windows-update)/' { "scripts/$f"; break }
            '^(LICENSE|THIRD-PARTY-NOTICES\.txt|CHANGELOG\.md|SECURITY\.md)$' { $f; break }
            default { $null }
        }
        if (-not $to) { continue }
        $dst = Join-Path $top ($to -replace '/', '\')
        New-Item -ItemType Directory -Path (Split-Path $dst) -Force | Out-Null
        Copy-Item -LiteralPath (Join-Path $repo $f) $dst
    }
    $bad = @(Get-ChildItem $top -Recurse -File | Where-Object { $_.Name -in 'config.json', 'config.previous.json', 'prefs.json', 'installed.json' -or $_.Extension -in '.log', '.jsonl', '.csv' -or $_.FullName -match 'node_modules' })
    if ($bad.Count) { throw "Not allowed in a release: $($bad[0].FullName)" }
    $zip = Join-Path $OutDir "$name.zip"
    if (Test-Path $zip) { Remove-Item $zip }
    # Compress-Archive ב-PowerShell 5.1 כותב לוכסנים הפוכים; כאן השמות נכתבים לפי התקן
    Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
    $z = [IO.Compression.ZipFile]::Open($zip, 'Create')
    try { foreach ($f in Get-ChildItem $stage -Recurse -File | Sort-Object FullName) { [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($z, $f.FullName, ($f.FullName.Substring($stage.Length + 1) -replace '\\', '/'), 'Optimal') } } finally { $z.Dispose() }
    $hash = (Get-FileHash $zip -Algorithm SHA256).Hash.ToLower()
    [IO.File]::WriteAllText("$zip.sha256", "$hash  $name.zip`n")
    "$zip`n$hash`n$(@(Get-ChildItem $top -Recurse -File).Count) files, $([math]::Round((Get-Item $zip).Length / 1MB, 2)) MB"
} finally { Remove-Item $stage -Recurse -Force -ErrorAction SilentlyContinue }
