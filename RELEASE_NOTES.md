# 拾云 Shiyun 1.2.8 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **修复 iOS 15 下载完成后无法保存的根因**：
  - 诊断日志确认：后台 URLSession 把临时文件放在 `/var/mobile/Library/Caches/com.apple.nsurlsessiond/Downloads/...`，部分 iOS 15 设备/签名环境下 App 沙盒无权读取该文件，移动、复制、流式读取都会失败；
  - iOS 下载会话切换为前台 URLSession，临时文件落在 App 自己容器内，完成后可正常移入 `Documents/Downloads`；
  - 修复取消任务回调误判新任务失败的问题：旧分片任务被取消后返回 `-999 cancelled`，不再把刚降级启动的单连接任务标记失败；
- **保留 1.2.7** 的旧失败记录自动重试、分片失败自动降级单连接、设置页诊断日志导出；
- **iOS 下载页删除入口优化**：
  - 每条任务新增独立的 44pt 垃圾桶按钮，现代 UI 与旧系统轻量 UI 同步；
  - 「更多」菜单的点击区域扩大到 44×44，不再难以触发；
  - 旧系统 List 额外支持右滑删除；
- **保留 1.2.6** 的三级保存兜底与「保存到文件」入口、1.2.5 iOS 26 网盘子文件夹导航修复；
- 三端版本同步升级到 1.2.8（Android versionCode 42，iOS build 42）。

## 下载说明

- **Android**：`Shiyun-1.2.8-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.2.8-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.2.8-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.2.8-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
