# 拾云 Shiyun 1.0.29 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **iOS 老系统改用第一版轻量 UI**：
  - iOS 26 以下不再使用自定义渐变/卡片/悬浮栏，回退到第一版的原生 `TabView + List/Form` 结构，降低旧设备滚动与切换 Tab 时的 GPU 合成开销；
  - 保留现有功能：解析与扫码、网盘浏览与搜索、迅雷等内嵌网页登录、下载队列控制、自动更新、中英切换；
  - iOS 26+ 继续使用原生 Liquid Glass 现代 UI；
- 保留 1.0.28：Android 迅雷内嵌网页登录（网页/账号密码双模式、localStorage 提取 token 校验落库）、iOS 迅雷网页登录、双指缩放与下载入队提示；
- 保留 1.0.26 YunGet v2.8.16 核心同步、1.0.25 MiuiX 蓝白配色、1.0.24 Android 12 崩溃修复；
- 三端版本同步升级到 1.0.29（Android versionCode 31，iOS build 31）。

## 下载说明

- **Android**：`Shiyun-1.0.29-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.0.29-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.0.29-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.0.29-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
