# 拾云 Shiyun 1.0.3 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **打开 App 不再自动弹出「更新内容」**：Android 与 Windows 取消启动时自动弹出更新内容，避免每次打开都打断；仍可在「设置 → 本版更新内容」手动查看；
- 包含 1.0.2 的下载提速：Android 默认全局并发提升到 32 线程；iOS 大文件（≥8MB）使用最多 8 路后台 Range 分片并发下载并自动合并，不支持 Range 时回退单连接；
- 包含 1.0.1 的三端更新：Android 移除在线插件市场并接通自动更新；iOS 新增「网盘」Tab（浏览、搜索、下载）与「支持开发」赞赏码页面；三端替换新的微信/支付宝赞赏码；
- Release 附件统一项目与平台命名：
  - `Shiyun-1.0.3-Android-arm64-v8a.apk`
  - `Shiyun-1.0.3-iOS-unsigned.ipa`
  - `Shiyun-1.0.3-Windows-x64-Setup.exe`
  - `Shiyun-1.0.3-Windows-x64-portable.zip`

## 下载说明

- **Android**：`Shiyun-1.0.3-Android-arm64-v8a.apk`（单包，arm64-v8a，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.0.3-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.0.3-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.0.3-iOS-unsigned.ipa`（未签名 IPA，请使用 Sideloadly / AltStore / 爱思助手 / SideStore 以个人证书签名安装）
