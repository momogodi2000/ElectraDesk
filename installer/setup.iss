; ElectraDesk - Inno Setup Script
; Generates a Windows installer for ElectraDesk
; Requires Inno Setup 6.x (https://jrsoftware.org/isinfo.php)

#define MyAppName "ElectraDesk"
#define MyAppVersion "1.0.0"
#define MyAppPublisher "MONTHE NETWORK"
#define MyAppURL "https://monthenetwork.com"
#define MyAppExeName "electradesk.exe"
#define MyAppCopyright "Copyright (C) 2026 MONTHE NETWORK"
; Replace with your Formspree form ID (https://formspree.io) or API endpoint to receive uninstall feedback
[Setup]
AppId={{A3F2B1C4-5D6E-7F8A-9B0C-1D2E3F4A5B6C}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppVerName={#MyAppName} {#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppPublisherURL={#MyAppURL}
AppSupportURL={#MyAppURL}
AppCopyright={#MyAppCopyright}
DefaultDirName={autopf}\{#MyAppName}
DefaultGroupName={#MyAppName}
DisableProgramGroupPage=yes
OutputDir=..\dist
OutputBaseFilename=ElectraDesk-Setup-{#MyAppVersion}
SetupIconFile=..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#MyAppExeName}
Compression=lzma2/ultra64
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.17763
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
CloseApplications=yes
RestartApplications=no

[Languages]
; License shown in installer language: English license when English selected, French when French selected
Name: "english"; MessagesFile: "compiler:Default.isl"; LicenseFile: "LICENSE_en.rtf"
Name: "french"; MessagesFile: "compiler:Languages\French.isl"; LicenseFile: "LICENSE_fr.rtf"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked
Name: "startmenuicon"; Description: "Créer un raccourci dans le menu Démarrer"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "..\build\windows\x64\runner\Release\{#MyAppExeName}"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\build\windows\x64\runner\Release\*.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\build\windows\x64\runner\Release\data\*"; DestDir: "{app}\data"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "uninstall_survey.html"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; Tasks: startmenuicon
Name: "{group}\Désinstaller {#MyAppName}"; Filename: "{uninstallexe}"; Tasks: startmenuicon
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "{cm:LaunchProgram,{#StringChange(MyAppName, '&', '&&')}}"; Flags: nowait postinstall skipifsilent

[UninstallDelete]
; Remove application files
Type: filesandirs; Name: "{app}"
; Remove app data (database, logo, exports) from OS drive (ProgramData)
Type: filesandirs; Name: "{commonappdata}\ElectraDesk"

[Code]
procedure InitializeUninstall;
var
  SurveyPath: String;
begin
  { Open uninstall feedback survey (HTML form) in default browser.
    User fills the form; responses are sent to MONTHE NETWORK email via Formspree.
    Configure: Edit uninstall_survey.html - replace YOUR_FORM_ID with your Formspree form ID. }
  SurveyPath := ExpandConstant('{app}\uninstall_survey.html');
  if FileExists(SurveyPath) then
    ShellExec('open', SurveyPath, '', '', SW_SHOWNORMAL);
end;
