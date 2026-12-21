# 拾云 Shiyun 1.0.10 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **Android 移除页面切换动画**：底部 Tab 切换不再使用 `HorizontalPager` 弹簧翻页与顶部标题滑入动画，改为点击后立即切换页面，保留页面状态，消除突兀拖尾与掉帧；
- **Android 底部工具栏更通透**：悬浮玻璃胶囊底色透明度从 0.4 降到 0.18，并加强背景模糊；无 RuntimeShader 的设备使用较实的半透明兜底，保证文字可读；
- **iOS 流畅度优化（1.0.9 起）**：背景去掉实时高斯模糊、悬浮栏去掉实时材质模糊、移除整页 spring 转场、降低卡片/图标/按钮阴影与下载进度刷新频率；
- **下载内核保持 TurboDL 0.7.0**：Windows 与 Android 继续使用 0.7.0 原生内核，修复尾段掉速；
- 三端版本同步升级到 1.0.10（Android versionCode 12，iOS build 12）。

## 下载说明

- **Android**：`Shiyun-1.0.10-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.0.10-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.0.10-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.0.10-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
