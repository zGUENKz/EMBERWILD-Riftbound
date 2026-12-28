$ErrorActionPreference = "Stop"

# Installs the pinned Godot AI editor add-on into this project.
# The release archive is verified before any project files are changed.
$Version = "4.6.7"
$ReleaseUrl = "https://github.com/hi-godot/godot-ai/releases/download/v$Version/godot-ai-v4-plugin.zip"
$ExpectedSha256 = "dcaa56a937dc05c0aae716c570ab44888bb5983dbd465f3474fe0da4738ff9cc"

$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$ProjectFile = Join-Path $ProjectRoot "project.godot"
$Target = Join-Path $ProjectRoot "addons/godot_ai"

if (-not (Test-Path $ProjectFile -PathType Leaf)) {
    throw "project.godot was not found. Run this script from the checked-out EMBERWILD-Riftbound repository."
}
if (Test-Path $Target) {
    throw "The target '$Target' already exists. Back it up or remove it before installing this pinned version."
}

$TempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("emberwild-godot-ai-" + [guid]::NewGuid().ToString("N"))
$Archive = Join-Path $TempRoot "godot-ai-v4-plugin.zip"
$ExtractRoot = Join-Path $TempRoot "extracted"

try {
    New-Item -ItemType Directory -Path $ExtractRoot -Force | Out-Null
    Write-Host "Downloading Godot AI v$Version..."
    Invoke-WebRequest -Uri $ReleaseUrl -OutFile $Archive

    $ActualSha256 = (Get-FileHash -Path $Archive -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($ActualSha256 -ne $ExpectedSha256) {
        throw "Godot AI archive checksum mismatch. Expected $ExpectedSha256; got $ActualSha256. Nothing was installed."
    }

    Expand-Archive -LiteralPath $Archive -DestinationPath $ExtractRoot -Force
    $PluginConfig = Get-ChildItem -Path $ExtractRoot -Filter "plugin.cfg" -File -Recurse |
        Where-Object { $_.Directory.Name -eq "godot_ai" } |
        Select-Object -First 1

    if ($null -eq $PluginConfig) {
        throw "The verified release archive did not contain addons/godot_ai/plugin.cfg."
    }

    $ConfigText = Get-Content -LiteralPath $PluginConfig.FullName -Raw
    if ($ConfigText -notmatch '(?m)^version="4\.6\.7"$') {
        throw "The extracted add-on version does not match the pinned v$Version release."
    }

    New-Item -ItemType Directory -Path $Target -Force | Out-Null
    Copy-Item -Path (Join-Path $PluginConfig.Directory.FullName "*") -Destination $Target -Recurse -Force
    Write-Host "Installed Godot AI v$Version to addons/godot_ai."
    Write-Host ""
    Write-Host "Next steps:"
    Write-Host "  1. Open this project in Godot 4.8."
    Write-Host "  2. Open Project > Project Settings > Plugins and enable Godot AI."
    Write-Host "  3. Install uv (https://docs.astral.sh/uv/getting-started/installation/) if it is not already installed."
    Write-Host "  4. In Project > Project Settings > Plugins, enable ChatGPT Web Tunnel for Godot AI after Godot AI is enabled."
    Write-Host "  5. For the Codex workflow, open the Godot AI dock > Clients & Tools > choose Codex > Configure."
}
finally {
    if (Test-Path $TempRoot) {
        Remove-Item -LiteralPath $TempRoot -Recurse -Force
    }
}
