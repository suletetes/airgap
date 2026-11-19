# AIRGAP brand asset generator.
# Deterministic, vector-grade PNGs drawn from the AppTokens palette.
# Usage: powershell -ExecutionPolicy Bypass -File tools/generate_brand.ps1

Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent $PSScriptRoot
$outDir = Join-Path $root "assets\logo"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

$navy    = [System.Drawing.Color]::FromArgb(255, 11, 18, 32)    # #0B1220
$emerald = [System.Drawing.Color]::FromArgb(255, 52, 211, 153)  # #34D399
$azure   = [System.Drawing.Color]::FromArgb(255, 96, 165, 250)  # #60A5FA
$white   = [System.Drawing.Color]::FromArgb(255, 255, 255, 255)

function Save-Logo {
    param(
        [string]$Name,
        [int]$Size,
        [bool]$WithBackground,
        [bool]$Monochrome,
        [double]$Scale = 1.0
    )

    $bmp = New-Object System.Drawing.Bitmap($Size, $Size)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality

    $primary = if ($Monochrome) { $white } else { $emerald }
    $secondary = if ($Monochrome) { $white } else { $azure }

    if ($WithBackground) {
        $g.Clear($navy)
    } else {
        $g.Clear([System.Drawing.Color]::Transparent)
    }

    $cx = $Size / 2.0
    $cy = $Size / 2.0
    $unit = ($Size / 1024.0) * $Scale

    function Draw-BrokenRing($g, $cx, $cy, $radius, $penWidth, $color, $unit) {
        $d = 2 * $radius * $unit
        $x = $cx - $d / 2
        $y = $cy - $d / 2
        $pen = New-Object System.Drawing.Pen($color, [single]($penWidth * $unit))
        $pen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
        $pen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
        # Gap centred at the top (270 degrees).
        $g.DrawArc($pen, [single]$x, [single]$y, [single]$d, [single]$d, 300, 240)
        $pen.Dispose()
    }

    # Outer shield arc (emerald) and inner arc (azure) — the visible GAP is intentional.
    Draw-BrokenRing $g $cx $cy 312 44 $primary $unit
    Draw-BrokenRing $g $cx $cy 208 26 $secondary $unit

    # On-device node: filled emerald core with a navy centre.
    $core = 92 * $unit
    $brush = New-Object System.Drawing.SolidBrush($primary)
    $g.FillEllipse($brush, [single]($cx - $core / 2), [single]($cy - $core / 2), [single]$core, [single]$core)
    $brush.Dispose()
    if (-not $Monochrome) {
        $inner = 34 * $unit
        $brush2 = New-Object System.Drawing.SolidBrush($navy)
        $g.FillEllipse($brush2, [single]($cx - $inner / 2), [single]($cy - $inner / 2), [single]$inner, [single]$inner)
        $brush2.Dispose()
    }

    $path = Join-Path $outDir $Name
    $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose()
    $bmp.Dispose()
    Write-Host "Generated $path ($Size x $Size)"
}

# Legacy launcher icon: full-bleed navy with the mark.
Save-Logo -Name "airgap-logo.png" -Size 1024 -WithBackground $true -Monochrome $false

# Adaptive icon foreground: transparent, mark inset to the safe zone.
Save-Logo -Name "airgap-foreground.png" -Size 1024 -WithBackground $false -Monochrome $false -Scale 0.68

# Android 13+ themed icon: monochrome mark on transparent.
Save-Logo -Name "airgap-monochrome.png" -Size 1024 -WithBackground $false -Monochrome $true -Scale 0.68

# Android 12+ splash centre logo: 960x960 with the mark inside the 640px circle.
Save-Logo -Name "airgap-splash-12.png" -Size 960 -WithBackground $true -Monochrome $false -Scale 0.62

# Pre-Android 12 splash image (4x density reference).
Save-Logo -Name "airgap-splash.png" -Size 1024 -WithBackground $true -Monochrome $false -Scale 0.58
