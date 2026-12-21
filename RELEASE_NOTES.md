# 拾云 Shiyun 1.0.11 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **Android KSU 风格拼接式开屏动画**：启动时将品牌图标拆成 3×3 拼块，各拼块从不同方向带轻微旋转和缩放依次滑入并拼合，完成后叠加完整图标消除接缝、短暂停留并淡入主界面；
- **Android 移除页面切换动画**：底部 Tab 不再使用 `HorizontalPager` 弹簧翻页与顶部标题滑入动画，点击后立即切换并保留页面状态，消除突兀拖尾与掉帧；
- **Android 底部工具栏更通透**：悬浮玻璃胶囊底色透明度从 0.4 降到 0.18，并加强背景模糊；无 RuntimeShader 的设备使用较实的半透明兜底；
- **iOS 流畅度优化**：去掉背景实时高斯模糊、悬浮栏实时材质模糊和整页 spring 转场，降低卡片阴影与下载进度刷新频率；
- **下载内核保持 TurboDL 0.7.0**：Windows 与 Android 继续使用 0.7.0 原生内核；
- 三端版本同步升级到 1.0.11（Android versionCode 13，iOS build 13）。

## 下载说明

- **Android**：`Shiyun-1.0.11-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.0.11-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.0.11-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.0.11-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
