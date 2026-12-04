Unicode true
RequestExecutionLevel user
SetCompressor /SOLID zlib
!include "MUI2.nsh"
!include "LogicLib.nsh"
!include "x64.nsh"
Name "MacBridge"
OutFile "${OUTPUT}"
InstallDir "$LOCALAPPDATA\Programs\MacBridge"
InstallDirRegKey HKCU "Software\MacBridge\Receiver" "InstallDir"
!define MUI_ABORTWARNING
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_LICENSE "${ROOT}\LICENSE"
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "Turkish"

Function .onInit
    ${IfNot} ${RunningX64}
        MessageBox MB_ICONSTOP "Bu paket Windows x64 içindir."
        Abort
    ${EndIf}
FunctionEnd

Section "MacBridge"
    SetShellVarContext current
    SetRegView 64
    SetOutPath "$INSTDIR"
    File /r "${PAYLOAD}\*"
    IfErrors 0 +3
        MessageBox MB_ICONSTOP "Dosyalar kopyalanamadı. Açık MacBridge'i kapatıp yeniden deneyin."
        Abort
    WriteUninstaller "$INSTDIR\Uninstall.exe"
    CreateDirectory "$SMPROGRAMS\MacBridge"
    CreateShortCut "$SMPROGRAMS\MacBridge\MacBridge.lnk" "$INSTDIR\MacBridge.Receiver.exe"
    WriteRegStr HKCU "Software\MacBridge\Receiver" "InstallDir" "$INSTDIR"
    WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\MacBridge" "DisplayName" "MacBridge"
    WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\MacBridge" "DisplayVersion" "${VERSION}"
    WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\MacBridge" "Publisher" "MacBridge contributors"
    WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\MacBridge" "UninstallString" '$"$INSTDIR\Uninstall.exe$"'
    WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\MacBridge" "QuietUninstallString" '$"$INSTDIR\Uninstall.exe$" /S'
    WriteRegDWORD HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\MacBridge" "NoModify" 1
    WriteRegDWORD HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\MacBridge" "NoRepair" 1
SectionEnd

Section "Uninstall"
    SetShellVarContext current
    SetRegView 64
    ; Only delete files shipped by this installer; preserve unknown files and pairing.
    !include "${REMOVEFILES}"
    Delete "$INSTDIR\Uninstall.exe"
    Delete "$SMPROGRAMS\MacBridge\MacBridge.lnk"
    RMDir "$SMPROGRAMS\MacBridge"
    DeleteRegKey HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\MacBridge"
    DeleteRegKey HKCU "Software\MacBridge\Receiver"
    RMDir "$INSTDIR"
SectionEnd
