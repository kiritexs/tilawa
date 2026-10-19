; Tilawa installer (Inno Setup 6, https://jrsoftware.org/isinfo.php).
;
; Build the app first, then compile this script:
;   flutter build windows --release
;   "C:\Program Files (x86)\Inno Setup 6\ISCC.exe" installer\tilawa.iss
; or simply run installer\build.ps1, which does both.
; Output: installer\Output\Tilawa-Setup-<version>.exe
;
; Installs per user (no admin prompt) under %LOCALAPPDATA%\Programs\Tilawa,
; so Tilawa can update itself in place later without elevation.

#define AppName "Tilawa"
#define AppVersion GetVersionNumbersString("..\build\windows\x64\runner\Release\tilawa.exe")
#define AppExe "tilawa.exe"
#define Publisher "Kiritex"
; Windows app identity; must match kAppUserModelId in windows/runner/main.cpp.
#define AppUserModelId "Kiritex.Tilawa"

[Setup]
; Never change AppId: Windows uses it to recognise upgrades.
AppId={{6E0C5A4B-7F1D-4D2B-9B8E-3A1F5C2D7E90}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher={#Publisher}
AppPublisherURL=https://kiritex.com
AppCopyright=Copyright (C) 2026 Kiritex
DefaultDirName={localappdata}\Programs\{#AppName}
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.17763
LicenseFile=..\LICENSE
SetupIconFile=..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#AppExe}
UninstallDisplayName={#AppName}
OutputDir=Output
OutputBaseFilename=Tilawa-Setup-{#AppVersion}
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
; Close a running Tilawa (it lives in the tray) before replacing files.
CloseApplications=force
RestartApplications=no

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "arabic"; MessagesFile: "compiler:Languages\Arabic.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked
Name: "autostart"; Description: "Start Tilawa with Windows (in the tray)"; GroupDescription: "Startup:"; Flags: unchecked

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\LICENSE"; DestDir: "{app}"; DestName: "LICENSE.txt"; Flags: ignoreversion
Source: "..\THIRD_PARTY_NOTICES.md"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
; AppUserModelID matches the one the app sets at startup
; (windows/runner/main.cpp), so Windows ties the window, the taskbar and
; the media flyout to these shortcuts and their name.
Name: "{group}\{#AppName}"; Filename: "{app}\{#AppExe}"; AppUserModelID: "{#AppUserModelId}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; AppUserModelID: "{#AppUserModelId}"; Tasks: desktopicon

[Registry]
; The same value Tilawa writes from Settings → "Start with Windows", so the
; app's switch shows it as on. Removed on uninstall either way.
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: string; ValueName: "Tilawa"; ValueData: """{app}\{#AppExe}"" --autostart"; Tasks: autostart; Flags: uninsdeletevalue
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueName: "Tilawa"; Flags: dontcreatekey uninsdeletevalue

[Run]
Filename: "{app}\{#AppExe}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent

[UninstallRun]
; Stop the tray app so its files can be removed.
Filename: "{sys}\taskkill.exe"; Parameters: "/f /im {#AppExe}"; Flags: runhidden; RunOnceId: "StopTilawa"
