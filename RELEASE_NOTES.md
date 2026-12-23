# 拾云 Shiyun 1.4.2 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **Windows 安装器升级为现代中文单窗口安装器**：
  - 同一窗口内完成选择安装位置 → 立即安装 → 安装进度 → 安装完成；
  - 新增「浏览…」文件夹选择器与桌面快捷方式选项；
  - 升级旧版本时自动关闭运行中程序并原地覆盖，账号、设置与下载记录保留；
  - 继续支持 `/S` 静默安装；新增安装器沙盒冒烟测试脚本 `test-installer-browse.ps1`；
- 包含 1.4.1 的 iOS 退出登录清理 WebView 会话修复；
- 包含三端首次启动引导、iOS 官方平台图标与 iOS 下载卡片新布局（打开文件夹 / 分享 / 删除任务直接显示）；
- 三端版本同步升级到 1.4.2（Android versionCode 52，iOS build 52）。

## 下载说明

- **Android**：`Shiyun-1.4.2-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.4.2-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.4.2-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.4.2-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
