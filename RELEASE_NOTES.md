# 拾云 Shiyun 1.0.24 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **修复 Android 12 / 华为等机型启动崩溃**：
  - 根因：底部液态玻璃栏的 `InteractiveHighlight` 在构造时无条件创建 `android.graphics.RuntimeShader`，该构造函数仅在 Android 13（API 33）及以上可用，Android 12（API 31）会抛出 `NoSuchMethodError`；
  - 修复：仅在支持 RuntimeShader（API 33+ 且能力检测通过）时创建高亮实例，Shader 改为懒加载，Android 12 及以下自动回退为实色胶囊底栏；
- 保留 1.0.23 的 miuix-skill 审计修复、KernelSU 悬浮玻璃底栏（API 33+）、四拼块慢速开屏、自动更新与 TurboDL 0.7.0；
- 三端版本同步升级到 1.0.24（Android versionCode 26，iOS build 26）。

## 下载说明

- **Android**：`Shiyun-1.0.24-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.0.24-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.0.24-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.0.24-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
