# ElectraDesk Installers

Scripts et configurations pour créer les installateurs ElectraDesk sur Windows, Linux et macOS.

## Informations application

- **Nom:** ElectraDesk
- **Version:** 1.0.0
- **Éditeur:** MONTHE NETWORK
- **Site:** https://monthenetwork.com
- **Description:** Logiciel de gestion de boutique électronique

## Emplacement des données

Au premier lancement, ElectraDesk crée ses données sur le disque du système d'exploitation :
- **Windows** : `C:\ProgramData\ElectraDesk\` (base de données, logo, exports)
- Données **hors** du dossier Documents utilisateur

## Désinstallation

Lors de la désinstallation :
1. Une page de feedback s'ouvre dans le navigateur (questionnaire HTML)
2. L'application est supprimée
3. Les données (`C:\ProgramData\ElectraDesk\`) sont supprimées

**Configurer le feedback** : Éditer `uninstall_survey.html`, remplacer `YOUR_FORM_ID` par votre ID Formspree (https://formspree.io). Les réponses seront envoyées à votre email.

## Windows

### Build Prerequisites

1. **Flutter** – Build the Windows release first:
   ```powershell
   flutter build windows --release
   ```

2. **Inno Setup** (for .exe installer) – Download from [jrsoftware.org](https://jrsoftware.org/isdl.php)

### Output Files

| Script | Output | Description |
|--------|--------|-------------|
| `create_portable.ps1` | `Output/electradesk_portable_v1.0.0.zip` | Package ZIP portable |
| `create_installer.ps1` | `Output/ElectraDesk-Setup-v1.0.0.exe` | Archive auto-extractible (7-Zip) |
| `setup.iss` | `../dist/ElectraDesk-Setup-1.0.0.exe` | Installateur Inno Setup complet |

### Creating the Portable ZIP

```powershell
.\installer\create_portable.ps1
```

Crée `installer\Output\electradesk_portable_v1.0.0.zip` contenant:
- electradesk.exe
- All required DLLs (including flutter_windows.dll, plugins)
- data folder (Flutter assets)
- README.txt
- LAUNCH.bat

### Creating the Setup Installer

**Option A: Inno Setup (recommended)**

1. Install Inno Setup
2. Open `installer\setup.iss` in Inno Setup Compiler
3. Build → Compile (or run `iscc installer\setup.iss` from desktop folder)

**Option B: 7-Zip self-extracting**

```powershell
.\installer\create_installer.ps1
```

Requires 7-Zip installed. Creates a self-extracting archive.

### Icon Conversion

To regenerate the Windows app icon from the logo:

```powershell
.\installer\convert_icon.ps1       # Using ImageMagick
.\installer\convert_icon_dotnet.ps1  # Using .NET (fallback)
```

Logo source: `assets\logo\logo.png`  
Output: `windows\runner\resources\app_icon.ico`

## Linux

- **Tool:** dpkg-deb
- **Script:** `linux/build_deb.sh`
- **Usage:** Run `./installer/linux/build_deb.sh` from desktop folder
- **Requirements:** Flutter, dpkg-deb

## macOS

- **Tool:** create-dmg
- **Script:** `macos/build_dmg.sh`
- **Usage:** Run `./installer/macos/build_dmg.sh` from desktop folder
- **Requirements:** Flutter, create-dmg (`brew install create-dmg`)

## Legal Documents

- `LICENSE_en.rtf` – EULA shown during Windows installation when **English** is selected
- `LICENSE_fr.rtf` – EULA shown during Windows installation when **French** is selected
- `legal_document/LICENSE.txt` – Plain text license (English)
- `legal_document/LICENSE_fr.txt` – Plain text license (French)
- `legal_document/TERMS_AND_CONDITIONS.txt` – Terms of use (English)
- `legal_document/TERMS_AND_CONDITIONS_fr.txt` – Terms of use (French)

**App integration:** The desktop app reads EULA and Terms from `assets/legal/` (eula_en.txt, eula_fr.txt, terms_en.txt, terms_fr.txt). These must match the content in `legal_document/`. The app displays the document in the user's selected app language.

## Version Updates

When releasing a new version, update the version in:

- `pubspec.yaml` (version: x.y.z+n)
- `lib/core/config/env_config.dart` (si utilisé)
- `installer/setup.iss` (#define MyAppVersion)
- `installer/create_portable.ps1` ($version)
- `installer/create_installer.ps1` ($version)
- `installer/linux/build_deb.sh` (VERSION=)
- `installer/macos/build_dmg.sh` (if version is referenced)
