# Portable Package Creation Script for ElectraDesk
# Creates a portable ZIP package with README and launcher

$appName = "electradesk"
$version = "1.0.0"
$releaseDir = Join-Path $PSScriptRoot "..\build\windows\x64\runner\Release"
$outputDir = Join-Path $PSScriptRoot "Output"
$tempDir = Join-Path $outputDir "temp_portable"
$zipName = "${appName}_portable_v${version}.zip"

Write-Host "ElectraDesk - Portable Package Creator" -ForegroundColor Cyan
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host ""

# Ensure output directory exists
if (-not (Test-Path $outputDir)) {
    New-Item -ItemType Directory -Force -Path $outputDir | Out-Null
}

# Check if release build exists
if (-not (Test-Path "$releaseDir\$appName.exe")) {
    Write-Host "ERROR: Release build not found!" -ForegroundColor Red
    Write-Host "Please run 'flutter build windows --release' first." -ForegroundColor Red
    exit 1
}

Write-Host "Release build found." -ForegroundColor Green
Write-Host ""

# Create temp directory
if (Test-Path $tempDir) {
    Remove-Item $tempDir -Recurse -Force
}
New-Item -ItemType Directory -Force -Path $tempDir | Out-Null

# Copy all files from Release folder
Write-Host "Copying application files..." -ForegroundColor Yellow
Copy-Item "$releaseDir\*" -Destination $tempDir -Recurse -Force

# Create README.txt
Write-Host "Creating README.txt..." -ForegroundColor Yellow
$readmeContent = @"
ElectraDesk - Gestion de Boutique Électronique (Version Portable)
================================================================

Version: $version
Copyright © 2026 MONTHE NETWORK. Tous droits réservés.
Site: https://monthenetwork.com

CONFIGURATION REQUISE
--------------------
- Windows 10 ou 11 (64-bit)
- 4 Go RAM (8 Go recommandé)
- 2 Go d'espace disque libre
- Affichage: 1024x768 minimum (1920x1080 recommandé)

UTILISATION
-----------
1. Double-cliquez sur 'electradesk.exe' ou 'LAUNCH.bat' pour lancer l'application
2. Au premier lancement, configurez l'administrateur et la boutique

EMPLACEMENT DES DONNÉES
----------------------
Les données sont stockées dans:
%LOCALAPPDATA%\electradesk\ElectraDesk\

DÉPANNAGE
---------
Problème: L'app ne démarre pas
- Installez Visual C++ Redistributable: https://aka.ms/vs/17/release/vc_redist.x64.exe
- Vérifiez que toutes les DLL sont dans le même dossier que electradesk.exe

Problème: Base de données verrouillée
- Fermez toutes les instances
- Redémarrez l'application

FONCTIONNALITÉS
---------------
✓ Point de vente (POS)
✓ Gestion des produits et stock
✓ Gestion clients et fournisseurs
✓ Caisse et comptabilité
✓ Rapports quotidiens (email, Google Drive)
✓ Mode hors ligne
✓ Impression et export PDF
"@

Set-Content -Path "$tempDir\README.txt" -Value $readmeContent -Encoding UTF8

# Create LAUNCH.bat for easier launching
Write-Host "Creating LAUNCH.bat..." -ForegroundColor Yellow
$launchContent = @"
@echo off
title ElectraDesk - Gestion Boutique Électronique
echo Starting EasyGestion Desktop...
echo.
start "" "%~dp0$appName.exe"
"@

Set-Content -Path "$tempDir\LAUNCH.bat" -Value $launchContent -Encoding ASCII

# Create ZIP file
$destination = "$outputDir\$zipName"

Write-Host "Creating ZIP package..." -ForegroundColor Yellow

# Remove existing zip if any
if (Test-Path $destination) {
    Remove-Item $destination -Force
}

# Compress
Compress-Archive -Path "$tempDir\*" -DestinationPath $destination -CompressionLevel Optimal

# Clean up temp directory
Remove-Item $tempDir -Recurse -Force

Write-Host ""
Write-Host "SUCCESS!" -ForegroundColor Green
Write-Host "Portable package created: $destination" -ForegroundColor Green
Write-Host ""
Write-Host "Package contents:" -ForegroundColor Cyan
Write-Host "- $appName.exe (main application)" -ForegroundColor White
Write-Host "- All required DLLs" -ForegroundColor White
Write-Host "- data folder (Flutter assets)" -ForegroundColor White
Write-Host "- README.txt (usage instructions)" -ForegroundColor White
Write-Host "- LAUNCH.bat (quick launcher)" -ForegroundColor White
Write-Host ""
Write-Host "File size: $([math]::Round((Get-Item $destination).Length / 1MB, 2)) MB" -ForegroundColor Cyan
Write-Host ""
