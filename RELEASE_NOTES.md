# 拾云 Shiyun 1.4.27 正式版

## Android 网盘详情页底栏遮挡修复

- 修复进入网盘详细页/分享目录浏览文件时，列表最后一项被悬浮液态玻璃底栏遮挡的问题。
- 覆盖范围：夸克（CloudDriveScreen）、UC、百度、139、115、123、迅雷、光鸭、蓝奏、蓝奏优享、飞鸡盘、公开网盘浏览器、分享目录详情（现代 UI 与经典 UI）。
- 文件列表底部留白统一调整为 `112dp`（与解析、下载、设置、网盘首页一致），滚动到底部可完整看到最后一行并留出操作空间。
- 包含 1.4.26 的 Android 新包名 `com.kissmeml.shiyun`（规避华为安装器按旧包名误报）与同步后的应用内更新内容。
- 包含 1.4.24 的 iPad 原生侧栏与统一背景、1.4.23 的 iPad 液态玻璃、1.4.21 的 iOS 限流恢复。

## 下载

- **Android**：`Shiyun-1.4.27-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名，包名 `com.kissmeml.shiyun`）
- **Windows 10/11 x64**：`Shiyun-1.4.27-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.4.27-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.4.27-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）

## 版本

- 三端版本同步升级到 1.4.27（Android versionCode 77，iOS build 77）。
