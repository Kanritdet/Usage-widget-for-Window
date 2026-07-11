# Claude Usage — Desktop Widget for Windows (Rainmeter)

A small desktop card that shows your **Claude plan usage** — current session (5h)
and weekly limits — updating automatically every 5 minutes. Built for
[Rainmeter](https://www.rainmeter.net/).

It works by reading the OAuth token that [Claude Code](https://claude.com/claude-code)
stores locally on your machine and polling the same `/api/oauth/usage` endpoint
that the `claude /usage` command uses.

> This is a Windows/Rainmeter port of
> [PanithanNanti/claude-usage-widget](https://github.com/PanithanNanti/claude-usage-widget),
> a macOS/Übersicht widget that does the same thing by reading the token from
> the macOS Keychain. Übersicht doesn't run on Windows, so this rebuilds the
> same idea for Rainmeter, reading the token from Claude Code's local
> credentials file instead.

## Screenshot

A rounded dark card with two progress bars — Session (5h) and Weekly (all
models) — each showing a percentage, and the time until each one resets.
Bars turn yellow at ≥80% used and red at ≥95%.

## Requirements

- Windows 10/11
- [Rainmeter](https://www.rainmeter.net/)
- [Claude Code CLI](https://claude.com/claude-code), installed and logged in
  (run `claude` once in a terminal — the widget reads the credentials file
  this creates)

## Install

1. Download or clone this repository.
2. Double-click **`install.bat`**.
   - It checks that Rainmeter is installed, copies the `ClaudeUsage` skin
     into your Rainmeter Skins folder, and loads it.
3. The card appears in the top-right of your desktop within a few seconds.
   Drag it anywhere you like — Rainmeter remembers the position.

If you'd rather install by hand: copy the `ClaudeUsage` folder into
`%USERPROFILE%\Documents\Rainmeter\Skins\`, then load it from the Rainmeter
tray icon → **Manage** → double-click `ClaudeUsage.ini`.

## Uninstall

Double-click **`uninstall.bat`**, or delete
`%USERPROFILE%\Documents\Rainmeter\Skins\ClaudeUsage` yourself.

## How it works

- `ClaudeUsage\scripts\get_usage.ps1` looks for Claude Code's saved OAuth
  credentials at `%USERPROFILE%\.claude\.credentials.json` (falling back to
  `%USERPROFILE%\.claude.json`).
- If the access token is close to expiring, the script refreshes it using
  the refresh token and writes the new token back — the same behavior as the
  CLI itself.
- It calls `GET https://api.anthropic.com/api/oauth/usage` with the access
  token and writes one status line to `ClaudeUsage\data\status.txt`.
- The Rainmeter skin (`ClaudeUsage.ini`) reads that file every 5 minutes and
  draws the two progress bars, reset countdowns, and your plan label.

## If the numbers look wrong

The most common cause is that Claude Code's CLI is logged into a **different
Anthropic account** than the one you use day-to-day (e.g. a work/org login vs
a personal one). Plan usage is per-account, so the widget will show whichever
account `claude` is currently logged into.

Check with:

```powershell
claude
```

The welcome screen shows which account you're logged in as. If it's the
wrong one:

```powershell
claude logout
claude
```

...then log in with the correct account and reload the skin (right-click the
widget → **Rainmeter** → **Unload skin**, then load it again from **Manage**).

## Troubleshooting

| Symptom | Fix |
|---|---|
| `status.txt` says `no_credentials` | Run `claude` once in a terminal to log in. If Claude Code stores credentials somewhere other than `%USERPROFILE%\.claude\.credentials.json` on your setup, add that path to `$candidatePaths` at the top of `get_usage.ps1`. |
| `status.txt` says `auth_error` | Your token is dead — run `claude` to log in again. |
| `status.txt` says `rate_limited` | Temporary — it'll succeed on the next 5-minute poll. |
| Numbers don't match the Claude app | See "If the numbers look wrong" above — almost always a different logged-in account. |
| Card doesn't appear | Rainmeter tray icon → **Refresh all skins**, and confirm **Manage → ClaudeUsage** shows it loaded. |
| Values never update | Right-click the skin → **Edit skin**, check the Rainmeter log (tray icon → **Show log**) for errors. |

Test the script on its own, which is easier to debug than the widget:

```powershell
cd ClaudeUsage\scripts
powershell -ExecutionPolicy Bypass -File .\get_usage.ps1
type ..\data\status.txt
```

## Customizing

- **Refresh frequency**: `Update=300000` at the top of `ClaudeUsage.ini` (milliseconds).
- **Position/size**: `CardW` / `CardH` in `[Variables]`, or just drag the card.
- **Colors/thresholds**: `BarColorOk` / `BarColorWarn` / `BarColorCrit` and the
  `IfAboveValue` thresholds on `MeasureSessionPct` / `MeasureWeeklyPct`.
- **Plan label mapping**: the `switch` block near the bottom of `get_usage.ps1`.

## License

MIT — see [LICENSE](LICENSE). Free to use, modify, and share.
