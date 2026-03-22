# Icon Conversion Script for EasyGestion Desktop
# This script converts the PNG logo to a multi-resolution .ico file

Write-Host "EasyGestion Desktop - Icon Conversion Script" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

$projectRoot = Split-Path -Parent $PSScriptRoot
$logoPath = Join-Path $projectRoot "assets\logo\logo.png"
$outputPath = Join-Path $projectRoot "windows\runner\resources\app_icon.ico"

# Check if logo exists
if (-not (Test-Path $logoPath)) {
    Write-Host "ERROR: Logo not found at: $logoPath" -ForegroundColor Red
    Write-Host "Please ensure the logo file exists." -ForegroundColor Red
    exit 1
}

Write-Host "Logo found: $logoPath" -ForegroundColor Green
Write-Host "Output path: $outputPath" -ForegroundColor Green
Write-Host ""

# Check for ImageMagick
$magickPath = Get-Command magick -ErrorAction SilentlyContinue
if ($magickPath) {
    Write-Host "ImageMagick found! Converting..." -ForegroundColor Green
    
    # Convert PNG to ICO with multiple resolutions
    & magick convert "$logoPath" -define icon:auto-resize=256,128,64,48,32,16 "$outputPath"
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host "SUCCESS: Icon created successfully!" -ForegroundColor Green
        Write-Host "Icon saved to: $outputPath" -ForegroundColor Green
    } else {
        Write-Host "ERROR: Conversion failed!" -ForegroundColor Red
        exit 1
    }
} else {
    Write-Host "ImageMagick not found." -ForegroundColor Yellow
    Write-Host ""
    Write-Host "MANUAL CONVERSION REQUIRED:" -ForegroundColor Yellow
    Write-Host "1. Open your browser and go to: https://convertio.co/png-ico/" -ForegroundColor White
    Write-Host "2. Upload the logo from: $logoPath" -ForegroundColor White
    Write-Host "3. Set icon sizes to: 16, 32, 48, 64, 128, 256" -ForegroundColor White
    Write-Host "4. Download the converted .ico file" -ForegroundColor White
    Write-Host "5. Save it to: $outputPath" -ForegroundColor White
    Write-Host ""
    Write-Host "Alternative: Install ImageMagick from https://imagemagick.org/script/download.php" -ForegroundColor Cyan
    Write-Host "Then run this script again." -ForegroundColor Cyan
    Write-Host ""
    
    # Open the online converter in default browser
    $openBrowser = Read-Host "Would you like to open the online converter now? (Y/N)"
    if ($openBrowser -eq "Y" -or $openBrowser -eq "y") {
        Start-Process "https://convertio.co/png-ico/"
        Write-Host "Browser opened. Please follow the steps above." -ForegroundColor Green
    }
    
    Write-Host ""
    Write-Host "After converting, press Enter to continue..." -ForegroundColor Yellow
    Read-Host
}

Write-Host ""
Write-Host "Next steps:" -ForegroundColor Cyan
Write-Host "1. Run: flutter clean" -ForegroundColor White
Write-Host "3. Run: flutter build windows --release" -ForegroundColor White
Write-Host ""
