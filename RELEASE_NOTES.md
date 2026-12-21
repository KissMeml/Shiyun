# 拾云 Shiyun 1.0.6 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **修复 Windows 版无图标**：CI 构建 Windows 时通过 `go-winres` 生成并嵌入 `yunget_windows_amd64.syso`，将应用图标（`RT_GROUP_ICON #1`）、DPI/长路径清单与版本信息资源真正写入 `Shiyun.exe`；此前 CI 直接 `go build`，PE 中没有图标资源，Explorer、标题栏与任务栏只能显示空白默认图标；
- **Windows 图标兜底**：启动时同时调用 `Window.SetIcon` 显式设置标题栏 / 任务栏图标，并继续把 `resources/icon.ico` + `icon.png` 随包分发，安装器快捷方式与卸载项使用同一图标；
- **构建校验**：Windows CI 新增 PE 版本号校验与 `go-winres extract` 图标资源校验，防止后续改动再次丢失图标；
- 三端版本同步升级到 1.0.6（Android versionCode 8，iOS build 8）。

## 下载说明

- **Android**：`Shiyun-1.0.6-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.0.6-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.0.6-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.0.6-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
