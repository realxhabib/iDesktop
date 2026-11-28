; Inno Setup script for iDesktop-Setup.exe: a per-user install (no admin) of the PyInstaller build
; in dist\iDesktop. Run through packaging\build.ps1, which passes /DAppVersion=<version>.

#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif

[Setup]
AppId={{C88C8B9F-C5F0-4D76-8C35-018DFD0AEC48}
AppName=iDesktop
AppVersion={#AppVersion}
AppVerName=iDesktop {#AppVersion}
AppPublisher=iDesktop
AppPublisherURL=https://github.com/realxhabib/iDesktop
AppSupportURL=https://github.com/realxhabib/iDesktop/issues
AppUpdatesURL=https://github.com/realxhabib/iDesktop/releases
AppComments=Mirror and control your iPhone from Windows
PrivilegesRequired=lowest
DefaultDirName={autopf}\iDesktop
DisableProgramGroupPage=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.17763
OutputDir=..\dist
OutputBaseFilename=iDesktop-Setup
SetupIconFile=..\assets\idesktop.ico
UninstallDisplayIcon={app}\iDesktop.exe
UninstallDisplayName=iDesktop
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes
RestartApplications=no

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[InstallDelete]
; An update replaces the whole bundle, so no stale modules from the old version linger.
Type: filesandordirs; Name: "{app}\_internal"

[Files]
Source: "..\dist\iDesktop\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\iDesktop"; Filename: "{app}\iDesktop.exe"; Comment: "Mirror and control your iPhone"
Name: "{autodesktop}\iDesktop"; Filename: "{app}\iDesktop.exe"; Comment: "Mirror and control your iPhone"; Tasks: desktopicon

[Run]
Filename: "{app}\iDesktop.exe"; Description: "{cm:LaunchProgram,iDesktop}"; Flags: nowait postinstall skipifsilent

[UninstallRun]
; The stream and helper processes are iDesktop-cli.exe; settings in %APPDATA%\iDesktop are kept.
Filename: "{sys}\taskkill.exe"; Parameters: "/F /T /IM iDesktop.exe /IM iDesktop-cli.exe"; Flags: runhidden; RunOnceId: "StopiDesktop"
