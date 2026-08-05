# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.0] - 2026-08-05

### Added

- `bootstrap.ps1` — install core/optional Windows tools with choco → winget → manual hint fallback; idempotent
- `doctor.ps1` — diagnostic with core/optional tiers, JSON output flag, distinct exit codes (0 ok / 1 core fail / 2 optional fail)
- `configs/env.example` — env-var references for downstream secrets
- `configs/mcp.example.json` — portable MCP config for OpenCode and Codex (env-var refs)
- `docs/quickstart.md` and `docs/troubleshooting.md` — usage and recovery guides
- `templates/minimal-project/` — skeleton with `AGENTS.md` and `.env.example`
- GitHub Actions smoke test (`.github/workflows/doctor-smoke.yml`) running `doctor.ps1 -Json` on `windows-latest` and uploading the report as an artifact
- `LICENSE` (MIT)

### Notes

- Doctor exit 1 on a clean runner is expected (e.g. `opencode` is CORE and not preinstalled on `windows-latest`); the workflow uses `continue-on-error` so the smoke badge is honest about what it asserts.
- `.atl/` (local skill-registry cache) is gitignored to prevent accidental commits in this public repo.
