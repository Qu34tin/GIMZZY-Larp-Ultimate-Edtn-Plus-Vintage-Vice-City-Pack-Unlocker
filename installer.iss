[Setup]
AppName=Gimzzy Ultimate & Vintage Installer
AppVersion=1.5.0
AppPublisher=Gimzzy Team
DefaultDirName={autopf}\GimzzyUnlocker
DefaultGroupName=Gimzzy Unlocker
OutputDir=.
OutputBaseFilename=GimzzyUnlockerInstaller
Compression=lzma
SolidCompression=yes
WizardStyle=modern
DisableDirPage=yes
DisableProgramGroupPage=yes

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Files]
Source: "Installer.ps1"; DestDir: "{app}"
Source: "InstallerCore.ps1"; DestDir: "{app}"
Source: "xinput1_4.dll"; DestDir: "{app}"
Source: "Experimental XInput Proxy\BetaInstallerCore.ps1"; DestDir: "{app}\Experimental XInput Proxy"
Source: "Experimental XInput Proxy\xinput1_4.dll"; DestDir: "{app}\Experimental XInput Proxy"
Source: "Controller Diagnostic\CheckController.ps1"; DestDir: "{app}\Controller Diagnostic"
Source: "Controller Diagnostic\Check controller.cmd"; DestDir: "{app}\Controller Diagnostic"

[Icons]
Name: "{group}\Gimzzy Ultimate & Vintage Installer"; Filename: "{app}\Installer.ps1"; WorkingDir: "{app}"

[Run]
Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -STA -ExecutionPolicy Bypass -File ""{app}\Installer.ps1"""; WorkingDir: "{app}"; Description: "Launch Gimzzy Ultimate & Vintage Installer"; Flags: postinstall skipifsilent
