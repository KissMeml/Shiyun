# 拾云 Shiyun 1.4.1 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **修复 iOS 退出登录后重新登录会回到上一个账号**：
  - 退出登录时清理该网盘在应用内 WKWebView 中残留的 Cookie、localStorage 与 sessionStorage；
  - 重新打开网页登录前先清空旧会话，迅雷不再自动恢复上一个已退出账号的登录态；
- 三端版本同步升级到 1.4.1（Android versionCode 51，iOS build 51）。

## 下载说明

- **Android**：`Shiyun-1.4.1-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.4.1-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.4.1-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.4.1-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
