[Setup]
AppName=DMAG Studio
AppVersion=1.1.0
AppPublisher=DMAG 3D
AppPublisherURL=https://www.instagram.com/d_mag_3d
AppSupportURL=mailto:dmagwholesale@gmail.com
DefaultDirName={pf}\DMAG Studio
DefaultGroupName=DMAG Studio
OutputDir=.\Output
OutputBaseFilename=DMAGStudio_v1_1_0_x64
Compression=lzma2
SolidCompression=yes
PrivilegesRequired=admin
AllowNoIcons=yes
LicenseFile=LICENSE.txt
WizardStyle=modern

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Files]
Source: "vcredist_x64.exe"; DestDir: "{tmp}"; Flags: deleteafterinstall
Source: "D:\Project\DMAGStudio\build\Release\bin\DMAGStudio.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "D:\Project\DMAGStudio\build\Release\bin\*.dll"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs
Source: "D:\Project\DMAGStudio\resources\*"; DestDir: "{app}\resources"; Flags: ignoreversion recursesubdirs
Source: "LICENSE.txt"; DestDir: "{app}"; Flags: ignoreversion

[Run]
Filename: "{tmp}\vcredist_x64.exe"; Parameters: "/quiet /norestart"; StatusMsg: "Installing Microsoft Visual C++ Runtime..."; Flags: waituntilterminated hidewizard
Filename: "{app}\DMAGStudio.exe"; Description: "Launch DMAG Studio"; Flags: postinstall nowait skipifsilent

[Icons]
Name: "{group}\DMAG Studio"; Filename: "{app}\DMAGStudio.exe"; WorkingDir: "{app}"
Name: "{group}\Uninstall DMAG Studio"; Filename: "{uninstallexe}"
Name: "{commondesktop}\DMAG Studio"; Filename: "{app}\DMAGStudio.exe"; WorkingDir: "{app}"

[Registry]
Root: HKA; Subkey: "Software\DMAG3D\DMAGStudio"; ValueType: string; ValueName: "Version"; ValueData: "1.1.0"; Flags: createvalueifdoesntexist

[UninstallDelete]
Type: dirifempty; Name: "{app}"

[Code]
procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if CurUninstallStep = usPostUninstall then
  begin
    if DirExists(ExpandConstant('{app}')) then
      DelTree(ExpandConstant('{app}'), True, True, True);
  end;
end;