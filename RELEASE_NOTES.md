# 拾云 Shiyun 1.0.25 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **恢复 Android MiuiX 原生蓝白配色**：
  - 1.0.23 接入 ThemeController 时把默认「拾云蓝」改成了用深蓝种子走 Monet 重新推导，结果主色和底色偏灰偏暗，MiuiX 默认的蓝白观感消失；
  - 1.0.25 将默认模式改回 `lightColorScheme()/darkColorScheme()` 原生配色（#3482FF 主色 + 白/浅灰底），动态取色与自定义种子色仍保留；
  - 主题页默认色块同步为「默认蓝白」并匹配 #3482FF；
- 保留 1.0.24 的 Android 12 RuntimeShader 启动崩溃修复与 1.0.23 的 miuix-skill 审计修复；
- 三端版本同步升级到 1.0.25（Android versionCode 27，iOS build 27）。

## 下载说明

- **Android**：`Shiyun-1.0.25-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.0.25-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.0.25-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.0.25-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
