; SPDX-License-Identifier: GPL-3.0-or-later
; Windows installer of HamMemo. build_windows.bat calls it with:
;   ISCC /DAppVersion=1.0.0 /DSourceDir=<deployed folder> /DOutputDir=<dist> hammemo.iss

#ifndef AppVersion
  #error Pass /DAppVersion=x.y.z
#endif
#ifndef SourceDir
  #error Pass /DSourceDir=folder holding hammemo.exe and its Qt files
#endif
#ifndef OutputDir
  #define OutputDir "."
#endif

[Setup]
; Never change AppId: it is how Windows recognises an update.
AppId={{D34AB7CE-413D-4ADD-A53A-D7921472E8C0}
AppName=HamMemo
AppVersion={#AppVersion}
AppVerName=HamMemo {#AppVersion}
AppPublisher=SDR++ Community
DefaultDirName={autopf}\HamMemo
DefaultGroupName=HamMemo
DisableProgramGroupPage=yes
UninstallDisplayIcon={app}\hammemo.exe
SetupIconFile=hammemo.ico
LicenseFile=..\..\LICENSE
OutputDir={#OutputDir}
OutputBaseFilename=HamMemo-{#AppVersion}-windows-x64-setup
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
; Qt 6 needs Windows 10 1809 or later.
MinVersion=10.0.17763
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
; Installs for everyone with administrator rights, or for the current user without them.
PrivilegesRequired=admin
PrivilegesRequiredOverridesAllowed=dialog
CloseApplications=yes

[Languages]
Name: "french"; MessagesFile: "compiler:Languages\French.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[InstallDelete]
; Files of an older Qt version must not stay next to the new ones. User data is in AppData.
Type: filesandordirs; Name: "{app}\qml"
Type: filesandordirs; Name: "{app}\platforms"

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Excludes: "portable.txt"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\HamMemo"; Filename: "{app}\hammemo.exe"
Name: "{autodesktop}\HamMemo"; Filename: "{app}\hammemo.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\hammemo.exe"; Description: "{cm:LaunchProgram,HamMemo}"; Flags: nowait postinstall skipifsilent
