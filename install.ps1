<#
    install.ps1
    Installs the Claude Usage Rainmeter widget for the current Windows user.
    - Verifies Rainmeter is installed
    - Copies the ClaudeUsage skin into the Rainmeter Skins folder
    - Refreshes Rainmeter and loads the skin
#>

$ErrorActionPreference = "Stop"

function Write-Info($msg)  { Write-Host $msg -ForegroundColor Cyan }
function Write-Ok($msg)    { Write-Host $msg -ForegroundColor Green }
function Write-Warn($msg)  { Write-Host $msg -ForegroundColor Yellow }

Write-Info "Claude Usage widget installer"
Write-Info "------------------------------"

# 1. Locate Rainmeter
$rainmeterExe = @(
    (Join-Path $Env:ProgramFiles "Rainmeter\Rainmeter.exe"),
    (Join-Path ${Env:ProgramFiles(x86)} "Rainmeter\Rainmeter.exe")
) | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1

if (-not $rainmeterExe) {
    Write-Warn "Rainmeter wasn't found on this PC."
    Write-Warn "Install it from https://www.rainmeter.net/ and then run this installer again."
    Read-Host "Press Enter to exit"
    exit 1
}
Write-Ok "Found Rainmeter: $rainmeterExe"

# 2. Check for Claude Code login (informational only - not required to install)
$credCandidates = @(
    (Join-Path $env:USERPROFILE ".claude\.credentials.json"),
    (Join-Path $env:USERPROFILE ".claude.json")
)
if (-not ($credCandidates | Where-Object { Test-Path $_ })) {
    Write-Warn "Claude Code credentials were not found."
    Write-Warn "Install Claude Code (https://claude.com/claude-code) and run 'claude' once to log in."
    Write-Warn "The widget will show an error until you've logged in, but installation will continue."
}

# 3. Copy the skin into the Rainmeter Skins folder
$skinsRoot = Join-Path $env:USERPROFILE "Documents\Rainmeter\Skins"
$sourceDir = Join-Path $PSScriptRoot "ClaudeUsage"
$destDir   = Join-Path $skinsRoot "ClaudeUsage"

if (-not (Test-Path $sourceDir)) {
    Write-Host "Could not find the ClaudeUsage folder next to this installer." -ForegroundColor Red
    Read-Host "Press Enter to exit"
    exit 1
}

if (-not (Test-Path $skinsRoot)) {
    New-Item -ItemType Directory -Path $skinsRoot -Force | Out-Null
}

if (Test-Path $destDir) {
    Write-Info "Existing ClaudeUsage skin found, updating it..."
    Remove-Item $destDir -Recurse -Force
}

Copy-Item $sourceDir $destDir -Recurse
New-Item -ItemType Directory -Path (Join-Path $destDir "data") -Force | Out-Null

Write-Ok "Installed skin to: $destDir"

# 4. Refresh Rainmeter and load the skin
& $rainmeterExe '[!RefreshApp]' | Out-Null
Start-Sleep -Seconds 1
& $rainmeterExe '[!ActivateConfig "ClaudeUsage" "ClaudeUsage.ini"]' | Out-Null

Write-Ok ""
Write-Ok "Done! The Claude Usage card should appear on your desktop in a few seconds."
Write-Host "If it doesn't show up: right-click the Rainmeter tray icon -> Manage -> ClaudeUsage -> double-click ClaudeUsage.ini" -ForegroundColor Gray
Read-Host "Press Enter to close"
