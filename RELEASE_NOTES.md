# 拾云 Shiyun 1.0.9 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **iOS 界面流畅度优化**：
  - 背景不再对两个大圆做实时高斯模糊（`blur(radius: 90/95)`），改为静态轻量渐变，滚动和切页时 GPU 合成压力明显降低；
  - 底部悬浮胶囊栏去掉实时 `.ultraThinMaterial` 模糊，改为不透明卡片底色 + 细描边 + 小阴影，列表滚动时不再每帧重算背景模糊；
  - 修复 Tab 切换使用 `spring` 动画重建并动画整棵页面树导致的掉帧，改为直接切换并缓存已访问页面（保留滚动位置，不重复构建首页）；
  - 降低卡片、图标色块、下载按钮与赞赏图片的阴影半径；移除下载进度条的逐帧布局动画；
  - 下载进度回调节流到约 10fps 再刷新 UI，避免下载时整页反复重排；
- Windows 与 Android 保持 TurboDL 0.7.0 内核与图标/安装器修复；
- 三端版本同步升级到 1.0.9（Android versionCode 11，iOS build 11）。

## 下载说明

- **Android**：`Shiyun-1.0.9-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.0.9-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.0.9-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.0.9-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
