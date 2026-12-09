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
!define MUI_ICON "${ROOT}\windows\Resources\AppIcon.ico"
!define MUI_UNICON "${ROOT}\windows\Resources\AppIcon.ico"
!define MUI_LANGDLL_REGISTRY_ROOT "HKCU"
!define MUI_LANGDLL_REGISTRY_KEY "Software\MacBridge\Receiver"
!define MUI_LANGDLL_REGISTRY_VALUENAME "InstallerLanguage"
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_LICENSE "${ROOT}\LICENSE"
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"
!insertmacro MUI_LANGUAGE "Turkish"
LangString UnsupportedArchitecture ${LANG_ENGLISH} "This package requires Windows x64."
LangString UnsupportedArchitecture ${LANG_TURKISH} "Bu paket Windows x64 içindir."
LangString CopyFailed ${LANG_ENGLISH} "Could not copy files. Close MacBridge and try again."
LangString CopyFailed ${LANG_TURKISH} "Dosyalar kopyalanamadı. Açık MacBridge'i kapatıp yeniden deneyin."

Function .onInit
    SetRegView 64
    StrCpy $LANGUAGE ${LANG_ENGLISH}
    !insertmacro MUI_LANGDLL_DISPLAY
    ${IfNot} ${RunningX64}
        MessageBox MB_ICONSTOP "$(UnsupportedArchitecture)"
        Abort
    ${EndIf}
FunctionEnd

Function un.onInit
    SetRegView 64
    !insertmacro MUI_UNGETLANGUAGE
FunctionEnd

Section "MacBridge"
    SetShellVarContext current
    SetRegView 64
    SetOutPath "$INSTDIR"
    File /r "${PAYLOAD}\*"
    IfErrors 0 +3
        MessageBox MB_ICONSTOP "$(CopyFailed)"
        Abort
    WriteUninstaller "$INSTDIR\Uninstall.exe"
    CreateDirectory "$SMPROGRAMS\MacBridge"
    CreateShortCut "$SMPROGRAMS\MacBridge\MacBridge.lnk" "$INSTDIR\MacBridge.Receiver.exe" "" "$INSTDIR\MacBridge.Receiver.exe" 0
    WriteRegStr HKCU "Software\MacBridge\Receiver" "InstallDir" "$INSTDIR"
    WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\MacBridge" "DisplayName" "MacBridge"
    WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\MacBridge" "DisplayVersion" "${VERSION}"
    WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\MacBridge" "DisplayIcon" '$"$INSTDIR\MacBridge.Receiver.exe$",0'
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
