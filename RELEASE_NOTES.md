# 拾云 Shiyun 1.2.11 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **iOS 下载页主按钮文案调整为「打开文件夹」**：
  - 已完成任务的主按钮由「打开文件」改为「打开文件夹」，点击打开系统「文件」App 并定位到下载文件所在的 `Documents/Downloads` 目录；
  - 系统不支持跳转时仍自动回退为应用内 Quick Look 文件预览；
  - 「保存到文件」与「分享」保留在右上角「…」菜单与长按菜单中；
  - 现代 UI 与旧系统轻量 UI 同步更新；
- **保留 1.2.10** 的目录定位跳转与主按钮改造；
- **保留 1.2.9** 的 iOS 分片并发 16、每 host 连接上限 16、HLS 并发 8 提速；
- **保留 1.2.8/1.2.7/1.2.6** 的 iOS 15 保存修复、删除按钮优化、旧失败自动重试、分片降级、诊断日志导出与三级保存兜底；
- 三端版本同步升级到 1.2.11（Android versionCode 45，iOS build 45）。

## 下载说明

- **Android**：`Shiyun-1.2.11-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.2.11-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.2.11-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.2.11-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
