# Product

## 项目定位

**拾云 Shiyun** 是基于 YunGet（AGPL-3.0）二次开发的独立开源项目，面向需要把网盘分享链接、视频链接、GitHub Release 与直链变成本地文件的用户。三端均为本机解析、本机下载，不设中转服务器，不上传账号或文件内容。

## 平台

| 平台 | 实现 | 产物 |
|---|---|---|
| Android 7.0+ | Kotlin / Jetpack Compose / MiuiX / Room / TurboDL | arm64-v8a 单 APK，固定发布签名，支持应用内自动更新 |
| Windows 10/11 x64 | Go / MyGo 原生界面 / TurboDL | NSIS 安装版与便携 ZIP |
| iOS 15+ | SwiftUI（iOS 26 原生 Liquid Glass）/ Go gomobile 解析桥 / TurboDL | **未签名** IPA，用户用个人证书自签安装 |

## 核心能力

- 网盘解析：夸克、UC、迅雷、百度、123、139、115、阿里、天翼、微云、沃盘、城通、光鸭、蓝奏、蓝奏优享、小飞机、PikPak；另含视频平台、GitHub 与磁力/直链识别。
- 下载：三端统一使用 TurboDL 0.8.3-beta.2 原生引擎（iOS 通过自建 `CTurboDL.xcframework`），支持 HTTP/1.1-3、FTP、SFTP、HLS/DASH、Metalink、磁力/BT、多连接分片、断点续传、暂停/继续与直链自动换链；分片并发强制 HTTP/1.1 并按网盘安全上限收敛。
- iOS 登录与网盘：支持网页登录自动提取 Cookie、账号密码登录、迅雷短信验证与手动粘贴 Cookie/Token；「网盘」Tab 支持 15 个网盘目录浏览、搜索与下载。
- 本地插件：Android 只保留从文件/粘贴/内置编辑器导入本地 JS 插件；Windows 保留本地插件管理与插件市场管理能力；无默认上游插件源。
- iOS 26+ 界面全部使用系统原生 Liquid Glass 组件（TabView、NavigationStack、Toolbar、glass 按钮）；iOS 15–25 保留经典界面。
- 数据安全：Android 使用 Keystore AES-256-GCM，iOS 使用 Keychain，Windows 使用本机凭据保护；不包含上游匿名统计、社区、版本策略服务或官网下载 CDN。

## 边界与约束

- 所有构建由 GitHub Actions 完成，本地不要求 Android SDK 或 Xcode。
- 版本号事实来源：`gradle.properties`、`ios/project.yml`、`shiyun-mygo/internal/version/version.go` 与 `.github/workflows/build.yml` 中的 `APP_VERSION`；每次发版必须同步递增 Android `versionCode`/`versionName` 与三端版本号，否则应用内更新检测不会触发。
- Android 代码命名空间仍保留 `com.yunget.app`（历史兼容）；应用 ID 自 1.4.26 起为 `com.kissmeml.shiyun`（旧 `com.shiyun.app` 因华为误报停用，旧数据不继承）；用户可见品牌、协议 scheme 与导出文件名使用 Shiyun/拾云。
- Android 固定发布证书随仓库提交以便 CI 与本地稳定签名；详细目录见 `keystore/README.md`。公开仓库场景下需认识到私钥暴露风险，后续若轮换需评估用户覆盖升级迁移。
- iOS 交付物始终为未签名 IPA；工作流不会保存任何 Apple 证书或描述文件。

## 证据来源

- 架构与模块：`docs/ARCHITECTURE.md`
- 构建与产物：`docs/BUILD.md`
- iOS 签名：`docs/IOS-SIGNING.md`
- iOS 下载路线：`docs/IOS-DOWNLOAD-ROADMAP.md`
- 分发与说明：`README.md`、`RELEASE_NOTES.md`
