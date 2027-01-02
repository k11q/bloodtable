; The installer, which packages.sh makes. It is for one user and needs no administrator. Removing it leaves the settings and passwords.
[Setup]
AppId=io.github.k11q.bloodtable
AppName=bloodtable
AppVersion={#Version}
AppPublisher=k11q
AppPublisherURL=https://github.com/k11q/bloodtable
PrivilegesRequired=lowest
DefaultDirName={autopf}\bloodtable
DisableDirPage=yes
DisableProgramGroupPage=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputBaseFilename=bloodtable-windows-x86_64-setup
SetupIconFile=..\..\app\shell\bloodtable.ico
UninstallDisplayIcon={app}\bloodtable.exe
SolidCompression=yes
WizardStyle=modern

[Files]
Source: "{#Folder}\*"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\bloodtable"; Filename: "{app}\bloodtable.exe"

[Run]
Filename: "{app}\bloodtable.exe"; Description: "Start bloodtable"; Flags: nowait postinstall skipifsilent
