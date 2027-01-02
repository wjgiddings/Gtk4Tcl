; Inno Setup 6 script for Gtk4Tcl (Per-user offline installer, no Admin required)

#define MyAppName "Gtk4Tcl"
#define MyAppVersion "1.2.4"
#define MyAppPublisher "William Giddings"
#define MyAppURL "https://github.com/wjgiddings/Gtk4Tcl"
#define MyAppExeName "Gtk4Tcl.exe"
#define MyStageDir "dist\Gtk4Tcl-1.2.4-win64"

[Setup]
AppId={{8D7B2B5C-2C3B-4E19-9A67-74E2B6B71204}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppPublisherURL={#MyAppURL}
AppSupportURL={#MyAppURL}
DefaultDirName={localappdata}\{#MyAppName}
DefaultGroupName={#MyAppName}
AllowNoIcons=yes
LicenseFile=..\LICENSE
OutputDir=dist
OutputBaseFilename=Gtk4Tcl-{#MyAppVersion}-win64-setup
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
UninstallDisplayIcon={app}\{#MyAppExeName}

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "{#MyStageDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\{#MyAppName} Dashboard"; Filename: "{app}\gtk4tcl-cli.bat"; Parameters: """{app}\Gtk4Tcl_Dashboard.tcl"""; WorkingDir: "{app}"; IconFilename: "{app}\{#MyAppExeName}"
Name: "{group}\{#MyAppName} Console"; Filename: "{app}\gtk4tcl-cli.bat"; WorkingDir: "{app}"
Name: "{group}\{cm:UninstallProgram,{#MyAppName}}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\gtk4tcl-cli.bat"; Parameters: """{app}\Gtk4Tcl_Dashboard.tcl"""; WorkingDir: "{app}"; IconFilename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\gtk4tcl-cli.bat"; Parameters: """{app}\Gtk4Tcl_Dashboard.tcl"""; WorkingDir: "{app}"; Description: "{cm:LaunchProgram,{#StringChange(MyAppName, '&', '&&')}}"; Flags: nowait postinstall skipifsilent

[Code]
function LoadLibraryA(lpLibFileName: AnsiString): THandle;
  external 'LoadLibraryA@kernel32.dll stdcall';
function FreeLibrary(hLibModule: THandle): BOOL;
  external 'FreeLibrary@kernel32.dll stdcall';
function GetProcAddress(hModule: THandle; lpProcName: AnsiString): LongWord;
  external 'GetProcAddress@kernel32.dll stdcall';

function HasVulkan11Support(): Boolean;
var
  hMod: THandle;
  sysPath: AnsiString;
begin
  Result := False;
  sysPath := ExpandConstant('{sys}\vulkan-1.dll');
  hMod := LoadLibraryA(sysPath);
  if hMod <> 0 then
  begin
    try
      Result := (GetProcAddress(hMod, 'vkBindImageMemory2') <> 0);
    finally
      FreeLibrary(hMod);
    end;
  end;
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  errCode: Integer;
begin
  if (CurStep = ssPostInstall) and (not HasVulkan11Support()) then
  begin
    if MsgBox(
      'This PC''s Vulkan runtime (vulkan-1.dll) is missing or older than Vulkan 1.1.' + #13#10 +
      'Gtk4Tcl will still run using the software Cairo renderer, but updating your GPU driver' + #13#10 +
      'or installing the official Vulkan Runtime enables fast hardware acceleration.' + #13#10#13#10 +
      'Open the Vulkan Runtime download page now?',
      mbConfirmation, MB_YESNO
    ) = IDYES then
    begin
      ShellExec('open', 'https://vulkan.lunarg.com/sdk/home', '', '', SW_SHOWNORMAL, ewNoWait, errCode);
    end;
  end;
end;
