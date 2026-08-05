<#
.SYNOPSIS
  Verify a Windows agentic development toolchain.

.DESCRIPTION
  Checks core and optional tools. Writes a human summary and optional JSON report.
  Exit codes:
    0 = all core checks passed
    1 = one or more core checks failed
    2 = core passed, one or more optional checks failed

.PARAMETER Json
  Also write doctor-report.json in the current directory.

.PARAMETER StrictOptional
  Treat optional failures as exit code 1.
#>
[CmdletBinding()]
param(
    [switch]$Json,
    [switch]$StrictOptional
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Continue'

function Test-Tool {
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)][string]$Command,
        [string]$VersionArgs = '--version',
        [string]$Tier = 'core',
        [string]$Hint = ''
    )

    $cmd = Get-Command $Command -ErrorAction SilentlyContinue
    $ok = $null -ne $cmd
    $version = $null
    $path = $null

    if ($ok) {
        $path = $cmd.Source
        try {
            # On Windows, npm is often a .ps1 shim; prefer npm.cmd for version probes.
            $invoke = $Command
            if ($Command -eq 'npm') {
                $npmCmd = Get-Command 'npm.cmd' -ErrorAction SilentlyContinue
                if ($npmCmd) { $invoke = $npmCmd.Source }
            }
            $argList = @($VersionArgs -split '\s+' | Where-Object { $_ -ne '' })
            $raw = & $invoke @argList 2>&1 | Out-String
            $version = ($raw -split "`r?`n" | Where-Object { $_.Trim() -ne '' } | Select-Object -First 1).Trim()
            if ([string]::IsNullOrWhiteSpace($version)) { $version = 'unknown' }
        }
        catch {
            $version = 'unknown'
        }
    }

    [pscustomobject]@{
        name    = $Name
        command = $Command
        tier    = $Tier
        ok      = $ok
        path    = $path
        version = $version
        hint    = $Hint
    }
}

function Test-PathExists {
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)][string]$Path,
        [string]$Tier = 'optional',
        [string]$Hint = ''
    )

    $ok = Test-Path -LiteralPath $Path
    [pscustomobject]@{
        name    = $Name
        command = $Path
        tier    = $Tier
        ok      = $ok
        path    = if ($ok) { $Path } else { $null }
        version = if ($ok) { 'present' } else { $null }
        hint    = $Hint
    }
}

$checks = @(
    (Test-Tool -Name 'git' -Command 'git' -VersionArgs '--version' -Tier 'core' -Hint 'Install Git for Windows'),
    (Test-Tool -Name 'python' -Command 'python' -VersionArgs '--version' -Tier 'core' -Hint 'Install Python 3.12+ and ensure it is on PATH'),
    (Test-Tool -Name 'node' -Command 'node' -VersionArgs '--version' -Tier 'core' -Hint 'Install Node.js LTS'),
    (Test-Tool -Name 'npm' -Command 'npm' -VersionArgs '--version' -Tier 'core' -Hint 'Comes with Node.js'),
    (Test-Tool -Name 'opencode' -Command 'opencode' -VersionArgs '--version' -Tier 'core' -Hint 'choco install opencode  OR  npm i -g opencode-ai'),
    (Test-Tool -Name 'choco' -Command 'choco' -VersionArgs '--version' -Tier 'optional' -Hint 'https://chocolatey.org/install — recommended package manager on this stack'),
    (Test-Tool -Name 'winget' -Command 'winget' -VersionArgs '--version' -Tier 'optional' -Hint 'Install App Installer from Microsoft Store if you prefer winget'),
    (Test-Tool -Name 'docker' -Command 'docker' -VersionArgs '--version' -Tier 'optional' -Hint 'Install Docker Desktop if you need containers'),
    (Test-Tool -Name 'yt-dlp' -Command 'yt-dlp' -VersionArgs '--version' -Tier 'optional' -Hint 'choco install yt-dlp  OR  pip install yt-dlp'),
    (Test-Tool -Name 'codex-cli' -Command 'codex' -VersionArgs '--version' -Tier 'optional' -Hint 'Install Codex CLI if you use it from the terminal'),
    (Test-PathExists -Name 'opencode-config' -Path (Join-Path $env:USERPROFILE '.config\opencode') -Tier 'optional' -Hint 'Created on first OpenCode run'),
    (Test-PathExists -Name 'codex-config' -Path (Join-Path $env:USERPROFILE '.codex') -Tier 'optional' -Hint 'Created when Codex app/CLI is installed')
)

$core = @($checks | Where-Object { $_.tier -eq 'core' })
$optional = @($checks | Where-Object { $_.tier -eq 'optional' })
$coreFailed = @($core | Where-Object { -not $_.ok })
$optionalFailed = @($optional | Where-Object { -not $_.ok })

Write-Host ''
Write-Host 'Windows Agentic Dev Doctor' -ForegroundColor Cyan
Write-Host ('=' * 40)
Write-Host ''
Write-Host 'CORE' -ForegroundColor Yellow
foreach ($c in $core) {
    $mark = if ($c.ok) { '[OK]  ' } else { '[FAIL]' }
    $color = if ($c.ok) { 'Green' } else { 'Red' }
    $detail = if ($c.ok) { "$($c.version)" } else { $c.hint }
    Write-Host ("  {0} {1,-12} {2}" -f $mark, $c.name, $detail) -ForegroundColor $color
}

Write-Host ''
Write-Host 'OPTIONAL' -ForegroundColor Yellow
foreach ($c in $optional) {
    $mark = if ($c.ok) { '[OK]  ' } else { '[--]  ' }
    $color = if ($c.ok) { 'Green' } else { 'DarkYellow' }
    $detail = if ($c.ok) { "$($c.version)" } else { $c.hint }
    Write-Host ("  {0} {1,-16} {2}" -f $mark, $c.name, $detail) -ForegroundColor $color
}

$report = [pscustomobject]@{
    generated_at_utc = (Get-Date).ToUniversalTime().ToString('o')
    computer_name    = $env:COMPUTERNAME
    core_passed      = ($coreFailed.Count -eq 0)
    core_failed      = @($coreFailed | ForEach-Object { $_.name })
    optional_failed  = @($optionalFailed | ForEach-Object { $_.name })
    checks           = $checks
}

if ($Json) {
    $out = Join-Path (Get-Location) 'doctor-report.json'
    $report | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $out -Encoding UTF8
    Write-Host ''
    Write-Host "JSON report: $out" -ForegroundColor Cyan
}

Write-Host ''
if ($coreFailed.Count -gt 0) {
    Write-Host "RESULT: CORE FAIL ($($coreFailed.Count) missing)" -ForegroundColor Red
    Write-Host 'Next: .\bootstrap.ps1 -Core' -ForegroundColor Cyan
    exit 1
}

if ($optionalFailed.Count -gt 0) {
    Write-Host "RESULT: CORE OK, optional gaps ($($optionalFailed.Count))" -ForegroundColor Yellow
    if ($StrictOptional) { exit 1 }
    exit 2
}

Write-Host 'RESULT: ALL CHECKS PASSED' -ForegroundColor Green
exit 0
