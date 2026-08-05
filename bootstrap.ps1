<#
.SYNOPSIS
  Bootstrap a Windows toolchain for local agentic development.

.DESCRIPTION
  Installs or verifies tools used with OpenCode/Codex-style workflows.
  Prefers Chocolatey when available (common on locked-down/dev Windows boxes
  where winget is missing). Falls back to winget, then prints manual steps.

  This script never writes API keys or tokens.

.PARAMETER Core
  Install/verify: git, python, node, opencode

.PARAMETER Optional
  Install/verify optional tools: docker, yt-dlp

.PARAMETER All
  Core + optional

.PARAMETER ConfigureExamples
  Copy example env + MCP configs into .\local-config\ (gitignored pattern via .env)

.PARAMETER ScaffoldProject
  Path where a minimal project skeleton will be created

.PARAMETER WhatIf
  Show actions without executing installs
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [switch]$Core,
    [switch]$Optional,
    [switch]$All,
    [switch]$ConfigureExamples,
    [string]$ScaffoldProject = ''
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if (-not $Core -and -not $Optional -and -not $All -and -not $ConfigureExamples -and -not $ScaffoldProject) {
    $Core = $true
    $ConfigureExamples = $true
}

if ($All) {
    $Core = $true
    $Optional = $true
    $ConfigureExamples = $true
}

$RepoRoot = Split-Path -Parent $MyInvocation.MyCommand.Path

function Write-Step([string]$Message) {
    Write-Host ""
    Write-Host "==> $Message" -ForegroundColor Cyan
}

function Test-HasCommand([string]$Name) {
    return $null -ne (Get-Command $Name -ErrorAction SilentlyContinue)
}

function Get-PackageManager {
    if (Test-HasCommand 'choco') { return 'choco' }
    if (Test-HasCommand 'winget') { return 'winget' }
    return 'none'
}

function Install-WithChoco {
    param([string]$Package, [string]$DisplayName)
    if (Test-HasCommand $DisplayName) {
        Write-Host "  skip: $DisplayName already on PATH" -ForegroundColor DarkGray
        return
    }
    if ($PSCmdlet.ShouldProcess($Package, 'choco install')) {
        choco install $Package -y --no-progress
    }
}

function Install-WithWinget {
    param([string]$PackageId, [string]$DisplayName)
    if (Test-HasCommand $DisplayName) {
        Write-Host "  skip: $DisplayName already on PATH" -ForegroundColor DarkGray
        return
    }
    if ($PSCmdlet.ShouldProcess($PackageId, 'winget install')) {
        winget install --id $PackageId -e --accept-source-agreements --accept-package-agreements
    }
}

function Install-Tool {
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)][string]$CommandName,
        [string]$ChocoPackage,
        [string]$WingetId,
        [string]$ManualHint
    )

    if (Test-HasCommand $CommandName) {
        Write-Host "  OK already installed: $Name" -ForegroundColor Green
        return
    }

    $pm = Get-PackageManager
    Write-Host "  installing $Name via $pm ..." -ForegroundColor Yellow

    switch ($pm) {
        'choco' {
            if (-not $ChocoPackage) { throw "No choco package mapping for $Name" }
            Install-WithChoco -Package $ChocoPackage -DisplayName $CommandName
        }
        'winget' {
            if (-not $WingetId) { throw "No winget id mapping for $Name" }
            Install-WithWinget -PackageId $WingetId -DisplayName $CommandName
        }
        default {
            Write-Host "  NO package manager found." -ForegroundColor Red
            Write-Host "  Manual: $ManualHint" -ForegroundColor Yellow
        }
    }
}

function Copy-Examples {
    $target = Join-Path $RepoRoot 'local-config'
    if (-not (Test-Path -LiteralPath $target)) {
        New-Item -ItemType Directory -Path $target | Out-Null
    }

    $pairs = @(
        @{ Src = 'configs\env.example'; Dst = 'local-config\.env.example' },
        @{ Src = 'configs\mcp.example.json'; Dst = 'local-config\mcp.example.json' }
    )

    foreach ($p in $pairs) {
        $from = Join-Path $RepoRoot $p.Src
        $to = Join-Path $RepoRoot $p.Dst
        if (-not (Test-Path -LiteralPath $to)) {
            Copy-Item -LiteralPath $from -Destination $to
            Write-Host "  wrote $($p.Dst)" -ForegroundColor Green
        }
        else {
            Write-Host "  keep existing $($p.Dst)" -ForegroundColor DarkGray
        }
    }

    Write-Host "  NOTE: copy local-config\.env.example -> .env and fill secrets locally only." -ForegroundColor Yellow
}

function New-MinimalProject {
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return }

    $template = Join-Path $RepoRoot 'templates\minimal-project'
    if (-not (Test-Path -LiteralPath $template)) {
        throw "Template missing: $template"
    }

    if (Test-Path -LiteralPath $Path) {
        $existing = Get-ChildItem -LiteralPath $Path -Force | Measure-Object
        if ($existing.Count -gt 0) {
            throw "Scaffold target is not empty: $Path"
        }
    }
    else {
        New-Item -ItemType Directory -Path $Path | Out-Null
    }

    Copy-Item -Path (Join-Path $template '*') -Destination $Path -Recurse -Force
    foreach ($dir in @('docs', 'scripts', 'skills')) {
        $d = Join-Path $Path $dir
        if (-not (Test-Path -LiteralPath $d)) {
            New-Item -ItemType Directory -Path $d | Out-Null
            Set-Content -LiteralPath (Join-Path $d '.gitkeep') -Value ''
        }
    }
    Write-Host "  scaffolded project at $Path" -ForegroundColor Green
}

Write-Host ''
Write-Host 'Windows Agentic Dev Bootstrap' -ForegroundColor Cyan
Write-Host ('=' * 40)
Write-Host "Repo: $RepoRoot"
Write-Host "Package manager: $(Get-PackageManager)"

if ($Core) {
    Write-Step 'Core toolchain'
    Install-Tool -Name 'Git' -CommandName 'git' -ChocoPackage 'git' -WingetId 'Git.Git' -ManualHint 'https://git-scm.com/download/win'
    Install-Tool -Name 'Python' -CommandName 'python' -ChocoPackage 'python' -WingetId 'Python.Python.3.13' -ManualHint 'https://www.python.org/downloads/'
    Install-Tool -Name 'Node.js' -CommandName 'node' -ChocoPackage 'nodejs-lts' -WingetId 'OpenJS.NodeJS.LTS' -ManualHint 'https://nodejs.org/'
    # OpenCode package name can vary by source; try common choco/npm paths.
    if (-not (Test-HasCommand 'opencode')) {
        $pm = Get-PackageManager
        if ($pm -eq 'choco') {
            Write-Host '  trying choco package opencode ...' -ForegroundColor Yellow
            try {
                if ($PSCmdlet.ShouldProcess('opencode', 'choco install')) {
                    choco install opencode -y --no-progress
                }
            }
            catch {
                Write-Host '  choco opencode failed; trying npm global package opencode-ai' -ForegroundColor Yellow
                if ($PSCmdlet.ShouldProcess('opencode-ai', 'npm install -g')) {
                    npm install -g opencode-ai
                }
            }
        }
        elseif ($pm -eq 'winget') {
            Write-Host '  OpenCode: no stable winget id in this script; install via npm:' -ForegroundColor Yellow
            Write-Host '    npm install -g opencode-ai' -ForegroundColor Yellow
            if ($PSCmdlet.ShouldProcess('opencode-ai', 'npm install -g')) {
                npm install -g opencode-ai
            }
        }
        else {
            Write-Host '  Manual OpenCode install: npm install -g opencode-ai' -ForegroundColor Yellow
        }
    }
    else {
        Write-Host '  OK already installed: OpenCode' -ForegroundColor Green
    }
}

if ($Optional) {
    Write-Step 'Optional toolchain'
    Install-Tool -Name 'Docker CLI' -CommandName 'docker' -ChocoPackage 'docker-desktop' -WingetId 'Docker.DockerDesktop' -ManualHint 'https://www.docker.com/products/docker-desktop/'
    Install-Tool -Name 'yt-dlp' -CommandName 'yt-dlp' -ChocoPackage 'yt-dlp' -WingetId 'yt-dlp.yt-dlp' -ManualHint 'pip install yt-dlp'
}

if ($ConfigureExamples) {
    Write-Step 'Example configs'
    Copy-Examples
}

if ($ScaffoldProject) {
    Write-Step "Scaffold project: $ScaffoldProject"
    New-MinimalProject -Path $ScaffoldProject
}

Write-Step 'Verify with doctor'
$doctor = Join-Path $RepoRoot 'doctor.ps1'
& powershell -NoProfile -ExecutionPolicy Bypass -File $doctor
$doctorExit = $LASTEXITCODE

Write-Host ''
Write-Host 'Bootstrap finished.' -ForegroundColor Cyan
Write-Host 'Next:' -ForegroundColor Cyan
Write-Host '  1. Re-open the terminal if PATH changed'
Write-Host '  2. Copy local-config\\.env.example to a private .env if needed'
Write-Host '  3. Adapt configs\\mcp.example.json to your harness'
Write-Host "Doctor exit code: $doctorExit"
exit $doctorExit
