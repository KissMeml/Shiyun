# 拾云 Shiyun 1.0.7 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **修复 Windows 桌面 / 开始菜单快捷方式空白图标**：安装器此前把 `resources\*.*` 直接平铺到安装根目录，而快捷方式、卸载项和应用运行时读取的是 `resources\icon.ico` / `resources\icon.png`，导致找不到图标；现在安装器会先创建 `$INSTDIR\resources` 再释放资源文件；
- **Windows 窗口与 EXE 图标**：保留 1.0.6 的 `go-winres` PE 资源嵌入（`RT_GROUP_ICON #1`、`RT_MANIFEST`、`RT_VERSION`）与启动时 `Window.SetIcon` 兜底；
- **构建校验**：Windows CI 继续校验 `Shiyun.exe` 版本号与内嵌图标资源，安装后的快捷方式目标与图标路径保持一致；
- 三端版本同步升级到 1.0.7（Android versionCode 9，iOS build 9）。

## 下载说明

- **Android**：`Shiyun-1.0.7-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.0.7-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.0.7-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.0.7-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
