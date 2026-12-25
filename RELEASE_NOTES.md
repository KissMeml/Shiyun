# 拾云 Shiyun 1.4.26 正式版

## Android 正式包名更换

- Android `applicationId` 由 `com.shiyun.app` 更换为 `com.kissmeml.shiyun`。原因：华为安装器按旧包名 `com.shiyun.app` 命中本地/云端误报，提示「该应用为诈骗应用，禁止安装」；同签名同权限仅改包名的共存包可正常安装，确认与代码、权限、签名无关。
- 已安装旧包的用户：请卸载旧版 `com.shiyun.app` 后安装 1.4.26；本地账号登录态、书签和设置不会继承，重新登录即可。1.4.26 之后可正常覆盖升级。
- iOS Bundle ID（`com.shiyun.app`）与 Windows 标识不受影响。
- Android 应用内「更新内容」弹窗同步为当前版本条目（此前仍停留在 1.4.0 旧内容），经典设置预览中的 1.0.4 旧版本文案一并清理。
- 包含 1.4.24 的 iPad 原生侧栏与背景统一、1.4.23 的 iPad 液态玻璃、1.4.21 的 iOS 限流并发恢复。

## 下载

- **Android**：`Shiyun-1.4.26-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名，包名 `com.kissmeml.shiyun`）
- **Windows 10/11 x64**：`Shiyun-1.4.26-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.4.26-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.4.26-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）

## 版本

- 三端版本同步升级到 1.4.26（Android versionCode 76，iOS build 76）。
