# 拾云 Shiyun 1.4.24 正式版

## iPad 原生侧栏与背景统一

- iPadOS 18+ 改用系统原生 `TabView(.sidebarAdaptable)`：侧栏由 iPadOS 26 原生 Liquid Glass 渲染；侧栏头部显示拾云品牌，底部常驻实时下载速度、当前任务进度与百分比。
- 统一页面背景：解析、网盘、下载与设置页左右两栏共用同一张浅色渐变底，消除「左侧整块材质 / 右侧纯白」的割裂感；解析结果与网盘列表透出同一背景，卡片保持玻璃材质。
- iPadOS 15–17 回退布局同步改为悬浮玻璃侧栏与统一背景；设置页限制列宽居中。
- 包含 1.4.23 的玻璃卡片、最近任务卡片与解析页欢迎面板。

## 下载

- **Android**：`Shiyun-1.4.24-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.4.24-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.4.24-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.4.24-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）

## 版本

- 三端版本同步升级到 1.4.24（Android versionCode 74，iOS build 74）。
