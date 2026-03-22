# Self-Extracting Installer Creator for ElectraDesk
# Creates a 7-Zip self-extracting archive as alternative to Inno Setup

$appName = "electradesk"
$version = "1.0.0"
$releaseDir = Join-Path $PSScriptRoot "..\build\windows\x64\runner\Release"
$outputDir = Join-Path $PSScriptRoot "Output"
$installerName = "EasyGestion-Desktop-Setup-v${version}.exe"

Write-Host "EasyGestion Desktop - Self-Extracting Installer Creator" -ForegroundColor Cyan
Write-Host "=======================================================" -ForegroundColor Cyan
Write-Host ""

# Check for 7-Zip
$7zipPath = "C:\Program Files\7-Zip\7z.exe"
if (-not (Test-Path $7zipPath)) {
    $7zipPath = "C:\Program Files (x86)\7-Zip\7z.exe"
}

if (Test-Path $7zipPath) {
    Write-Host "7-Zip found. Creating self-extracting archive..." -ForegroundColor Green

    # Ensure output directory exists
    if (-not (Test-Path $outputDir)) {
        New-Item -ItemType Directory -Force -Path $outputDir | Out-Null
    }

    # Create SFX archive
    $tempArchive = Join-Path $outputDir "temp_install.7z"
    $sfxModule = "C:\Program Files\7-Zip\7zSD.sfx"
    if (-not (Test-Path $sfxModule)) {
        $sfxModule = "C:\Program Files (x86)\7-Zip\7zSD.sfx"
    }

    if (Test-Path $sfxModule) {
        # Check if release build exists
        if (-not (Test-Path "$releaseDir\$appName.exe")) {
            Write-Host "ERROR: Release build not found!" -ForegroundColor Red
            Write-Host "Please run 'flutter build windows --release' first." -ForegroundColor Red
            exit 1
        }

        # Create 7z archive
        & $7zipPath a -t7z $tempArchive "$releaseDir\*" -mx=9

        # Create config file for SFX
        $configContent = @"
;!@Install@!UTF-8!
Title="ElectraDesk v$version"
BeginPrompt="This will install ElectraDesk - Gestion de Boutique Électronique.`n`nClick OK to continue."
RunProgram="$appName.exe"
;!@InstallEnd@!
"@
        $configFile = Join-Path $outputDir "config.txt"
        Set-Content -Path $configFile -Value $configContent -Encoding UTF8 -NoNewline

        # Combine SFX module + config + archive
        $destination = Join-Path $outputDir $installerName
        cmd /c copy /b "$sfxModule" + "$configFile" + "$tempArchive" "$destination"

        # Cleanup
        Remove-Item $tempArchive -Force -ErrorAction SilentlyContinue
        Remove-Item $configFile -Force -ErrorAction SilentlyContinue

        Write-Host ""
        Write-Host "SUCCESS! Self-extracting installer created:" -ForegroundColor Green
        Write-Host $destination -ForegroundColor White
    } else {
        Write-Host "7-Zip SFX module not found." -ForegroundColor Yellow
        Write-Host "Cannot create self-extracting .exe" -ForegroundColor Yellow
    }
} else {
    Write-Host "7-Zip not found on this system." -ForegroundColor Yellow
    Write-Host ""
    Write-Host "To create a proper installer, you have two options:" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "OPTION 1: Install Inno Setup (recommended)" -ForegroundColor White
    Write-Host "  1. Download from: https://jrsoftware.org/isdl.php" -ForegroundColor Gray
    Write-Host "  2. Install Inno Setup" -ForegroundColor Gray
    Write-Host "  3. Open installer\setup.iss in Inno Setup Compiler (ElectraDesk)" -ForegroundColor Gray
    Write-Host "  4. Build -> Compile" -ForegroundColor Gray
    Write-Host ""
    Write-Host "OPTION 2: Use the portable version" -ForegroundColor White
    Write-Host "  Run: .\installer\create_portable.ps1" -ForegroundColor Gray
    Write-Host "  Creates: installer\Output\electradesk_portable_v${version}.zip" -ForegroundColor Gray
    Write-Host ""
}

Write-Host ""
Write-Host "Available packages in Output folder:" -ForegroundColor Cyan
if (Test-Path $outputDir) {
    Get-ChildItem $outputDir -Filter "*.zip" -ErrorAction SilentlyContinue | ForEach-Object {
        Write-Host "  - $($_.Name) ($([math]::Round($_.Length / 1MB, 2)) MB)" -ForegroundColor Green
    }
    Get-ChildItem $outputDir -Filter "*.exe" -ErrorAction SilentlyContinue | ForEach-Object {
        Write-Host "  - $($_.Name) ($([math]::Round($_.Length / 1MB, 2)) MB)" -ForegroundColor Green
    }
}
