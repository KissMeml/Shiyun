# 拾云 Shiyun 1.0.1 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **三端支持开发二维码已更换**：Android、Windows 替换为新的微信 / 支付宝赞赏码；iOS 新增「设置 → 支持 → 支持开发与求星标」页面，包含微信、支付宝赞赏码与 GitHub Star 入口；
- **iOS 新增「网盘」Tab**：登录后可直接进入个人网盘根目录、逐级浏览文件夹、搜索文件并点击下载，支持夸克、UC、迅雷、百度、123、139、115、阿里、天翼、微云、沃盘、城通、光鸭、蓝奏、PikPak 15 个网盘；
- **iOS 版本号修复**：设置页从应用 Bundle 读取版本，不再显示写死的 0.1.0；
- **Android 插件市场已移除**：删除在线插件市场、插件源管理、官方插件源引用和数据库 `plugin_source` 表，仅保留本地 JS 插件导入、粘贴与编辑器；
- **Android 自动更新修复**：版本号提升到 1.0.1（versionCode 3），旧版 1.0.0 现在可以正常检测到本次更新；更新 APK 下载完成后自动调起系统安装器，固定发布证书支持覆盖安装；
- 修复网盘下载弹窗嵌套滚动崩溃、设置子页重复标题栏、插件按钮文字截断、悬浮加号被虚拟导航键遮挡、弹窗按钮样式等问题。

## 下载说明

- **Android**：`app-arm64-v8a-release.apk`（单包，arm64-v8a，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.0.1-x64-Setup.exe`（安装版）或 `Shiyun-1.0.1-windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.0.1-unsigned.ipa`（未签名 IPA，请使用 Sideloadly / AltStore / 爱思助手 / SideStore 以个人证书签名安装）
