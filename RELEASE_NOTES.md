# 拾云 Shiyun 1.2.6 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **修复 iOS 下载完成后保存失败**：
  - 根因：下载完成时直接对 URLSession 临时文件执行 `moveItem`，在部分 iOS 版本/容器路径上会被系统拒绝，出现“未能移动 CFNetworkDownload_*.tmp，因为您没有访问 <UUID> 的权限”；
  - 保存逻辑改为优先移动，失败后自动回退复制/流式复制，并按后台可访问的保护级别创建 Downloads 目录与目标文件；
  - 单文件、多连接分片、HLS 落盘统一走同一套兜底逻辑；
- **iOS 下载页新增明确的保存与位置提示**：
  - 已完成任务显示“已保存：文件 › 我的 iPhone › 拾云 Shiyun › Downloads/<文件名>”；
  - 主按钮改为「保存到文件」，调用系统文件选择器另存到任意文件夹；菜单保留「分享」；
  - 修正目录文案为实际应用显示名「拾云 Shiyun」；现代 UI 与旧系统轻量 UI 同步更新；
- **保留 1.2.5 iOS 26 网盘子文件夹导航修复**、1.2.4 迅雷取链与下载反馈、1.2.3 三端波浪进度条、1.2.2 迅雷登录修复；
- 三端版本同步升级到 1.2.6（Android versionCode 40，iOS build 40）。

## 下载说明

- **Android**：`Shiyun-1.2.6-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.2.6-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.2.6-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.2.6-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
