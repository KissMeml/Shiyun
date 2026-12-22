# 拾云 Shiyun 1.0.22 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **Android 底部栏严格对齐 KernelSU 悬浮模式**：
  - 查看设备上 KernelSU 设置后确认其启用了 `enable_floating_bottom_bar=true`，实际使用的是 `FloatingBottomBar.kt`（IosLiquidGlassNavigationBar），而不是 `GlassNavigationBar`；
  - 恢复与 KernelSU `FloatingBottomBar` 原始实现一致的参数：`containerColor = surfaceContainer.copy(0.4f)`、`blur(4dp)`、选中胶囊 `Black/White 10%` 淡染、lens 折射与拖动橡皮筋；
  - 页面内容继续铺在悬浮栏下方，真实采样并模糊背后内容；
  - 图标改用 Miuix Symbol（Link / CloudFill / Download / AppSettings），布局按 KernelSU：左右 28dp、底部 8dp + 导航栏 inset、四项 76dp 最小宽度；
- 保留 1.0.17 的全局按钮配色、1.0.16 的自动更新检查、四拼块慢速开屏与 TurboDL 0.7.0；
- 三端版本同步升级到 1.0.22（Android versionCode 24，iOS build 24）。

## 下载说明

- **Android**：`Shiyun-1.0.22-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.0.22-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.0.22-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.0.22-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
