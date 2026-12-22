# 拾云 Shiyun 1.0.20 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **Android 底部栏改用 KernelSU 同款实现**：
  - 直接采用 KernelSU `BottomBarMiuix` 默认使用的 MiuiX `GlassNavigationBar` / `GlassNavigationItem`（不再使用自建 FloatingBottomBar 近似实现）；
  - 使用 MiuiX 0.9.5 的 `puredThinGlass` 玻璃材质、玻璃胶囊、边缘高光、阴影与实时 backdrop 模糊；
  - 保留拖动选中指示器与弹簧位移动画，选中项使用主题 Primary 着色，指示器使用主题色淡染；
  - 页面内容继续铺在玻璃栏下方，四个 Tab 列表保留 112dp 底部留白；
- 保留 1.0.17 的全局按钮配色、1.0.16 的自动更新检查修复、四拼块慢速开屏与 TurboDL 0.7.0；
- 三端版本同步升级到 1.0.20（Android versionCode 22，iOS build 22）。

## 下载说明

- **Android**：`Shiyun-1.0.20-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.0.20-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.0.20-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.0.20-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
