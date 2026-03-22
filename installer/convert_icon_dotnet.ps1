# Alternative Icon Converter for EasyGestion Desktop using .NET
# This script uses Windows built-in .NET libraries to convert PNG to ICO

Add-Type -AssemblyName System.Drawing

$projectRoot = Split-Path -Parent $PSScriptRoot
$logoPath = Join-Path $projectRoot "assets\images\logo.png"
$outputPath = Join-Path $projectRoot "windows\runner\resources\app_icon.ico"

Write-Host "Converting PNG to ICO using .NET..." -ForegroundColor Cyan

try {
    # Load the PNG image
    $image = [System.Drawing.Image]::FromFile($logoPath)
    
    # Create icon with multiple sizes
    $sizes = @(16, 32, 48, 64, 128, 256)
    $iconStream = New-Object System.IO.MemoryStream
    
    # For simplicity, we'll create a basic ICO file
    # Note: This creates a simple icon, not multi-resolution
    # For production, ImageMagick or online converter is recommended
    
    $bitmap = New-Object System.Drawing.Bitmap($image, 256, 256)
    $icon = [System.Drawing.Icon]::FromHandle($bitmap.GetHicon())
    
    # Save to file
    $fileStream = [System.IO.File]::Create($outputPath)
    $icon.Save($fileStream)
    $fileStream.Close()
    
    Write-Host "Icon created successfully!" -ForegroundColor Green
    Write-Host "Note: This is a basic conversion. For best results, use ImageMagick or online converter." -ForegroundColor Yellow
    
} catch {
    Write-Host "ERROR: Conversion failed: $_" -ForegroundColor Red
    Write-Host ""
    Write-Host "Please use the online converter:" -ForegroundColor Yellow
    Write-Host "1. Go to: https://convertio.co/png-ico/" -ForegroundColor White
    Write-Host "2. Upload: $logoPath" -ForegroundColor White
    Write-Host "3. Download and save to: $outputPath" -ForegroundColor White
    exit 1
}
