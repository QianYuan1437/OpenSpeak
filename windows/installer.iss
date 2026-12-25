; Inno Setup script for OpenSpeak (built in CI: ISCC /DAppVersion=x.y.z)
#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif

[Setup]
AppId={{6F0B8C9E-3E2A-4C55-9B4D-0E4A3C6D7A11}
AppName=OpenSpeak
AppVersion={#AppVersion}
AppPublisher=QianYuan1437
AppPublisherURL=https://github.com/QianYuan1437/OpenSpeak
DefaultDirName={autopf}\OpenSpeak
DefaultGroupName=OpenSpeak
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
DisableDirPage=no
OutputBaseFilename=OpenSpeak-{#AppVersion}-windows-x64-setup
SetupIconFile=runner\resources\app_icon.ico
UninstallDisplayIcon={app}\openspeak.exe
Compression=lzma2/ultra64
SolidCompression=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
WizardStyle=modern
; Upgrading over a running copy: close it (it would otherwise just hide to
; the tray) so its files can be replaced.
CloseApplications=force
RestartApplications=no

[Languages]
Name: "chinesesimplified"; MessagesFile: "ChineseSimplified.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"
Name: "autostart"; Description: "Start OpenSpeak when I sign in / 开机自动启动"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Dirs]
Name: "{app}\profile"; Flags: uninsneveruninstall

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Excludes: "\profile\*"; Flags: ignoreversion recursesubdirs createallsubdirs
; Explicit, local migration sources are read only at installation time.
; They are never compiled into the setup program or removed on uninstall.
Source: "{code:ImportRoot|IMPORTPROFILE}\*"; DestDir: "{app}\profile"; Flags: external skipifsourcedoesntexist recursesubdirs createallsubdirs onlyifdoesntexist uninsneveruninstall; Check: ImportProfile
Source: "{code:ImportRoot|IMPORTOLLAMA}\*"; DestDir: "{app}\profile\Ollama"; Flags: external skipifsourcedoesntexist recursesubdirs createallsubdirs onlyifdoesntexist uninsneveruninstall; Check: ImportOllama

[Icons]
Name: "{group}\OpenSpeak"; Filename: "{app}\openspeak.exe"
Name: "{autodesktop}\OpenSpeak"; Filename: "{app}\openspeak.exe"; Tasks: desktopicon

[Registry]
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: string; ValueName: "OpenSpeak"; ValueData: """{app}\openspeak.exe"" --hidden"; Flags: uninsdeletevalue; Tasks: autostart

[Run]
Filename: "{app}\openspeak.exe"; Description: "{cm:LaunchProgram,OpenSpeak}"; Flags: nowait postinstall skipifsilent

[Code]
function ImportProfile: Boolean;
var
  Source: String;
begin
  Source := ExpandConstant('{param:IMPORTPROFILE}');
  Result := (Source <> '') and FileExists(AddBackslash(Source) + 'shared_preferences.json');
end;

function ImportOllama: Boolean;
var
  Source: String;
begin
  Source := ExpandConstant('{param:IMPORTOLLAMA}');
  Result := (Source <> '') and FileExists(AddBackslash(Source) + '.openspeak-ollama')
    and FileExists(AddBackslash(Source) + 'ollama.exe');
end;

// Inno Setup estimates external sizes before evaluating per-file checks.
// Never let an absent parameter turn a recursive wildcard into a drive scan.
function ImportRoot(Param: String): String;
begin
  Result := ExpandConstant('{tmp}\openspeak-no-import');
  if (Param = 'IMPORTPROFILE') and ImportProfile then
    Result := ExpandConstant('{param:IMPORTPROFILE}')
  else if (Param = 'IMPORTOLLAMA') and ImportOllama then
    Result := ExpandConstant('{param:IMPORTOLLAMA}');
end;
