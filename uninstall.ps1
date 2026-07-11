<#
    uninstall.ps1
    Removes the Claude Usage Rainmeter widget for the current Windows user.
#>

$ErrorActionPreference = "Continue"

function Write-Info($msg) { Write-Host $msg -ForegroundColor Cyan }
function Write-Ok($msg)   { Write-Host $msg -ForegroundColor Green }

Write-Info "Claude Usage widget uninstaller"
Write-Info "--------------------------------"

$rainmeterExe = @(
    (Join-Path $Env:ProgramFiles "Rainmeter\Rainmeter.exe"),
    (Join-Path ${Env:ProgramFiles(x86)} "Rainmeter\Rainmeter.exe")
) | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1

if ($rainmeterExe) {
    & $rainmeterExe '[!DeactivateConfig "ClaudeUsage" "ClaudeUsage.ini"]' | Out-Null
    Write-Ok "Unloaded the skin from Rainmeter."
}

$destDir = Join-Path $env:USERPROFILE "Documents\Rainmeter\Skins\ClaudeUsage"

if (Test-Path $destDir) {
    Remove-Item $destDir -Recurse -Force
    Write-Ok "Removed $destDir"
} else {
    Write-Host "ClaudeUsage skin folder was not found - nothing to remove." -ForegroundColor Gray
}

Read-Host "Press Enter to close"
