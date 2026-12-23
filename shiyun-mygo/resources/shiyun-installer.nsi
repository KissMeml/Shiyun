; 拾云 Shiyun 安装程序（NSIS 3.x / Unicode / 简体中文）
; 由 build-all.ps1 或 GitHub Actions 传入 VERSION、DIST_DIR、OUT_FILE。
; 说明：采用现代中文单窗口安装器（不是传统「下一步 / 下一步」式向导）：
;       同一窗口内完成 选择安装位置 → 立即安装 → 进度显示 → 安装完成，
;       静默安装（/S）同样可用，供便携版以外的自动化场景调用。
Unicode True
ManifestDPIAware true
SetCompressor /SOLID lzma
XPStyle on

!include "MUI2.nsh"
!include "nsDialogs.nsh"
!include "LogicLib.nsh"
!include "WinMessages.nsh"
!include "FileFunc.nsh"

!ifndef VERSION
  !define VERSION "0.1.0"
!endif
!ifndef DIST_DIR
  !define DIST_DIR "."
!endif
!ifndef OUT_FILE
  !define OUT_FILE "Shiyun-${VERSION}-x64-Setup.exe"
!endif

!define APP_NAME "拾云 Shiyun"
!define APP_EXE "Shiyun.exe"
!define APP_PUBLISHER "Shiyun"
!define UNINST_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\Shiyun"
!define UI_FONT "Microsoft YaHei UI"

Name "${APP_NAME} ${VERSION}"
Caption "${APP_NAME} ${VERSION} 安装"
OutFile "${OUT_FILE}"
InstallDir "$LOCALAPPDATA\Programs\Shiyun"
InstallDirRegKey HKCU "${UNINST_KEY}" "InstallLocation"
RequestExecutionLevel user

!define MUI_ICON "${DIST_DIR}\resources\icon.ico"
!define MUI_UNICON "${DIST_DIR}\resources\icon.ico"
!define MUI_ABORTWARNING
!define MUI_ABORTWARNING_TEXT "确定要取消安装 拾云 Shiyun 吗？"

!define MUI_UNCONFIRMPAGE_TEXT_TOP "即将从你的电脑移除 拾云 Shiyun。$\r$\n你的账号、设置与下载记录不会被删除。"
!define MUI_UNCONFIRMPAGE_TEXT_LOCATION "卸载位置："

; 安装器只使用自定义单窗口页面；卸载器沿用 MUI2 的中文确认/进度/完成页
!pragma warning disable 8000 ; 安装逻辑在 PerformInstallCore 中，不使用 instfiles 页面
Page custom SinglePage SinglePageLeave
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_UNPAGE_FINISH
!insertmacro MUI_LANGUAGE "SimpChinese"

Var Dlg
Var PathEdit
Var DesktopCheck
Var FinishLaunchCheck
Var ProgStatus
Var ProgressBar
Var ProgHint
Var DonePath
Var Ctl_OptionsDesc
Var Ctl_PathLabel
Var Ctl_BrowseBtn
Var Ctl_Footer
Var Ctl_DoneTitle
Var Ctl_DoneDesc
Var PageState
Var InstallFailed
Var CreateDesktop
Var FontBody
Var FontSection
Var FontSmall
Var BannerHandle
Var Ctl_Banner
Var Ctl_VerLabel
Var Ctl_OptTitle

Function .onInit
  SetShellVarContext current
  StrCpy $CreateDesktop "1"
  StrCpy $PageState "options"
  ${If} ${Silent}
    Call PerformInstallCore
    Quit
  ${EndIf}
FunctionEnd

Function un.onInit
  SetShellVarContext current
FunctionEnd

; —— 隐藏 MUI 顶部标题栏，让自定义页面铺满整个窗口 ——
Function HideFullWindowChrome
  LockWindow on
  GetDlgItem $0 $HWNDPARENT 1028
  ShowWindow $0 ${SW_HIDE}
  GetDlgItem $0 $HWNDPARENT 1256
  ShowWindow $0 ${SW_HIDE}
  GetDlgItem $0 $HWNDPARENT 1035
  ShowWindow $0 ${SW_HIDE}
  GetDlgItem $0 $HWNDPARENT 1037
  ShowWindow $0 ${SW_HIDE}
  GetDlgItem $0 $HWNDPARENT 1038
  ShowWindow $0 ${SW_HIDE}
  GetDlgItem $0 $HWNDPARENT 1039
  ShowWindow $0 ${SW_HIDE}
  GetDlgItem $0 $HWNDPARENT 1045
  ShowWindow $0 ${SW_NORMAL}
  LockWindow off
FunctionEnd

; —— 状态切换：首页选项 / 安装进度 / 安装完成 ——
Function ShowOptionsState
  ShowWindow $Ctl_OptTitle ${SW_SHOW}
  ShowWindow $Ctl_OptionsDesc ${SW_SHOW}
  ShowWindow $Ctl_PathLabel ${SW_SHOW}
  ShowWindow $PathEdit ${SW_SHOW}
  ShowWindow $Ctl_BrowseBtn ${SW_SHOW}
  ShowWindow $DesktopCheck ${SW_SHOW}
  ShowWindow $Ctl_Footer ${SW_SHOW}

  ShowWindow $ProgStatus ${SW_HIDE}
  ShowWindow $ProgressBar ${SW_HIDE}
  ShowWindow $ProgHint ${SW_HIDE}

  ShowWindow $Ctl_DoneTitle ${SW_HIDE}
  ShowWindow $Ctl_DoneDesc ${SW_HIDE}
  ShowWindow $DonePath ${SW_HIDE}
  ShowWindow $FinishLaunchCheck ${SW_HIDE}

  GetDlgItem $0 $HWNDPARENT 3
  ShowWindow $0 ${SW_HIDE}
  GetDlgItem $0 $HWNDPARENT 2
  ShowWindow $0 ${SW_SHOW}
  GetDlgItem $0 $HWNDPARENT 1
  ShowWindow $0 ${SW_SHOW}
  EnableWindow $0 1
  SendMessage $0 ${WM_SETTEXT} 0 "STR:立即安装(&I)"
FunctionEnd

Function ShowProgressState
  ShowWindow $Ctl_OptTitle ${SW_HIDE}
  ShowWindow $Ctl_OptionsDesc ${SW_HIDE}
  ShowWindow $Ctl_PathLabel ${SW_HIDE}
  ShowWindow $PathEdit ${SW_HIDE}
  ShowWindow $Ctl_BrowseBtn ${SW_HIDE}
  ShowWindow $DesktopCheck ${SW_HIDE}
  ShowWindow $Ctl_Footer ${SW_HIDE}

  ShowWindow $ProgStatus ${SW_SHOW}
  ShowWindow $ProgressBar ${SW_SHOW}
  ShowWindow $ProgHint ${SW_SHOW}

  ShowWindow $Ctl_DoneTitle ${SW_HIDE}
  ShowWindow $Ctl_DoneDesc ${SW_HIDE}
  ShowWindow $DonePath ${SW_HIDE}
  ShowWindow $FinishLaunchCheck ${SW_HIDE}

  GetDlgItem $0 $HWNDPARENT 3
  ShowWindow $0 ${SW_HIDE}
  GetDlgItem $0 $HWNDPARENT 2
  ShowWindow $0 ${SW_HIDE}
  GetDlgItem $0 $HWNDPARENT 1
  ShowWindow $0 ${SW_HIDE}
FunctionEnd

Function ShowDoneState
  ShowWindow $Ctl_OptTitle ${SW_HIDE}
  ShowWindow $Ctl_OptionsDesc ${SW_HIDE}
  ShowWindow $Ctl_PathLabel ${SW_HIDE}
  ShowWindow $PathEdit ${SW_HIDE}
  ShowWindow $Ctl_BrowseBtn ${SW_HIDE}
  ShowWindow $DesktopCheck ${SW_HIDE}
  ShowWindow $Ctl_Footer ${SW_HIDE}

  ShowWindow $ProgStatus ${SW_HIDE}
  ShowWindow $ProgressBar ${SW_HIDE}
  ShowWindow $ProgHint ${SW_HIDE}

  ShowWindow $Ctl_DoneTitle ${SW_SHOW}
  ShowWindow $Ctl_DoneDesc ${SW_SHOW}
  ShowWindow $DonePath ${SW_SHOW}
  ShowWindow $FinishLaunchCheck ${SW_SHOW}
  SendMessage $DonePath ${WM_SETTEXT} 0 "STR:安装位置：$INSTDIR"

  GetDlgItem $0 $HWNDPARENT 3
  ShowWindow $0 ${SW_HIDE}
  GetDlgItem $0 $HWNDPARENT 2
  ShowWindow $0 ${SW_HIDE}
  GetDlgItem $0 $HWNDPARENT 1
  ShowWindow $0 ${SW_SHOW}
  EnableWindow $0 1
  SendMessage $0 ${WM_SETTEXT} 0 "STR:完成(&F)"
FunctionEnd

Function ResizeInstallerWindow
  System::Call 'user32::SetWindowPos(p $HWNDPARENT, p 0, i 0, i 0, i 660, i 460, i 0x0006)'
  System::Call 'user32::SetWindowPos(p $Dlg, p 0, i 0, i 0, i 654, i 372, i 0x0004)'
  GetDlgItem $0 $HWNDPARENT 1
  System::Call 'user32::SetWindowPos(p $0, p 0, i 454, i 388, i 88, i 28, i 0x0014)'
  GetDlgItem $0 $HWNDPARENT 2
  System::Call 'user32::SetWindowPos(p $0, p 0, i 552, i 388, i 88, i 28, i 0x0014)'
  GetDlgItem $0 $HWNDPARENT 3
  System::Call 'user32::SetWindowPos(p $0, p 0, i 356, i 388, i 88, i 28, i 0x0014)'
FunctionEnd

Function SinglePage
  nsDialogs::Create 1044
  Pop $Dlg
  ${If} $Dlg == error
    Abort
  ${EndIf}

  Call HideFullWindowChrome
  Call ResizeInstallerWindow
  SetCtlColors $Dlg 0x1F1F1F 0xFFFFFF

  CreateFont $FontSection "${UI_FONT}" "13" "700"
  CreateFont $FontBody "${UI_FONT}" "10" "400"
  CreateFont $FontSmall "${UI_FONT}" "9" "400"

  ; Branded gradient header (654x132 BMP), extracted to the installer temp dir only.
  File /oname=$PLUGINSDIR\installer-banner.bmp "${DIST_DIR}\resources\installer-banner.bmp"
  nsDialogs::CreateControl STATIC ${WS_VISIBLE}|${WS_CHILD}|${WS_CLIPSIBLINGS}|${SS_BITMAP} 0 0 0 654 132 ""
  Pop $Ctl_Banner
  StrCpy $0 "$PLUGINSDIR\installer-banner.bmp"
  System::Call 'user32::LoadImage(p 0, t r0, i ${IMAGE_BITMAP}, i 0, i 0, i ${LR_LOADFROMFILE}) p .r1'
  StrCpy $BannerHandle $1
  SendMessage $Ctl_Banner ${STM_SETIMAGE} ${IMAGE_BITMAP} $1

  ${NSD_CreateLabel} 36 146 582 18 "版本 ${VERSION}  ·  Windows 10/11 x64  ·  当前用户安装"
  Pop $Ctl_VerLabel
  SetCtlColors $Ctl_VerLabel 0x5A5A5A 0xFFFFFF
  SendMessage $Ctl_VerLabel ${WM_SETFONT} $FontSmall 1

  ${NSD_CreateLabel} 36 174 582 24 "准备好安装 拾云 Shiyun"
  Pop $Ctl_OptTitle
  SetCtlColors $Ctl_OptTitle 0x1F1F1F 0xFFFFFF
  SendMessage $Ctl_OptTitle ${WM_SETFONT} $FontSection 1

  ${NSD_CreateLabel} 36 202 582 38 "内置 TurboDL 原生高速引擎，支持主流网盘、视频与直链解析下载。$\r$\n覆盖安装会自动关闭旧版，并完整保留账号、设置与下载记录。"
  Pop $Ctl_OptionsDesc
  SetCtlColors $Ctl_OptionsDesc 0x4A4A4A 0xFFFFFF
  SendMessage $Ctl_OptionsDesc ${WM_SETFONT} $FontBody 1

  ${NSD_CreateLabel} 36 250 120 18 "安装位置"
  Pop $Ctl_PathLabel
  SetCtlColors $Ctl_PathLabel 0x1F1F1F 0xFFFFFF
  SendMessage $Ctl_PathLabel ${WM_SETFONT} $FontBody 1

  ${NSD_CreateText} 36 272 486 28 "$INSTDIR"
  Pop $PathEdit
  SendMessage $PathEdit ${WM_SETFONT} $FontBody 1

  ${NSD_CreateButton} 532 272 86 28 "浏览(&B)..."
  Pop $Ctl_BrowseBtn
  SendMessage $Ctl_BrowseBtn ${WM_SETFONT} $FontBody 1
  ${NSD_OnClick} $Ctl_BrowseBtn OnBrowseInstallDir

  ${NSD_CreateCheckbox} 36 314 360 22 "创建桌面快捷方式"
  Pop $DesktopCheck
  ${NSD_Check} $DesktopCheck
  SetCtlColors $DesktopCheck 0x1F1F1F 0xFFFFFF
  SendMessage $DesktopCheck ${WM_SETFONT} $FontBody 1

  ${NSD_CreateLabel} 36 344 582 18 "当前用户安装，无需管理员权限。卸载可在「Windows 设置 → 应用」中完成。"
  Pop $Ctl_Footer
  SetCtlColors $Ctl_Footer 0x6B6B6B 0xFFFFFF
  SendMessage $Ctl_Footer ${WM_SETFONT} $FontSmall 1

  ${NSD_CreateLabel} 36 184 582 24 "正在安装 拾云 Shiyun…"
  Pop $ProgStatus
  SetCtlColors $ProgStatus 0x1F1F1F 0xFFFFFF
  SendMessage $ProgStatus ${WM_SETFONT} $FontSection 1

  ${NSD_CreateProgressBar} 36 222 582 18 ""
  Pop $ProgressBar
  SendMessage $ProgressBar ${PBM_SETRANGE32} 0 100
  SendMessage $ProgressBar ${PBM_SETPOS} 0 0
  SendMessage $ProgressBar ${PBM_SETBARCOLOR} 0 0x00FF6B2B
  SendMessage $ProgressBar ${PBM_SETBKCOLOR} 0 0x00F2F5FA

  ${NSD_CreateLabel} 36 254 582 18 "正在释放程序文件，请稍候，不要关闭此窗口。"
  Pop $ProgHint
  SetCtlColors $ProgHint 0x6B6B6B 0xFFFFFF
  SendMessage $ProgHint ${WM_SETFONT} $FontSmall 1

  ${NSD_CreateLabel} 36 176 582 26 "安装完成"
  Pop $Ctl_DoneTitle
  SetCtlColors $Ctl_DoneTitle 0x1F1F1F 0xFFFFFF
  SendMessage $Ctl_DoneTitle ${WM_SETFONT} $FontSection 1

  ${NSD_CreateLabel} 36 210 582 44 "拾云 Shiyun ${VERSION} 已成功安装到你的电脑。$\r$\n你的账号、设置与下载记录均已保留。"
  Pop $Ctl_DoneDesc
  SetCtlColors $Ctl_DoneDesc 0x4A4A4A 0xFFFFFF
  SendMessage $Ctl_DoneDesc ${WM_SETFONT} $FontBody 1

  ${NSD_CreateLabel} 36 260 582 18 "安装位置：$INSTDIR"
  Pop $DonePath
  SetCtlColors $DonePath 0x5A5A5A 0xFFFFFF
  SendMessage $DonePath ${WM_SETFONT} $FontSmall 1

  ${NSD_CreateCheckbox} 36 294 360 22 "立即启动 拾云 Shiyun"
  Pop $FinishLaunchCheck
  ${NSD_Check} $FinishLaunchCheck
  SetCtlColors $FinishLaunchCheck 0x1F1F1F 0xFFFFFF
  SendMessage $FinishLaunchCheck ${WM_SETFONT} $FontBody 1

  Call ShowOptionsState

  nsDialogs::Show

  ${If} $BannerHandle P<> 0
    System::Call 'gdi32::DeleteObject(p $BannerHandle)'
  ${EndIf}
FunctionEnd

Function OnBrowseInstallDir
  Pop $0
  ${NSD_GetText} $PathEdit $1
  nsDialogs::SelectFolderDialog "选择 拾云 Shiyun 的安装位置" "$1"
  Pop $1
  ${If} $1 != "error"
  ${AndIf} $1 != ""
    ${NSD_SetText} $PathEdit "$1"
  ${EndIf}
FunctionEnd

Function SinglePageLeave
  ${If} $PageState == "options"
    ${NSD_GetText} $PathEdit $0
    ${If} $0 == ""
      MessageBox MB_OK|MB_ICONEXCLAMATION "请先选择安装位置。"
      Abort
    ${EndIf}
    StrCpy $INSTDIR $0
    ${NSD_GetState} $DesktopCheck $0
    StrCpy $CreateDesktop $0

    StrCpy $PageState "installing"
    Call ShowProgressState
    Call PerformInstallCore
    ${If} $InstallFailed == "1"
      StrCpy $PageState "options"
      Call ShowOptionsState
      Abort
    ${EndIf}
    StrCpy $PageState "done"
    Call ShowDoneState
    Abort
  ${ElseIf} $PageState == "done"
    ${NSD_GetState} $FinishLaunchCheck $0
    ${If} $0 == ${BST_CHECKED}
      ExecShell "open" '"$INSTDIR\${APP_EXE}"' SW_SHOWNORMAL
    ${EndIf}
  ${Else}
    Abort
  ${EndIf}
FunctionEnd

; 更新自定义进度页（静默安装时无界面控件，自动跳过）
!macro ProgressStep PERCENT TEXT
  ${If} $ProgressBar != ""
    SendMessage $ProgressBar ${PBM_SETPOS} ${PERCENT} 0
    SendMessage $ProgStatus ${WM_SETTEXT} 0 "STR:${TEXT}"
    System::Call 'user32::UpdateWindow(p $ProgStatus)'
    System::Call 'user32::UpdateWindow(p $ProgressBar)'
    System::Call 'user32::UpdateWindow(p $Dlg)'
    Sleep 40
  ${EndIf}
!macroend

; —— 安装核心逻辑：GUI 与静默安装共用 ——
Function PerformInstallCore
  StrCpy $InstallFailed "0"

  !insertmacro ProgressStep 5 "正在检查并关闭运行中的 拾云 Shiyun…"
  nsExec::Exec 'taskkill /IM ${APP_EXE}'
  Pop $0
  Sleep 300
  nsExec::Exec 'taskkill /F /IM ${APP_EXE} /T'
  Pop $0
  Sleep 300

  !insertmacro ProgressStep 15 "正在准备安装目录…"
  CreateDirectory "$INSTDIR"
  ${IfNot} ${FileExists} "$INSTDIR\*.*"
    StrCpy $InstallFailed "1"
    ${If} $ProgressBar != ""
      MessageBox MB_OK|MB_ICONSTOP "无法创建安装目录：$\r$\n$INSTDIR$\r$\n$\r$\n请检查该位置是否可写，或重新选择安装位置。"
    ${EndIf}
    Return
  ${EndIf}

  ; 等待旧版退出并移走被占用的主程序（最多约 4 秒）
  Delete "$INSTDIR\${APP_EXE}.old"
  StrCpy $1 0
  ${DoWhile} $1 < 16
    ${IfNot} ${FileExists} "$INSTDIR\${APP_EXE}"
      ${ExitDo}
    ${EndIf}
    ClearErrors
    Delete "$INSTDIR\${APP_EXE}"
    ${IfNot} ${FileExists} "$INSTDIR\${APP_EXE}"
      ${ExitDo}
    ${EndIf}
    nsExec::Exec 'taskkill /F /IM ${APP_EXE} /T'
    Pop $0
    Sleep 250
    IntOp $1 $1 + 1
  ${Loop}
  ${If} ${FileExists} "$INSTDIR\${APP_EXE}"
    Rename "$INSTDIR\${APP_EXE}" "$INSTDIR\${APP_EXE}.old"
    Delete /REBOOTOK "$INSTDIR\${APP_EXE}.old"
  ${EndIf}

  ; 旧的 TurboDL 原生 DLL 可能仍被安全软件或残留进程占用，先改名再覆盖
  FindFirst $R0 $R1 "$INSTDIR\*.dll"
  ${DoWhile} $R1 != ""
    ClearErrors
    Delete "$INSTDIR\$R1"
    ${If} ${FileExists} "$INSTDIR\$R1"
      ClearErrors
      Delete "$INSTDIR\$R1.old"
      Rename "$INSTDIR\$R1" "$INSTDIR\$R1.old"
      Delete /REBOOTOK "$INSTDIR\$R1.old"
    ${EndIf}
    FindNext $R0 $R1
  ${Loop}
  FindClose $R0

  !insertmacro ProgressStep 35 "正在释放主程序…"
  SetOutPath "$INSTDIR"
  SetOverwrite on
  File "${DIST_DIR}\${APP_EXE}"

  !insertmacro ProgressStep 55 "正在释放 TurboDL 原生高速引擎组件…"
  File "${DIST_DIR}\*.dll"

  !insertmacro ProgressStep 75 "正在写入界面资源…"
  SetOutPath "$INSTDIR\resources"
  File "${DIST_DIR}\resources\icon.ico"
  File "${DIST_DIR}\resources\icon.png"

  ; 清理升级时留下的临时文件
  Delete "$INSTDIR\${APP_EXE}.old"
  FindFirst $R0 $R1 "$INSTDIR\*.old"
  ${DoWhile} $R1 != ""
    Delete "$INSTDIR\$R1"
    FindNext $R0 $R1
  ${Loop}
  FindClose $R0

  !insertmacro ProgressStep 85 "正在创建快捷方式…"
  ; 清理旧版安装器留下的快捷方式（Shiyun 与 拾云 Shiyun 两种目录/名称）
  Delete "$SMPROGRAMS\${APP_NAME}.lnk"
  Delete "$SMPROGRAMS\Shiyun.lnk"
  Delete "$SMPROGRAMS\Shiyun\Shiyun.lnk"
  Delete "$SMPROGRAMS\Shiyun\Uninstall Shiyun.lnk"
  Delete "$SMPROGRAMS\Shiyun\${APP_NAME}.lnk"
  Delete "$SMPROGRAMS\Shiyun\卸载 ${APP_NAME}.lnk"
  RMDir "$SMPROGRAMS\Shiyun"
  Delete "$SMPROGRAMS\${APP_NAME}\${APP_NAME}.lnk"
  Delete "$SMPROGRAMS\${APP_NAME}\卸载 ${APP_NAME}.lnk"
  CreateDirectory "$SMPROGRAMS\${APP_NAME}"
  CreateShortCut "$SMPROGRAMS\${APP_NAME}\${APP_NAME}.lnk" "$INSTDIR\${APP_EXE}" "" "$INSTDIR\resources\icon.ico"
  CreateShortCut "$SMPROGRAMS\${APP_NAME}\卸载 ${APP_NAME}.lnk" "$INSTDIR\uninstall.exe" "" "$INSTDIR\resources\icon.ico"
  ${If} $CreateDesktop == "1"
    Delete "$DESKTOP\Shiyun.lnk"
    CreateShortCut "$DESKTOP\${APP_NAME}.lnk" "$INSTDIR\${APP_EXE}" "" "$INSTDIR\resources\icon.ico"
  ${EndIf}

  !insertmacro ProgressStep 93 "正在写入卸载信息…"
  WriteUninstaller "$INSTDIR\uninstall.exe"
  WriteRegStr HKCU "${UNINST_KEY}" "DisplayName" "${APP_NAME}"
  WriteRegStr HKCU "${UNINST_KEY}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKCU "${UNINST_KEY}" "Publisher" "${APP_PUBLISHER}"
  WriteRegStr HKCU "${UNINST_KEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${UNINST_KEY}" "DisplayIcon" "$INSTDIR\resources\icon.ico"
  WriteRegStr HKCU "${UNINST_KEY}" "UninstallString" '"$INSTDIR\uninstall.exe"'
  WriteRegDWORD HKCU "${UNINST_KEY}" "NoModify" 1
  WriteRegDWORD HKCU "${UNINST_KEY}" "NoRepair" 1
  ${GetSize} "$INSTDIR" "/S=0K" $0 $1 $2
  ${If} $0 != ""
    WriteRegDWORD HKCU "${UNINST_KEY}" "EstimatedSize" "$0"
  ${EndIf}
  System::Call 'shell32.dll::SHChangeNotify(l, l, i, i) v (0x08000000, 0, 0, 0)'

  !insertmacro ProgressStep 100 "安装完成"
FunctionEnd

; NSIS 要求至少声明一个安装 Section；实际安装流程由 PerformInstallCore 在
; 自定义页面 / 静默入口直接调用，因此这里保持为空且不会在界面流程中执行。
Section "主程序与高速引擎" SecMain
  SectionIn RO
SectionEnd

; 卸载器 Section（安装逻辑在 PerformInstallCore 中，不使用安装 Section）
Section "Uninstall"
  DetailPrint "正在关闭运行中的 拾云 Shiyun..."
  nsExec::Exec 'taskkill /IM ${APP_EXE}'
  Pop $0
  Sleep 500
  nsExec::Exec 'taskkill /F /IM ${APP_EXE} /T'
  Pop $0
  Sleep 500

  DetailPrint "正在移除快捷方式..."
  Delete "$DESKTOP\${APP_NAME}.lnk"
  Delete "$DESKTOP\Shiyun.lnk"
  Delete "$SMPROGRAMS\${APP_NAME}.lnk"
  Delete "$SMPROGRAMS\Shiyun.lnk"
  Delete "$SMPROGRAMS\${APP_NAME}\${APP_NAME}.lnk"
  Delete "$SMPROGRAMS\${APP_NAME}\卸载 ${APP_NAME}.lnk"
  Delete "$SMPROGRAMS\Shiyun\Shiyun.lnk"
  Delete "$SMPROGRAMS\Shiyun\Uninstall Shiyun.lnk"
  Delete "$SMPROGRAMS\Shiyun\${APP_NAME}.lnk"
  Delete "$SMPROGRAMS\Shiyun\卸载 ${APP_NAME}.lnk"
  RMDir "$SMPROGRAMS\${APP_NAME}"
  RMDir "$SMPROGRAMS\Shiyun"

  DetailPrint "正在清理程序文件..."
  RMDir /r "$INSTDIR\resources"
  Delete "$INSTDIR\*.dll"
  Delete "$INSTDIR\*.dll.old"
  Delete /REBOOTOK "$INSTDIR\*.dll.old"
  Delete "$INSTDIR\${APP_EXE}"
  Delete "$INSTDIR\${APP_EXE}.old"
  Delete /REBOOTOK "$INSTDIR\${APP_EXE}.old"
  Delete "$INSTDIR\uninstall.exe"
  RMDir "$INSTDIR"

  DeleteRegKey HKCU "${UNINST_KEY}"
  System::Call 'shell32.dll::SHChangeNotify(l, l, i, i) v (0x08000000, 0, 0, 0)'
  DetailPrint "卸载完成。"
SectionEnd
