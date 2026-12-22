# 拾云 Shiyun 1.0.28 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **Android 迅雷新增内嵌网页登录**：
  - 迅雷登录页默认提供「网页登录」与「账号密码」双模式；网页模式内嵌 WebView 打开 `pan.xunlei.com`，使用桌面 UA 与页面布局修复脚本；
  - 自动轮询 `localStorage` 中 `credentials_<clientId>` 的登录凭据，解析 `access_token / refresh_token / sub / device_id` 并发起真实 `/drive/v1/about` 校验，通过后按 `webToken` 认证方式落库；
  - 保留原有账号密码、短信验证码、安全验证 WebView 与多账号新增/清空网页登录态；
  - 迅雷网页登录页放开双指缩放并修补桌面布局，小屏也能放大看清验证码/扫码区域；
- **下载入队反馈**：iOS 点击下载入队成功后弹出「已添加到下载」提示；Android 解析页开始下载也同步弹出 Snackbar，避免误以为没有开始下载；
- 保留 1.0.27 的 iOS 双 UI（原生 Liquid Glass / 经典 UI）与 iOS 迅雷网页登录、1.0.26 的 YunGet v2.8.16 核心同步、1.0.25 MiuiX 蓝白配色、1.0.24 Android 12 崩溃修复；
- 三端版本同步升级到 1.0.28（Android versionCode 30，iOS build 30）。

## 下载说明

- **Android**：`Shiyun-1.0.28-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.0.28-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.0.28-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.0.28-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
