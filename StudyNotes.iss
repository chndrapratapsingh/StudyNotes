#define AppVersion "1.0.0-rc.2"
[Setup]
AppId=StudyNotesDesktopPlanner
AppName=StudyNotes
AppVersion={#AppVersion}
DefaultDirName={localappdata}\GateDesktopTracker
DefaultGroupName=StudyNotes
PrivilegesRequired=lowest
OutputDir=dist
OutputBaseFilename=StudyNotes-Setup
SetupIconFile=StudyNotes.ico
UninstallDisplayIcon={app}\StudyNotes.ico
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
MinVersion=10.0
[Tasks]
Name: desktopicon; Description: "Create a desktop shortcut"; Flags: unchecked
Name: startup; Description: "Start StudyNotes when I sign in"; Flags: unchecked
[Files]
Source: "Tracker.ps1"; DestDir: "{app}"; Flags: ignoreversion
Source: "Schedule.ps1"; DestDir: "{app}"; Flags: ignoreversion
Source: "Launch.vbs"; DestDir: "{app}"; Flags: ignoreversion
Source: "StudyNotes.ico"; DestDir: "{app}"; Flags: ignoreversion
Source: "README.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "PRIVACY.md"; DestDir: "{app}"; Flags: ignoreversion
[InstallDelete]
Type: files; Name: "{userstartup}\GATE Desktop Tracker.lnk"
Type: files; Name: "{userstartup}\StudyNotes.lnk"
[Icons]
Name: "{group}\StudyNotes"; Filename: "{sys}\wscript.exe"; Parameters: """{app}\Launch.vbs"""; IconFilename: "{app}\StudyNotes.ico"
Name: "{userdesktop}\StudyNotes"; Filename: "{sys}\wscript.exe"; Parameters: """{app}\Launch.vbs"""; IconFilename: "{app}\StudyNotes.ico"; Tasks: desktopicon
Name: "{userstartup}\StudyNotes"; Filename: "{sys}\wscript.exe"; Parameters: """{app}\Launch.vbs"""; IconFilename: "{app}\StudyNotes.ico"; Tasks: startup
[Run]
Filename: "{sys}\wscript.exe"; Parameters: """{app}\Launch.vbs"""; Description: "Launch StudyNotes"; Flags: postinstall nowait skipifsilent
