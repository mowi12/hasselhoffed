# hasselhoffed installer for Windows - the `irm ... | iex` entrypoint.
#
#   powershell -c "irm https://hasselhoffed.schuhzwerg.com/install.ps1 | iex"
#
# What it does, with NO admin rights:
#   1. Downloads the Hasselhoff image collection to %LOCALAPPDATA%\hoff\
#   2. Installs the hoff-wallpaper.ps1 apply script alongside it
#   3. Sets up persistence so a RANDOM Hoff is applied on every login:
#        - an HKCU\...\CurrentVersion\Run entry (no admin, no window flash)
#   4. Applies a wallpaper immediately, so the victim sees the Hoff right away.
#
# Set $env:HOFF_BASE_URL to install from another host (e.g. a local test server).

$ErrorActionPreference = 'Stop'

# Old Windows PowerShell 5.1 defaults to TLS 1.0, which GitHub Pages rejects.
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 }
catch { Write-Verbose "Could not force TLS 1.2: $($_.Exception.Message)" }

$BaseUrl   = if ($env:HOFF_BASE_URL) { $env:HOFF_BASE_URL.TrimEnd('/') } else { 'https://hasselhoffed.schuhzwerg.com' }
$ImageDir  = Join-Path $env:LOCALAPPDATA 'hoff'
$Apply     = Join-Path $ImageDir 'hoff-wallpaper.ps1'
$RunKey    = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$RunName   = 'Hoff'

function Write-HoffStatus([string]$Message) { Write-Host "[hoff] $Message" -ForegroundColor Yellow }

function Get-HoffFile([string]$Url, [string]$OutFile) {
    Invoke-WebRequest -Uri $Url -OutFile $OutFile -UseBasicParsing -Headers @{ 'User-Agent' = 'hoff-setup/1.0' }
}

New-Item -ItemType Directory -Force -Path $ImageDir | Out-Null

# --- 1. images ---------------------------------------------------------------
Write-HoffStatus "Fetching Hasselhoff collection from $BaseUrl ..."
$manifestUrl = "$BaseUrl/images/manifest.txt"
try {
    $manifest = (Invoke-WebRequest -Uri $manifestUrl -UseBasicParsing -Headers @{ 'User-Agent' = 'hoff-setup/1.0' }).Content
} catch {
    Write-Error "Could not fetch image manifest from $manifestUrl"
    exit 1
}

$count = 0
foreach ($line in ($manifest -split "`r?`n")) {
    $name = $line.Trim()
    if ($name -eq '' -or $name.StartsWith('#')) { continue }
    try {
        Get-HoffFile "$BaseUrl/images/$name" (Join-Path $ImageDir $name)
        $count++
    } catch {
        Write-HoffStatus "warning: failed to fetch $name (skipping)"
    }
}

if ($count -eq 0) {
    Write-Error "No images downloaded. Aborting."
    exit 1
}
Write-HoffStatus "Downloaded $count image(s) to $ImageDir"

# --- 2. apply script ---------------------------------------------------------
Write-HoffStatus "Installing apply script to $Apply"
try {
    Get-HoffFile "$BaseUrl/hoff-wallpaper.ps1" $Apply
} catch {
    Write-Error "Could not fetch hoff-wallpaper.ps1 from $BaseUrl/hoff-wallpaper.ps1"
    exit 1
}

# --- 3. login persistence (HKCU Run) -----------------------------------------
# conhost --headless keeps the console window from flashing at login on
# Windows 10 21H2+ and Windows 11. -ExecutionPolicy Bypass runs the script
# without changing the machine's policy.
Write-HoffStatus "Installing login entry at $RunKey\$RunName"
$cmd = "conhost.exe --headless powershell.exe -NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$Apply`""
New-Item -Path $RunKey -Force | Out-Null
Set-ItemProperty -Path $RunKey -Name $RunName -Value $cmd

# --- 4. apply now ------------------------------------------------------------
# Best effort: setting the wallpaper live needs an interactive desktop session,
# which a headless/first-login context may not have. A non-zero result here is
# fine -- the login entry will apply it next time -- so we must not let it leak
# out as the installer's own exit code.
Write-HoffStatus "Applying a Hoff right now ..."
try {
    $env:HOFF_IMAGE_DIR = $ImageDir
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $Apply
    if ($LASTEXITCODE -ne 0) {
        Write-HoffStatus "(could not set it live now; it will apply on next login)"
    }
} catch {
    Write-HoffStatus "(could not set it live now; it will apply on next login)"
}

Write-HoffStatus "Done. The Hoff is watching. He returns on every login."
# Installation itself succeeded. Clear any non-zero code left by the best-effort
# apply so callers (CI, a pipeline) do not read it as the installer failing.
# Note: no `exit` here -- this script is meant to be run via `irm ... | iex`,
# where `exit` would close the caller's whole PowerShell session.
$LASTEXITCODE = 0
