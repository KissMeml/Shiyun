; Shiyun installer script (NSIS 3.x, Unicode).
; VERSION, DIST_DIR and OUT_FILE are passed by the build script / GitHub Actions.
Unicode True
ManifestDPIAware true
SetCompressor /SOLID lzma

!include "MUI2.nsh"

!ifndef VERSION
  !define VERSION "0.1.0"
!endif
!ifndef DIST_DIR
  !define DIST_DIR "."
!endif
!ifndef OUT_FILE
  !define OUT_FILE "Shiyun-${VERSION}-x64-Setup.exe"
!endif

!define APP_NAME "Shiyun"
!define APP_EXE "Shiyun.exe"
!define APP_PUBLISHER "Shiyun"
!define UNINST_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\Shiyun"

Name "${APP_NAME} ${VERSION}"
Caption "${APP_NAME} ${VERSION} Setup"
OutFile "${OUT_FILE}"
InstallDir "$LOCALAPPDATA\Programs\Shiyun"
InstallDirRegKey HKCU "${UNINST_KEY}" "InstallLocation"
RequestExecutionLevel user

!define MUI_ICON "${DIST_DIR}\resources\icon.ico"
!define MUI_UNICON "${DIST_DIR}\resources\icon.ico"
!define MUI_ABORTWARNING
!define MUI_WELCOMEPAGE_TITLE "Welcome to ${APP_NAME} ${VERSION}"
!define MUI_WELCOMEPAGE_TEXT "This wizard installs ${APP_NAME} ${VERSION}, a local cloud-drive link resolver and downloader with the TurboDL native engine.$\r$\n$\r$\nYour accounts, settings and download history are preserved when upgrading.$\r$\n$\r$\nClick Next to continue."
!define MUI_DIRECTORYPAGE_TEXT_TOP "Choose the folder where ${APP_NAME} should be installed."
!define MUI_FINISHPAGE_TITLE "${APP_NAME} ${VERSION} is ready"
!define MUI_FINISHPAGE_TEXT "${APP_NAME} ${VERSION} was installed successfully."
!define MUI_FINISHPAGE_RUN "$INSTDIR\${APP_EXE}"
!define MUI_FINISHPAGE_RUN_TEXT "Launch ${APP_NAME}"

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"

Section "Shiyun (required)" SecMain
  SectionIn RO
  DetailPrint "Closing running ${APP_NAME}..."
  nsExec::Exec 'taskkill /IM ${APP_EXE}'
  Pop $0
  Sleep 300
  nsExec::Exec 'taskkill /F /IM ${APP_EXE} /T'
  Pop $0
  Sleep 300

  SetOutPath "$INSTDIR"
  SetOverwrite on
  File "${DIST_DIR}\${APP_EXE}"
  File "${DIST_DIR}\*.dll"
  SetOutPath "$INSTDIR\resources"
  File "${DIST_DIR}\resources\*.*"

  WriteUninstaller "$INSTDIR\uninstall.exe"

  CreateDirectory "$SMPROGRAMS\${APP_NAME}"
  CreateShortCut "$SMPROGRAMS\${APP_NAME}\${APP_NAME}.lnk" "$INSTDIR\${APP_EXE}" "" "$INSTDIR\resources\icon.ico"
  CreateShortCut "$SMPROGRAMS\${APP_NAME}\Uninstall ${APP_NAME}.lnk" "$INSTDIR\uninstall.exe"
  CreateShortCut "$DESKTOP\${APP_NAME}.lnk" "$INSTDIR\${APP_EXE}" "" "$INSTDIR\resources\icon.ico"

  WriteRegStr HKCU "${UNINST_KEY}" "DisplayName" "${APP_NAME}"
  WriteRegStr HKCU "${UNINST_KEY}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKCU "${UNINST_KEY}" "Publisher" "${APP_PUBLISHER}"
  WriteRegStr HKCU "${UNINST_KEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${UNINST_KEY}" "DisplayIcon" "$INSTDIR\resources\icon.ico"
  WriteRegStr HKCU "${UNINST_KEY}" "UninstallString" '"$INSTDIR\uninstall.exe"'
  WriteRegDWORD HKCU "${UNINST_KEY}" "NoModify" 1
  WriteRegDWORD HKCU "${UNINST_KEY}" "NoRepair" 1
SectionEnd

Section "Uninstall"
  nsExec::Exec 'taskkill /IM ${APP_EXE}'
  Pop $0
  Sleep 300
  nsExec::Exec 'taskkill /F /IM ${APP_EXE} /T'
  Pop $0
  Sleep 300

  Delete "$DESKTOP\${APP_NAME}.lnk"
  Delete "$SMPROGRAMS\${APP_NAME}\${APP_NAME}.lnk"
  Delete "$SMPROGRAMS\${APP_NAME}\Uninstall ${APP_NAME}.lnk"
  RMDir "$SMPROGRAMS\${APP_NAME}"

  RMDir /r "$INSTDIR\resources"
  Delete "$INSTDIR\*.dll"
  Delete "$INSTDIR\uninstall.exe"
  Delete "$INSTDIR\${APP_EXE}"
  Delete "$INSTDIR\${APP_EXE}.old"
  RMDir "$INSTDIR"

  DeleteRegKey HKCU "${UNINST_KEY}"
SectionEnd
