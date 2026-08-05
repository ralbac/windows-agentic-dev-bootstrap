# Troubleshooting

## doctor says core FAIL after install

1. Close and reopen the terminal (PATH refresh).
2. Run `refreshenv` if you use Chocolatey in the same session.
3. Confirm the binary exists:

```powershell
Get-Command git, python, node, opencode | Format-Table Name, Source
```

## winget not found

Common on some Windows setups. This project prefers Chocolatey when winget is missing:

```powershell
# https://chocolatey.org/install
choco --version
```

## OpenCode installed but command not found

- Chocolatey shim: `C:\ProgramData\chocolatey\bin\opencode.exe`
- npm global: ensure npm global bin is on PATH

```powershell
npm config get prefix
```

## Python opens Microsoft Store

Disable the Windows App Execution Alias for `python.exe` / `python3.exe`, or install Python from python.org / Chocolatey and ensure that path wins.

## Docker installed but doctor fails

Docker Desktop may be installed while the daemon is stopped. Start Docker Desktop, then re-run `doctor.ps1`.

## Execution policy errors

Run with bypass for this repo only:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\doctor.ps1
```

Do not permanently weaken execution policy machine-wide unless you understand the tradeoff.

## MCP server fails to start

- Confirm Node/npm work: `node -v`, `npm -v`
- Start with filesystem server only
- Check the harness logs for missing env vars
- Never commit real tokens to JSON configs

## Script is not idempotent enough

`bootstrap.ps1` skips tools already on PATH. It does not downgrade or repair broken installs. For repairs, reinstall the specific package with your package manager.
