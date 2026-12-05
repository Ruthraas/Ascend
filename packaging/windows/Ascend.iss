#ifndef AscendVersion
  #error AscendVersion is required
#endif
#ifndef AscendExecutable
  #error AscendExecutable is required
#endif
#ifndef AscendAppId
  #define AscendAppId "Ascend-7a0a88f8-5b5c-4c87-a9eb-f489b8e1c33f"
#endif

[Setup]
AppId={#AscendAppId}
AppName=Ascend
AppVersion={#AscendVersion}
AppPublisher=Ascend
AppPublisherURL=https://github.com/Ruthraas/Ascend
DefaultDirName={localappdata}\Programs\Ascend
DefaultGroupName=Ascend
DisableProgramGroupPage=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.22000
PrivilegesRequired=lowest
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
UninstallDisplayIcon={app}\Ascend.exe
OutputBaseFilename=Ascend-{#AscendVersion}-windows-x64-setup

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "brazilianportuguese"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"

[Files]
Source: "{#AscendExecutable}"; DestDir: "{app}"; DestName: "Ascend.exe"; Flags: ignoreversion

#ifndef AscendSmoke
[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Icons]
Name: "{group}\Ascend"; Filename: "{app}\Ascend.exe"; WorkingDir: "{app}"
Name: "{userdesktop}\Ascend"; Filename: "{app}\Ascend.exe"; WorkingDir: "{app}"; Tasks: desktopicon
#endif
