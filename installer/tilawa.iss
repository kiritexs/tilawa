; Tilawa installer (Inno Setup 6, https://jrsoftware.org/isinfo.php).
;
; Build the app first, then compile this script:
;   flutter build windows --release
;   "C:\Program Files (x86)\Inno Setup 6\ISCC.exe" installer\tilawa.iss
; or simply run installer\build.ps1, which does both.
; Output: installer\Output\Tilawa-Setup-<version>.exe
;
; Installs per user only (no admin prompt) under
; %LOCALAPPDATA%\Programs\Tilawa, so Tilawa can update itself in place
; without elevation: the updater (app_self_update) runs this setup silently
; with /UPDATE, and only for an install it recognises as this per-user one.

#define AppName "Tilawa"
#define AppVersion GetVersionNumbersString("..\build\windows\x64\runner\Release\tilawa.exe")
#define AppExe "tilawa.exe"
#define Publisher "Kiritex"
; Windows app identity; must match kAppUserModelId in windows/runner/main.cpp.
#define AppUserModelId "Kiritex.Tilawa"
; Held while Tilawa runs; must match CreateMutexW in windows/runner/main.cpp.
#define AppMutex "Kiritex.Tilawa.SingleInstance"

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
; A newer setup run by hand doesn't tick the first one's boxes again: that
; would bring back a desktop icon or a sign-in start turned off since. An
; unticked box takes nothing away.
UsePreviousTasks=no

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "arabic"; MessagesFile: "compiler:Languages\Arabic.isl"

[CustomMessages]
; The script is saved as UTF-8 with a byte-order mark for this Arabic line.
english.QuitTilawa=Tilawa is still running. Quit it from its tray icon (Quit), then click OK.
arabic.QuitTilawa=ما زالت تلاوة تعمل. أغلقها من أيقونتها في شريط المهام («إنهاء»)، ثم انقر «موافق».

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked
Name: "autostart"; Description: "Start Tilawa with Windows (in the tray)"; GroupDescription: "Startup:"; Flags: unchecked

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\LICENSE"; DestDir: "{app}"; DestName: "LICENSE.txt"; Flags: ignoreversion
Source: "..\THIRD_PARTY_NOTICES.md"; DestDir: "{app}"; Flags: ignoreversion
; Where the notices' links point.
Source: "..\assets\fonts\*.txt"; DestDir: "{app}\assets\fonts"; Flags: ignoreversion

[Icons]
; AppUserModelID matches the one the app sets at startup
; (windows/runner/main.cpp), so Windows ties the window, the taskbar and
; the media flyout to these shortcuts and their name.
Name: "{group}\{#AppName}"; Filename: "{app}\{#AppExe}"; AppUserModelID: "{#AppUserModelId}"
; Not on an update: Inno repeats the choices of the first setup, which would
; bring back an icon deleted since.
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; AppUserModelID: "{#AppUserModelId}"; Tasks: desktopicon; Check: not HasSwitch('/UPDATE')

[Registry]
; The same value Tilawa writes from Settings → "Start with Windows", so the
; app's switch shows it as on. Removed on uninstall either way. Not on an
; update: it would turn a switch the person has turned off back on.
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: string; ValueName: "Tilawa"; ValueData: """{app}\{#AppExe}"" --autostart"; Tasks: autostart; Flags: uninsdeletevalue; Check: not HasSwitch('/UPDATE')
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueName: "Tilawa"; Flags: dontcreatekey uninsdeletevalue

[Run]
Filename: "{app}\{#AppExe}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent
; After a silent update the updater started: reopen Tilawa.
Filename: "{app}\{#AppExe}"; Flags: nowait; Check: ShouldRelaunch

[UninstallRun]
; Stop the tray app so its files can be removed.
Filename: "{sys}\taskkill.exe"; Parameters: "/f /im {#AppExe}"; Flags: runhidden; RunOnceId: "StopTilawa"

[Code]
function HasSwitch(const Name: String): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 1 to ParamCount do
    if CompareText(ParamStr(I), Name) = 0 then
      Result := True;
end;

// /UPDATE: started by Tilawa's updater, which quits Tilawa; /NORELAUNCH:
// the update runs while Tilawa quits for good, so don't reopen it.
function ShouldRelaunch: Boolean;
begin
  Result := HasSwitch('/UPDATE') and not HasSwitch('/NORELAUNCH');
end;

var
  Installed: Boolean;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssPostInstall then
    Installed := True;
end;

// A silent update that fails (a locked file, a full disk) says nothing, and
// Tilawa has quit for it: open the Tilawa that's there.
procedure DeinitializeSetup;
var
  Dir: String;
  Code: Integer;
begin
  if Installed or not ShouldRelaunch or CheckForMutexes('{#AppMutex}') then
    Exit;
  if RegQueryStringValue(HKCU, ExpandConstant('Software\Microsoft\Windows\CurrentVersion\Uninstall\{#emit SetupSetting("AppId")}_is1'), 'InstallLocation', Dir) then
    Exec(AddBackslash(Dir) + '{#AppExe}', '', Dir, SW_SHOWNORMAL, ewNoWait, Code);
end;

// An update waits (up to 60 seconds) for Tilawa to finish quitting, so it
// saves its settings itself. A setup run by hand asks the person to quit
// Tilawa: its close button only hides it to the tray, so Windows can't
// close it and CloseApplications would wait about 30 s, then kill it. A
// silent setup run by hand still relies on CloseApplications.
function InitializeSetup: Boolean;
var
  Waited: Integer;
begin
  Result := True;
  if not HasSwitch('/UPDATE') then
  begin
    if WizardSilent then
      Exit;
    while CheckForMutexes('{#AppMutex}') do
      if MsgBox(CustomMessage('QuitTilawa'), mbInformation, MB_OKCANCEL) = IDCANCEL then
      begin
        Result := False;
        Exit;
      end;
    Exit;
  end;
  Waited := 0;
  while CheckForMutexes('{#AppMutex}') do
  begin
    if Waited >= 120 then
    begin
      Result := False;
      Exit;
    end;
    Sleep(500);
    Waited := Waited + 1;
  end;
end;
