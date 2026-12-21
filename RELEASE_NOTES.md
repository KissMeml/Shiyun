# 拾云 Shiyun 1.0.13 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **Android 开屏动画重做（参考 KernelSU 启动动画做法）**：
  - 品牌图标按 2×2 **拆成 4 块**，四块从四个角带着旋转与缩放依次滑入，左上 → 右上 → 左下 → 右下错峰出发；
  - 动画放慢：拼合过程约 1.6 秒、总开屏约 2.2 秒，不再一闪而过；拼合完成后叠加完整图标盖住接缝并淡入主界面；
- **打开应用自动检测更新（Android / Windows / iOS 保留）**：启动及回到前台自动检查 GitHub 最新正式版，发现新版本直接弹窗提示更新；
- Android 主 Tab 保持直接切换（无翻页动画），底部悬浮玻璃栏保持高透明度；
- iOS 保持模糊/阴影/进度刷新与动态 Tab 切换优化；
- 下载内核保持 TurboDL 0.7.0；
- 三端版本同步升级到 1.0.13（Android versionCode 15，iOS build 15）。

## 下载说明

- **Android**：`Shiyun-1.0.13-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.0.13-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.0.13-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.0.13-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
