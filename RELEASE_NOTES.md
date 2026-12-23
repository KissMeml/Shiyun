# 拾云 Shiyun 1.3.0 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **三端统一下载引擎（iOS 接入 TurboDL 完整协议）**：
  - iOS 不再使用系统 URLSession，改为内置 TurboDL 0.7.0 原生 C++ 引擎（CI 从固定版本源码交叉编译 LibreSSL、curl、FFmpeg、libtorrent 等依赖并打包为 `CTurboDL.xcframework`）；
  - 支持 HTTP/1.1-3、FTP、SFTP、HLS/DASH、Metalink、磁力/BT 与多连接分片下载；
  - 修复 iOS 夸克等网盘下载只有 KB/s 的问题：分片并发强制 HTTP/1.1，不再被 HTTP/2 多路复用退化成单连接速度；
  - 支持断点续传、分片级重试、直链过期自动重解析、暂停/继续；按网盘收敛安全并发（迅雷 8、百度 4 等）；
  - iOS 移除旧的 URLSession 下载实现与 `HlsDownloader`，磁力链接不再被拦截。
- **iOS 26 全面改用系统原生 Liquid Glass 组件**：
  - 原生 TabView / 系统玻璃底部标签栏、NavigationStack、原生工具栏；
  - 按钮使用系统 `.glass` / `.glassProminent` 样式；移除自绘底部栏、自绘页头、手写玻璃卡片与 `LiquidGlass` 兼容层；
  - iOS 15–25 继续保留轻量经典界面。
- **构建与文档**：
  - GitHub Actions iOS job 新增 TurboDL 完整协议编译、依赖缓存与 `CTurboDL.xcframework` 链接；
  - 更新 README、架构/签名文档、路线图与 NOTICE 第三方许可说明。
- 三端版本同步升级到 1.3.0（Android versionCode 48，iOS build 48）。

## 下载说明

- **Android**：`Shiyun-1.3.0-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.3.0-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.3.0-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.3.0-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
