# 拾云 Shiyun 1.0.12 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **打开应用自动检测更新（三端）**：
  - Android：启动及从后台回到前台时自动检查 GitHub 最新正式版，默认频率改为 `startup`，发现新版本直接弹出更新弹窗，可一键下载安装；点击「稍后」后本次进程不再反复打扰，点击「忽略」则跳过该版本；
  - Windows：启动时自动检查（旧版默认 `daily` 自动迁移为 `startup`），发现新版本直接弹窗提示并支持应用内下载更新，不再只显示容易错过的 toast；
  - iOS：启动及回到前台时请求 GitHub 最新 Release，发现更高版本弹出提示，可直接打开 Release 页面下载新的未签名 IPA；
- **Android KSU 风格拼接式开屏动画**：启动时把品牌图标拆成 3×3 拼块，各拼块带旋转/缩放从不同方向依次滑入拼合，随后叠加完整图标消除接缝并淡入主界面；
- **Android 移除页面切换动画**：底部 Tab 切换即时完成，不再使用弹簧翻页与标题滑入动画；
- **Android 底部工具栏更通透**：悬浮玻璃胶囊底色透明度降到 0.18 并加强背景模糊；
- **iOS 流畅度优化**：保留 1.0.9 起的模糊/阴影/进度刷新优化；
- **下载内核保持 TurboDL 0.7.0**；
- 三端版本同步升级到 1.0.12（Android versionCode 14，iOS build 14）。

## 下载说明

- **Android**：`Shiyun-1.0.12-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.0.12-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.0.12-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.0.12-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
