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
; It would end the app without asking about unsaved changes. `PrepareToInstall` asks to close it instead.
CloseApplications=no

[Files]
Source: "{#Folder}\*"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\bloodtable"; Filename: "{app}\bloodtable.exe"

[Run]
Filename: "{app}\bloodtable.exe"; Description: "Start bloodtable"; Flags: nowait postinstall skipifsilent

[Code]
const
  CloseFirst = 'bloodtable is open. Close it, and try again.';

// Windows lets nobody write to a program that runs.
function IsOpen: Boolean;
var
  Name: String;
begin
  Result := False;
  Name := ExpandConstant('{app}\bloodtable.exe');
  if FileExists(Name) then
    try
      TFileStream.Create(Name, fmOpenReadWrite or fmShareDenyNone).Free;
    except
      Result := True;
    end;
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
begin
  if IsOpen then Result := CloseFirst;
end;

function InitializeUninstall: Boolean;
begin
  Result := not IsOpen;
  if not Result then SuppressibleMsgBox(CloseFirst, mbError, MB_OK, IDOK);
end;
