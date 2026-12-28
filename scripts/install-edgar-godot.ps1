[CmdletBinding()]
param([string]$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path)
$ErrorActionPreference = "Stop"
$Repository = "https://github.com/RickyYCheng/Edgar.Godot.git"
$PinnedCommit = "beb000a71a36d2503ad9f950b445c03e97e7c073"
$PluginRelativePath = "addons/edgar.godot"
$ProjectFile = Join-Path $ProjectRoot "project.godot"
if (-not (Get-Command git -ErrorAction SilentlyContinue)) { throw "Git is required. Install Git for Windows, then retry." }
if (-not (Test-Path $ProjectFile)) { throw "project.godot was not found in $ProjectRoot" }
if (Test-Path (Join-Path $ProjectRoot $PluginRelativePath)) { throw "Destination $PluginRelativePath already exists. Nothing was overwritten." }
$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("emberwild-edgar-" + [guid]::NewGuid().ToString("N"))
try {
    New-Item -ItemType Directory -Path $tempRoot | Out-Null
    git clone --filter=blob:none --no-checkout $Repository $tempRoot
    if ($LASTEXITCODE -ne 0) { throw "Could not clone Edgar.Godot." }
    git -C $tempRoot fetch --depth 1 origin $PinnedCommit
    if ($LASTEXITCODE -ne 0) { throw "Could not fetch the pinned Edgar.Godot commit." }
    git -C $tempRoot sparse-checkout init --cone
    git -C $tempRoot sparse-checkout set addons/edgar.godot
    if ($LASTEXITCODE -ne 0) { throw "Could not select the add-on files." }
    git -C $tempRoot checkout --detach $PinnedCommit
    if ($LASTEXITCODE -ne 0) { throw "Could not check out the pinned commit." }
    $actualCommit = (git -C $tempRoot rev-parse HEAD).Trim()
    if ($LASTEXITCODE -ne 0 -or $actualCommit -ne $PinnedCommit) { throw "Edgar.Godot commit verification failed." }
    $source = Join-Path $tempRoot $PluginRelativePath
    if (-not (Test-Path (Join-Path $source "plugin.cfg"))) { throw "Pinned source has no plugin.cfg." }
    Copy-Item -Path $source -Destination (Join-Path $ProjectRoot $PluginRelativePath) -Recurse
    $projectText = Get-Content -LiteralPath $ProjectFile -Raw
    $pluginPath = "res://addons/edgar.godot/plugin.cfg"
    if ($projectText -match '(?m)^\[editor_plugins\]\s*$') {
        $sectionMatch = [regex]::Match($projectText, '(?ms)^\[editor_plugins\]\s*(.*?)(?=^\[|\z)')
        if ($sectionMatch.Success) {
            $section = $sectionMatch.Value
            if ($section -notmatch [regex]::Escape($pluginPath)) {
                $enabledMatch = [regex]::Match($section, '(?m)^enabled=PackedStringArray\((.*?)\)\s*$')
                if ($enabledMatch.Success) {
                    $existing = $enabledMatch.Groups[1].Value.Trim()
                    $replacement = if ([string]::IsNullOrWhiteSpace($existing)) { 'enabled=PackedStringArray("' + $pluginPath + '")' } else { 'enabled=PackedStringArray(' + $existing + ', "' + $pluginPath + '")' }
                    $section = $section.Substring(0, $enabledMatch.Index) + $replacement + $section.Substring($enabledMatch.Index + $enabledMatch.Length)
                    $projectText = $projectText.Substring(0, $sectionMatch.Index) + $section + $projectText.Substring($sectionMatch.Index + $sectionMatch.Length)
                } else {
                    $insertAt = $sectionMatch.Index + $sectionMatch.Length
                    $projectText = $projectText.Insert($insertAt, [Environment]::NewLine + 'enabled=PackedStringArray("' + $pluginPath + '")' + [Environment]::NewLine)
                }
            }
        }
    } else {
        $projectText = $projectText.TrimEnd() + [Environment]::NewLine + [Environment]::NewLine + '[editor_plugins]' + [Environment]::NewLine + 'enabled=PackedStringArray("' + $pluginPath + '")' + [Environment]::NewLine
    }
    Set-Content -LiteralPath $ProjectFile -Value $projectText -Encoding utf8
    Write-Host "Edgar.Godot installed and enabled (commit $PinnedCommit)." -ForegroundColor Green
    Write-Host "Open the project in Godot 4.8 and allow the editor to import the add-on."
    Write-Host "No gameplay scenes or scripts were changed."
} finally {
    if (Test-Path $tempRoot) { Remove-Item -LiteralPath $tempRoot -Recurse -Force }
}
