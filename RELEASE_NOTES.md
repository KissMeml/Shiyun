# 拾云 Shiyun 1.4.25 正式版

## Android 华为并存测试包

- 新增 `Shiyun-1.4.25-Android-arm64-v8a-HuaweiTest.apk`：仅将 `applicationId` 改为 `com.shiyun.app.hw`，与正式包同签名、可并存安装，用于判断华为安装器「诈骗应用」拦截是否按包名云黑名单触发。
- 正式包保持 `com.shiyun.app`。若并存测试包仍被华为拦截，则问题在签名/权限/风险模型，需要走华为误报申诉或进一步精简权限。
- 包含 1.4.24 的 iPad 原生侧栏与背景统一、1.4.23 的 iPad 液态玻璃、1.4.21 的 iOS 限流并发恢复。

## 下载

- **Android**：`Shiyun-1.4.25-Android-arm64-v8a.apk`（正式包，`com.shiyun.app`）与 `Shiyun-1.4.25-Android-arm64-v8a-HuaweiTest.apk`（并存测试包，`com.shiyun.app.hw`）
- **Windows 10/11 x64**：`Shiyun-1.4.25-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.4.25-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.4.25-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）

## 版本

- 三端版本同步升级到 1.4.25（Android versionCode 75，iOS build 75）。
