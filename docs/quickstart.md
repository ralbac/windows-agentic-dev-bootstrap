# Quickstart

## Prerequisites

- Windows 10/11
- PowerShell 5.1+ (built-in)
- Ability to install software (Chocolatey recommended; winget works too)

## 1. Clone

```powershell
git clone https://github.com/ralbac/windows-agentic-dev-bootstrap.git
cd windows-agentic-dev-bootstrap
```

## 2. Diagnose current machine

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\doctor.ps1
```

Optional JSON report:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\doctor.ps1 -Json
```

## 3. Bootstrap core tools

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\bootstrap.ps1 -Core -ConfigureExamples
```

What `-Core` aims to provide:

| Tool | Why |
|------|-----|
| Git | version control |
| Python 3.x | scripts / research tooling |
| Node.js + npm | MCP servers, JS tooling |
| OpenCode | local agent harness |

## 4. Optional tools

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\bootstrap.ps1 -Optional
```

Optional: Docker Desktop, yt-dlp.

## 5. Scaffold a minimal project

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\bootstrap.ps1 -ScaffoldProject "D:\LOCAL\PERSONAL\my-agent-project"
```

## 6. Configure MCP (manual on purpose)

1. Open `configs/mcp.example.json`
2. Copy into your harness config (OpenCode / Codex / other)
3. Enable only the servers you need
4. Put secrets in environment variables, never in git

## Safety

- This repo never asks for API keys in scripts.
- `bootstrap.ps1` does not write credentials.
- Treat `local-config/` and any `.env` as private.
