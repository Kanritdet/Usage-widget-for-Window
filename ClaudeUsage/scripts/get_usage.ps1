<#
    get_usage.ps1
    Reads Claude Code's OAuth credentials, refreshes the access token if it's
    about to expire, calls the /api/oauth/usage endpoint, and writes a single
    pipe-delimited status line to ..\data\status.txt for the Rainmeter skin
    to read.

    Output format (one line):
    SESSION_PCT|SESSION_RESET|WEEKLY_PCT|WEEKLY_RESET|PLAN_LABEL|STATUS

    STATUS is "ok" on success, or an error code such as:
      no_credentials | refresh_failed | auth_error | rate_limited | unknown_error
#>

$ErrorActionPreference = "Stop"

$dataDir    = Join-Path $PSScriptRoot "..\data"
$statusPath = Join-Path $dataDir "status.txt"

if (-not (Test-Path $dataDir)) {
    New-Item -ItemType Directory -Path $dataDir -Force | Out-Null
}

function Write-Status($line) {
    Set-Content -Path $statusPath -Value $line -Encoding UTF8 -NoNewline
}

function Format-Reset($iso) {
    if (-not $iso) { return "--" }
    try {
        $dt   = [DateTimeOffset]::Parse($iso).ToLocalTime()
        $span = $dt - (Get-Date)
        if ($span.TotalSeconds -lt 0) { return "now" }
        if ($span.TotalHours -lt 24) {
            return "{0}h {1}m" -f [int]$span.TotalHours, $span.Minutes
        } else {
            return $dt.ToString("ddd HH:mm")
        }
    } catch {
        return "--"
    }
}

$ClientId = "9d1c250a-e61b-44d9-88ed-5944d1962f5e"

# Common locations for Claude Code's stored credentials on Windows.
$candidatePaths = @(
    (Join-Path $env:USERPROFILE ".claude\.credentials.json"),
    (Join-Path $env:USERPROFILE ".claude.json")
)
$credPath = $candidatePaths | Where-Object { Test-Path $_ } | Select-Object -First 1

if (-not $credPath) {
    Write-Status "0|--|0|--|--|no_credentials|0|0"
    exit
}

try {
    $raw  = Get-Content $credPath -Raw
    $json = $raw | ConvertFrom-Json
    $oauth = $json.claudeAiOauth
    if (-not $oauth) { $oauth = $json }  # fallback if file stores oauth fields at top level

    $accessToken  = $oauth.accessToken
    $refreshToken = $oauth.refreshToken
    $expiresAt    = [int64]$oauth.expiresAt
    $subType      = $oauth.subscriptionType
    $tier         = $oauth.rateLimitTier
} catch {
    Write-Status "0|--|0|--|--|no_credentials|0|0"
    exit
}

$nowMs = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()

if (($expiresAt - $nowMs) -lt 300000) {
    try {
        $body = @{
            grant_type    = "refresh_token"
            refresh_token = $refreshToken
            client_id     = $ClientId
        } | ConvertTo-Json

        $resp = Invoke-RestMethod -Uri "https://platform.claude.com/v1/oauth/token" `
            -Method Post -Body $body -ContentType "application/json"

        $accessToken  = $resp.access_token
        $refreshToken = $resp.refresh_token
        $newExpiresAt = $nowMs + ([int64]$resp.expires_in * 1000)

        $oauth.accessToken  = $accessToken
        $oauth.refreshToken = $refreshToken
        $oauth.expiresAt    = $newExpiresAt

        if ($json.claudeAiOauth) {
            $json.claudeAiOauth = $oauth
        } else {
            $json = $oauth
        }

        ($json | ConvertTo-Json -Depth 10) | Set-Content -Path $credPath -Encoding UTF8
    } catch {
        # Refresh failed - fall through and try the old token anyway;
        # if it's truly dead the usage call below will report auth_error.
    }
}

try {
    $headers = @{ Authorization = "Bearer $accessToken" }
    $usage = Invoke-RestMethod -Uri "https://api.anthropic.com/api/oauth/usage" `
        -Headers $headers -Method Get
} catch {
    $status = "unknown_error"
    try {
        $code = $_.Exception.Response.StatusCode.value__
        if ($code -eq 429) { $status = "rate_limited" }
        elseif ($code -eq 401 -or $code -eq 403) { $status = "auth_error" }
    } catch {}
    Write-Status "0|--|0|--|--|$status|0|0"
    exit
}

# Must match (CardW - 32) in ClaudeUsage.ini. Precomputing the bar's fill
# width here (instead of letting Rainmeter do the math) avoids a Rainmeter
# quirk where its own percentage->width scaling behaved unreliably near 100%.
$BarTrackPx = 228

$sessionPct    = [math]::Round([double]$usage.five_hour.utilization)
$sessionReset  = Format-Reset $usage.five_hour.resets_at
$weeklyPct     = [math]::Round([double]$usage.seven_day.utilization)
$weeklyReset   = Format-Reset $usage.seven_day.resets_at

$sessionBarPx = [math]::Round($BarTrackPx * $sessionPct / 100)
$weeklyBarPx  = [math]::Round($BarTrackPx * $weeklyPct / 100)

$planLabel = switch ($tier) {
    "default_claude_max_20x" { "Max 20x" }
    "default_claude_max_5x"  { "Max 5x" }
    "default_claude_pro"     { "Pro" }
    default {
        if ($subType) { $subType } else { "Claude" }
    }
}

Write-Status "$sessionPct|$sessionReset|$weeklyPct|$weeklyReset|$planLabel|ok|$sessionBarPx|$weeklyBarPx"
