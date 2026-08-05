<#
.SYNOPSIS
  Render a clean terminal-style PNG of the doctor output for the public README.

.DESCRIPTION
  Runs doctor.ps1 -Json (or reuses doctor-report.json if present), parses the
  result, and draws a deterministic 960x540 PNG that looks like a polished
  terminal screenshot. Saves to docs/screenshots/doctor-output.png.

  Pure PowerShell 5.1 + System.Drawing. No external dependencies.
#>
[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot   = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$reportPath = Join-Path $repoRoot 'doctor-report.json'
$outDir     = Join-Path $repoRoot 'docs\screenshots'
$outPath    = Join-Path $outDir 'doctor-output.png'
$doctorPs1  = Join-Path $repoRoot 'doctor.ps1'

if (-not (Test-Path -LiteralPath $outDir)) {
    New-Item -ItemType Directory -Path $outDir -Force | Out-Null
}

if (-not (Test-Path -LiteralPath $reportPath)) {
    Write-Host "Running doctor.ps1 -Json ..."
    & powershell -NoProfile -ExecutionPolicy Bypass -File $doctorPs1 -Json | Out-Null
    $LASTEXITCODE_Run = $LASTEXITCODE
}
else {
    Write-Host "Reusing existing doctor-report.json at $reportPath"
    $LASTEXITCODE_Run = 0
}

if (-not (Test-Path -LiteralPath $reportPath)) {
    throw "doctor-report.json was not produced. Aborting."
}

$jsonText = Get-Content -LiteralPath $reportPath -Raw -Encoding UTF8
$report   = $jsonText | ConvertFrom-Json

Add-Type -AssemblyName System.Drawing

$W = 960
$H = 540

$bg          = [System.Drawing.Color]::FromArgb(255, 0x0d, 0x11, 0x17)
$border      = [System.Drawing.Color]::FromArgb(255, 0x30, 0x36, 0x3d)
$titleFg     = [System.Drawing.Color]::FromArgb(255, 0x58, 0xa6, 0xff)
$sectionFg   = [System.Drawing.Color]::FromArgb(255, 0xa3, 0x71, 0xf7)
$nameFg      = [System.Drawing.Color]::FromArgb(255, 0xc9, 0xd1, 0xd9)
$detailFg    = [System.Drawing.Color]::FromArgb(255, 0x8b, 0x94, 0x9e)
$okFg        = [System.Drawing.Color]::FromArgb(255, 0x3f, 0xb9, 0x50)
$failFg      = [System.Drawing.Color]::FromArgb(255, 0xf8, 0x51, 0x49)

$emDash = [char]0x2014
$okGlyph = [char]0x2713
$failGlyph = [char]0x2717

$bmp = New-Object System.Drawing.Bitmap $W, $H
$gfx = [System.Drawing.Graphics]::FromImage($bmp)
$gfx.SmoothingMode     = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$gfx.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::ClearTypeGridFit
$gfx.Clear($bg)

$fontTitle    = New-Object System.Drawing.Font('Consolas', 14, [System.Drawing.FontStyle]::Bold)
$fontSection  = New-Object System.Drawing.Font('Consolas', 12, [System.Drawing.FontStyle]::Bold)
$fontBody     = New-Object System.Drawing.Font('Consolas', 13, [System.Drawing.FontStyle]::Regular)
$fontFooter   = New-Object System.Drawing.Font('Consolas', 11, [System.Drawing.FontStyle]::Regular)

$brushTitle   = New-Object System.Drawing.SolidBrush $titleFg
$brushSection = New-Object System.Drawing.SolidBrush $sectionFg
$brushName    = New-Object System.Drawing.SolidBrush $nameFg
$brushDetail  = New-Object System.Drawing.SolidBrush $detailFg
$brushOk      = New-Object System.Drawing.SolidBrush $okFg
$brushFail    = New-Object System.Drawing.SolidBrush $failFg
$penBorder    = New-Object System.Drawing.Pen $border, 1

$padX       = 24
$titleY     = 18
$titleH     = 28
$dividerY   = $titleY + $titleH + 8

$gfx.DrawString(('Doctor {0} windows-agentic-dev-bootstrap v0.1.0' -f $emDash), $fontTitle, $brushTitle, $padX, $titleY)
$gfx.DrawLine($penBorder, 0, $dividerY, $W, $dividerY)

function Get-Detail([object]$check) {
    if ($check.ok) {
        if ($null -ne $check.version -and $check.version -ne '') {
            return ([string]$check.version)
        }
        return 'present'
    }
    return ([string]$check.hint)
}

function Draw-Row([System.Drawing.Graphics]$g, [int]$x, [int]$y, [object]$check) {
    $glyphBrush = if ($check.ok) { $brushOk } else { $brushFail }
    $glyph      = if ($check.ok) { "$okGlyph " } else { "$failGlyph " }
    $cx = $x
    $g.DrawString($glyph, $fontBody, $glyphBrush, $cx, $y)
    $cx += 32

    $nameText  = $check.name + '   '
    $nameSize  = $g.MeasureString($nameText, $fontBody)
    $g.DrawString($check.name, $fontBody, $brushName, $cx, $y)
    $cx += [int]$nameSize.Width

    $detail = Get-Detail $check
    $truncated = $detail
    $maxW = ($W - $padX) - $cx
    $sz = $g.MeasureString($truncated, $fontBody)
    $ellipsis = [char]0x2026
    while ($sz.Width -gt $maxW -and $truncated.Length -gt 4) {
        $truncated = $truncated.Substring(0, $truncated.Length - 2) + $ellipsis
        $sz = $g.MeasureString($truncated, $fontBody)
    }
    $g.DrawString($truncated, $fontBody, $brushDetail, $cx, $y)
}

$coreChecks     = @($report.checks | Where-Object { $_.tier -eq 'core' })
$optionalChecks = @($report.checks | Where-Object { $_.tier -eq 'optional' })

$bodyTop    = $dividerY + 14
$rowHeight  = 22
$sectionGap = 18
$footerH    = 30

$coreCount     = $coreChecks.Count
$optionalCount = $optionalChecks.Count

$usedRows = 0
if ($coreCount -gt 0) { $usedRows += 1 + $coreCount }
if ($optionalCount -gt 0) { $usedRows += 1 + $optionalCount + 1 }

$y = $bodyTop

if ($coreCount -gt 0) {
    $gfx.DrawString('CORE', $fontSection, $brushSection, $padX, $y)
    $y += $rowHeight
    foreach ($c in $coreChecks) {
        Draw-Row $gfx $padX $y $c
        $y += $rowHeight
    }
}

if ($optionalCount -gt 0) {
    $y += $sectionGap
    $gfx.DrawString('OPTIONAL', $fontSection, $brushSection, $padX, $y)
    $y += $rowHeight
    foreach ($c in $optionalChecks) {
        Draw-Row $gfx $padX $y $c
        $y += $rowHeight
    }
}

$footerY = $H - $footerH
$gfx.DrawLine($penBorder, 0, $footerY, $W, $footerY)

if ($LASTEXITCODE_Run -eq 1) { $exitCode = 1; $exitLabel = 'core-fail' }
elseif ($LASTEXITCODE_Run -eq 2) { $exitCode = 2; $exitLabel = 'optional-fail' }
else {
    if (-not $report.core_passed) { $exitCode = 1; $exitLabel = 'core-fail' }
    elseif (@($report.optional_failed).Count -gt 0) { $exitCode = 2; $exitLabel = 'optional-fail' }
    else { $exitCode = 0; $exitLabel = 'ok' }
}

$footerText = "Exit: $exitCode ($exitLabel) {0} $(Get-Date -Format 'yyyy-MM-dd HH:mm zzz')" -f $emDash
$gfx.DrawString($footerText, $fontFooter, $brushDetail, $padX, $footerY + 8)

$bmp.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Png)
$gfx.Dispose()
$bmp.Dispose()
$brushTitle.Dispose(); $brushSection.Dispose(); $brushName.Dispose()
$brushDetail.Dispose(); $brushOk.Dispose(); $brushFail.Dispose()
$penBorder.Dispose()
$fontTitle.Dispose(); $fontSection.Dispose(); $fontBody.Dispose(); $fontFooter.Dispose()

$png = Get-Item -LiteralPath $outPath
$sizeBytes = $png.Length
$sizeKB = [math]::Round($sizeBytes / 1024.0, 1)

$header = New-Object byte[] 8
$fs = [System.IO.File]::OpenRead($outPath)
$null = $fs.Read($header, 0, 8)
$fs.Close()
$isPng = ($header[0] -eq 0x89) -and ($header[1] -eq 0x50) -and ($header[2] -eq 0x4E) -and ($header[3] -eq 0x47)

Write-Host ""
Write-Host "PNG path : $outPath"
Write-Host ("PNG size : {0} KB ({1} bytes)" -f $sizeKB, $sizeBytes)
Write-Host ("PNG magic: {0}" -f ($(if ($isPng) { 'OK (PNG)' } else { 'BAD' })))
Write-Host ("Exit code: $exitCode ($exitLabel)")
Write-Host ""

if (-not $isPng) { exit 3 }
exit 0