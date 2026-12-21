# 拾云 Shiyun 1.0.2 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **Android 网盘下载提速**：默认全局并发从 16 提升到 32 线程，夸克、123、139、天翼、微云、沃盘等可直接用到 32 连接；百度、迅雷、UC/115 等风控严格平台继续沿用安全封顶，可在设置「分网盘并发」里按需调节；
- **iOS 网盘下载并发**：大文件（已知大小 ≥8MB）自动切分为最多 8 个后台 Range 分片并行下载，完成后本地合并；服务器不支持 Range 时自动回退单连接，暂停/继续/重试和后台下载保持可用；
- **Release 附件统一项目命名**：
  - `Shiyun-1.0.2-Android-arm64-v8a.apk`
  - `Shiyun-1.0.2-iOS-unsigned.ipa`
  - `Shiyun-1.0.2-Windows-x64-Setup.exe`
  - `Shiyun-1.0.2-Windows-x64-portable.zip`
- 包含 1.0.1 的三端更新：Android 移除在线插件市场、接入自动更新并自动调起安装器；iOS 新增「网盘」Tab（浏览、搜索、下载）与「支持开发」赞赏码页面；Android/Windows/iOS 三端替换新的微信/支付宝赞赏码；
- 修复网盘下载弹窗嵌套滚动崩溃、设置子页重复标题栏、插件按钮文字截断、悬浮加号被虚拟导航键遮挡、弹窗按钮样式等问题。

## 下载说明

- **Android**：`Shiyun-1.0.2-Android-arm64-v8a.apk`（单包，arm64-v8a，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.0.2-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.0.2-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.0.2-iOS-unsigned.ipa`（未签名 IPA，请使用 Sideloadly / AltStore / 爱思助手 / SideStore 以个人证书签名安装）
