# 拾云 Shiyun 1.0.0 正式版

首个正式版，Android / iOS / Windows 三端同步发布。

## 本版更新

- 品牌统一为「拾云 / Shiyun」，三端使用全新「白瓷云」3D 图标；
- Android 全面迁移到 MiuiX 0.9.5（HyperOS 风格组件与配色），加入 KSU 风格液态玻璃悬浮底部栏与开屏动画；
- Android 移除在线插件市场、插件源管理及相关官方插件源引用，仅保留本地 JS 插件导入、粘贴与内置编辑器；
- Android 应用内自动更新接入 GitHub 正式 Releases：启动/每日自动检查新版本，下载后校验并自动调起系统安装器，使用仓库内固定发布证书支持覆盖安装；
- Android 修复网盘下载弹窗嵌套滚动崩溃、设置子页重复标题栏与空白、插件按钮文字截断、悬浮加号被虚拟导航键遮挡等问题；
- Android 精简为单个 `app-arm64-v8a-release.apk`，使用仓库内固定发布证书签名；
- iOS 新增网盘登录：12 个网盘支持内置官方网页登录自动提取并验证 Cookie，6 个网盘支持账号密码直登（迅雷支持短信验证码），所有网盘支持手动粘贴 Cookie / Token；
- iOS 最低支持 iOS 15.0，修复旧版启动闪退；交付物为未签名 IPA，可用个人证书自签安装；
- Windows 提供 NSIS 安装版与便携版，安装与升级保留已有账号、设置和下载记录；
- 移除上游社区、通知铃铛、匿名统计、版本策略默认服务、上游 Release 镜像与下载 CDN。

## 下载说明

- **Android**：`app-arm64-v8a-release.apk`（单包，arm64-v8a，固定发布签名）；旧测试签名包需卸载一次，之后可直接覆盖升级。
- **Windows 10/11 x64**：`Shiyun-1.0.0-x64-Setup.exe`（安装版）或 `Shiyun-1.0.0-windows-x64-portable.zip`（便携版）。
- **iOS 15+**：`Shiyun-1.0.0-unsigned.ipa`（未签名 IPA，请使用 Sideloadly / AltStore / 爱思助手 / SideStore 以个人证书签名安装）。
