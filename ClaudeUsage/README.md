# ClaudeUsage (Rainmeter skin)

This folder is the actual Rainmeter skin. See the [repository README](../README.md)
for install instructions, troubleshooting, and customization.

| File | Purpose |
|---|---|
| `ClaudeUsage.ini` | The Rainmeter skin — measures, parsing, and meters (card UI). |
| `scripts\get_usage.ps1` | Reads Claude Code's OAuth token, refreshes it if needed, calls the usage API, writes `data\status.txt`. |
| `data\status.txt` | Generated at runtime. Not committed to git. |
