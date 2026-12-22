# 拾云 Shiyun 1.0.31 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **迅雷网页登录明确改用手机 UA**：
  - Android WebView 显式设置 Android 手机 Chrome UA，iOS WKWebView 使用 iPhone Safari 手机 UA，登录入口为 `https://pan.xunlei.com/`；
  - 不再使用桌面 UA，避免打开成电脑版宣传页；保留放开双指缩放的 viewport 修复；
- 保留 1.0.30 的迅雷短信 deviceId / review creditkey 修复与 1.0.29 iOS 老系统轻量第一版 UI、1.0.26 YunGet v2.8.16 核心同步、1.0.25 MiuiX 蓝白配色、1.0.24 Android 12 崩溃修复；
- 三端版本同步升级到 1.0.31（Android versionCode 33，iOS build 33）。

## 下载说明

- **Android**：`Shiyun-1.0.31-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.0.31-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.0.31-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.0.31-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
