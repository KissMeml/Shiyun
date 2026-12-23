# 拾云 Shiyun 1.4.5 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **Windows 新图标 + 任务栏图标修复**：
  - 全新蓝青渐变圆角图标（白色云朵 + 镂空下载箭头），更简洁清晰；
  - 重新生成 16/20/24/32/40/48/64/128/256 全尺寸 `icon.ico`，同步更新 `icon.png` 与内嵌应用标识/托盘图标；
  - 任务栏/标题栏改为使用 exe 内嵌的多尺寸 ICO 资源，修复任务栏显示 Windows 默认白纸图标的问题；
- 包含 1.4.4 的三端更新下载默认多 GitHub 镜像回退（cdn.gh-proxy.org → gh-proxy.com → ghproxy.net → GitHub 原链）；
- 包含 1.4.3 的 Android 多选底部操作栏遮挡修复、1.4.2 的 Windows 现代中文单窗口安装器、1.4.1 的 iOS 退出登录清理 WebView 会话修复与三端首次启动引导/官方平台图标/iOS 下载卡片新布局；
- 三端版本同步升级到 1.4.5（Android versionCode 55，iOS build 55）。

## 下载说明

- **Android**：`Shiyun-1.4.5-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.4.5-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.4.5-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.4.5-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
