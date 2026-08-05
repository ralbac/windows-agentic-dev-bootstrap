# windows-agentic-dev-bootstrap

[![Doctor Smoke](https://github.com/ralbac/windows-agentic-dev-bootstrap/actions/workflows/doctor-smoke.yml/badge.svg)](https://github.com/ralbac/windows-agentic-dev-bootstrap/actions/workflows/doctor-smoke.yml)

Bootstrap and verify a **Windows** toolchain for local agentic development (OpenCode-first, Codex-friendly).

This is a practical kit, not a multi-agent framework.

![Doctor output](docs/screenshots/doctor-output.png)

## Why it exists

Setting up agent tooling on Windows is tedious and easy to get half-wrong:

- package manager differences (`choco` vs `winget`)
- PATH not refreshed after installs
- Python App Execution Aliases
- MCP configs copied with secrets
- no single “is my machine ready?” check

This repo gives you:

1. `doctor.ps1` — diagnose core/optional tools  
2. `bootstrap.ps1` — install/verify the core stack  
3. example MCP + env templates **without secrets**  
4. a minimal project skeleton for agent workspaces  

## Quick start

```powershell
git clone https://github.com/ralbac/windows-agentic-dev-bootstrap.git
cd windows-agentic-dev-bootstrap

# See what is missing
powershell -NoProfile -ExecutionPolicy Bypass -File .\doctor.ps1

# Install/verify core tools + example configs
powershell -NoProfile -ExecutionPolicy Bypass -File .\bootstrap.ps1 -Core -ConfigureExamples
```

More detail: [docs/quickstart.md](docs/quickstart.md)

## What gets checked

### Core

| Check | Purpose |
|-------|---------|
| git | source control |
| python | scripts / automation |
| node + npm | MCP servers and JS tooling |
| opencode | local coding-agent harness |

### Optional

| Check | Purpose |
|-------|---------|
| choco / winget | package managers |
| docker | containers |
| yt-dlp | media/transcript workflows |
| codex CLI + config dirs | alternate harness presence |

## Design rules

- **Local-first**: useful on one machine before it is fancy.
- **No secrets in git**: examples only; real keys stay in env vars.
- **Idempotent-ish installs**: skip tools already on PATH.
- **Honest package-manager fallback**: Chocolatey preferred when winget is missing.
- **Small surface area**: bootstrap + doctor + docs. No framework.

## Layout

```text
.
├── bootstrap.ps1
├── doctor.ps1
├── configs/
│   ├── env.example
│   └── mcp.example.json
├── docs/
│   ├── quickstart.md
│   └── troubleshooting.md
└── templates/
    └── minimal-project/
```

## Scaffold a project

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\bootstrap.ps1 `
  -ScaffoldProject "D:\path\to\my-agent-project"
```

## Safety

- Scripts never request or embed API tokens.
- Do not commit `.env`, `auth.json`, or harness credential files.
- Review MCP configs before enabling network-capable servers.

## Troubleshooting

See [docs/troubleshooting.md](docs/troubleshooting.md)

## License

MIT — see [LICENSE](LICENSE)

## Status

v0.1 — usable personal kit published as a clean public starting point.
