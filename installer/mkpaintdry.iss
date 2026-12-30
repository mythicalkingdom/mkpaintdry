; Inno Setup script for Watching Paint Dry.  Build it on Linux with tools/windows-installer.sh,
; which cross-compiles the game first and runs Inno Setup under wine.

#ifndef MyVersion
  #define MyVersion "0.0.0"
#endif
#define MyName "Watching Paint Dry"
#define MyId "mkpaintdry"
#define MyExe "mkpaintdry.exe"
#define Build "..\build\windows\mkpaintdry"

#if !FileExists(SourcePath + Build + "\" + MyExe)
  #error "the Windows build is missing: run tools/windows-installer.sh"
#endif

[Setup]
; the id marks this program for upgrades and the uninstaller: never change it
AppId={{D3313A80-47B5-4ADA-9CB2-A52F7B9A10E5}
AppName={#MyName}
AppVersion={#MyVersion}
AppVerName={#MyName} {#MyVersion}
AppPublisher=mythicalkingdom
AppPublisherURL=https://github.com/mythicalkingdom/mkpaintdry
AppSupportURL=https://github.com/mythicalkingdom/mkpaintdry/issues
AppUpdatesURL=https://github.com/mythicalkingdom/mkpaintdry/releases
DefaultDirName={autopf}\{#MyId}
DefaultGroupName={#MyName}
DisableProgramGroupPage=yes
LicenseFile=..\LICENSE
OutputDir=Output
OutputBaseFilename={#MyId}-{#MyVersion}-setup
SetupIconFile=mkpaintdry.ico
UninstallDisplayIcon={app}\mkpaintdry.ico
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
; 64 bit Windows only
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
; a per user install by default (no administrator needed); the dialog lets the user choose all users
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "Create a &desktop shortcut"; Flags: unchecked

[InstallDelete]
; an upgrade starts with fresh assets, so that a level taken out does not linger
Type: filesandordirs; Name: "{app}\assets"

[Files]
; the game, SDL3, the assets and the licences, as the Windows build lays them out
Source: "{#Build}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs
Source: "mkpaintdry.ico"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\README.md"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\{#MyName}"; Filename: "{app}\{#MyExe}"; IconFilename: "{app}\mkpaintdry.ico"; WorkingDir: "{app}"
Name: "{autodesktop}\{#MyName}"; Filename: "{app}\{#MyExe}"; IconFilename: "{app}\mkpaintdry.ico"; WorkingDir: "{app}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#MyExe}"; Description: "Start {#MyName}"; Flags: nowait postinstall skipifsilent
