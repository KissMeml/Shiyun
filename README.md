# 拾云 Shiyun

> 开源跨平台网盘分享链接解析与下载客户端：**Android · iOS · Windows**。
> 基于 [YunGet](https://github.com/jiayuxuan123/YunGet)（AGPL-3.0）二次开发，界面核心支持中英双语。
> 官网：[kissmeml.github.io/Shiyun](https://kissmeml.github.io/Shiyun/)（源码见 `docs/`，GitHub Pages 托管）。

**Shiyun (拾云)** turns cloud-drive share links, video links, GitHub releases and direct URLs into local downloads on Android, iOS and Windows. Parsing and downloads stay on-device; Shiyun ships no upstream analytics, community, version-policy or update-CDN services.

## 项目文档

- 架构与模块：[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)
- 构建与发布：[docs/BUILD.md](docs/BUILD.md)
- iOS 签名安装：[docs/IOS-SIGNING.md](docs/IOS-SIGNING.md)
- iOS 下载路线：[docs/IOS-DOWNLOAD-ROADMAP.md](docs/IOS-DOWNLOAD-ROADMAP.md)

> 兼容说明：Android 代码命名空间仍保留历史 `com.yunget.app`，应用 ID 自 1.5.0 起为 `com.kissmeml.shiyun`（旧包 `com.shiyun.app` 因华为安装器按包名误报而停用，旧版数据不继承，需重新安装登录）；`yung://` 协议与偏好键保留。用户可见品牌、界面与发布附件均已统一为 Shiyun / 拾云。

## 平台与产物

| 平台 | 技术栈 | GitHub Actions 产物 |
|---|---|---|
| Android 7.0+ | Kotlin / Jetpack Compose / MiuiX / Room / TurboDL 0.8.3-beta.2 | `Shiyun-<版本>-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名） |
| Windows 10/11 x64 | Go / MyGo / TurboDL 0.8.3-beta.2 | `Shiyun-<版本>-Windows-x64-Setup.exe` 安装版 + `Shiyun-<版本>-Windows-x64-portable.zip` 便携版 |
| iOS 15+ | SwiftUI + Go 解析核心（gomobile） | `Shiyun-<版本>-iOS-unsigned.ipa`（**未签名**，用个人证书自签安装） |

三端构建统一在 `.github/workflows/build.yml` 完成，推送 `main`、Pull Request 或手动 `workflow_dispatch` 均可触发。本地没有 Android SDK / macOS 也不影响出包。

## 支持能力

- **解析核心**：Windows 与 iOS 共用 Go 解析器（17 个网盘、视频平台、GitHub、直链、磁力/口令识别），Android 使用 Kotlin `core` 模块；各端都支持粘贴分享文本、提取码、目录浏览与多账号/多 Cookie。iOS 支持 WKWebView 网页登录自动提取 Cookie/Token（夸克、UC、百度、139、115、123、阿里、天翼、微云、沃盘、城通、PikPak）、账号密码直登（小飞机、蓝奏优享、蓝奏云、光鸭、123、迅雷，迅雷可走短信验证码）以及解析页相机扫码 / 相册图片识别二维码填入链接并自动开始解析。
- **下载加速**：三端统一使用 TurboDL 0.8.3-beta.2 原生引擎（iOS 通过 CI 自行编译的 `CTurboDL.xcframework` 接入完整协议）。Android 默认全局并发 32 线程，按网盘保留安全封顶；iOS 分片并发强制 HTTP/1.1，默认按网盘安全上限收敛（夸克 32、迅雷 8、百度 4 等），手动可选 16–512 线程，并支持与 Android 对齐的「分网盘并发」覆盖与安全兜底开关。
- **Android UI**：基于 MiuiX 0.9.5（HyperOS 风格组件 + 默认浅/深配色）、KSU 同款液态玻璃悬浮底部栏与拾云开屏动画。
- **iOS 网盘**：新增「网盘」Tab，登录后可直接进入个人网盘根目录、逐级浏览文件夹、搜索文件并点击下载（支持夸克、UC、迅雷、百度、123、139、115、阿里、天翼、微云、沃盘、城通、光鸭、蓝奏、PikPak）。
- **Android / Windows 下载**：内置 TurboDL 0.8.3-beta.2 C++20 原生引擎（HTTP/1.1/2/3、FTP/SFTP、HLS/DASH、BT/磁力），按偏移直写、断点续传与 SHA-256 校验；Android 可选 Gopeed 内核。
- **iOS 下载**：统一走 TurboDL（HTTP/1.1-3、FTP、SFTP、HLS/DASH、Metalink、磁力/BT），保存到「文件」App（`我的 iPhone › 拾云 › Downloads`），支持多连接分片、断点续传、暂停/继续、失败重试、直链过期自动换链与分享；iOS 26+ 界面全部使用系统原生 Liquid Glass 组件，旧系统保留经典界面。
- **中英双语**：应用名 `拾云 / Shiyun`；iOS 全量界面支持中英切换，Android/Windows 先覆盖核心流程与设置，长尾文案保留中文并持续补齐。
- **本地优先**：iOS 凭证保存到 Keychain；Android 使用 Keystore AES-256-GCM；Windows 使用本机凭据保护与加密备份。

## 去云取化说明

- 不包含上游匿名统计（Android 匿名统计、Google Analytics 未配置即关闭；Windows 匿名统计固定关闭）。
- 不请求上游社区、公告、版本策略、官网 releases 镜像与 `dl.yunl.us.ci` 下载 CDN。
- Android 不提供在线插件市场与默认插件源，仅保留本地 JS 插件导入、粘贴与内置编辑器；Windows 端保留本地插件管理。
- Android 应用内更新指向本仓库 `KissMeml/Shiyun` 的正式 GitHub Releases：启动/每日自动检查，下载后校验并调起系统安装器。
- 上游协议解析与 TurboDL 引擎（独立 MIT 项目）仍按原许可使用，版权与来源见 `NOTICE` 与 `LICENSE`。
- iOS 端 CI 从固定的 TurboDL 版本源码交叉编译 LibreSSL / curl / FFmpeg / libtorrent 与引擎本体，生成 `CTurboDL.xcframework`；依赖源码缓存与构建脚本见 `scripts/build-turbodl-ios.sh`。

## iOS 个人证书签名安装

GitHub Actions 产出的是**未签名 IPA**，不会上传或保存任何 Apple 证书。拿到 `Shiyun-1.5.6-iOS-unsigned.ipa` 后：

1. 在电脑安装 [Sideloadly](https://sideloadly.io/) / AltStore / 爱思助手，或在 iPhone 上使用 SideStore；
2. 连接设备并导入未签名 IPA；
3. 使用你自己的 Apple ID（免费个人账号或付费开发者账号）签名并安装；
4. 免费 Apple ID 签名有效期 7 天，到期后重新签名即可。

详细步骤见 [docs/IOS-SIGNING.md](docs/IOS-SIGNING.md)。如要在 CI 直接产出已签名 IPA，请在仓库 Secrets 配置 `IOS_P12_BASE64`、`IOS_P12_PASSWORD`、`IOS_PROVISIONING_PROFILE_BASE64`、`IOS_TEAM_ID`、`IOS_KEYCHAIN_PASSWORD` 后再接签名步骤（当前工作流未启用）。

## 从源码与 CI 构建

完整说明见 [docs/BUILD.md](docs/BUILD.md)。核心命令：

```bash
# Windows（Go 后端与测试，本地有 Go 即可）
cd shiyun-mygo && CGO_ENABLED=0 go test ./...

# 三端打包：推送后在 GitHub Actions 的 build 工作流下载 artifacts
git push origin main
```

## 开源协议与致谢

- 本项目遵循 **GNU AGPL-3.0**，详见 [LICENSE](LICENSE) 与 [NOTICE](NOTICE)。
- 上游项目：[YunGet](https://github.com/jiayuxuan123/YunGet) · [YunX](https://github.com/CYQawa/YunX)
- 下载引擎：[TurboDL](https://github.com/jiayuxuan123/TurboDL)（MIT）
- 本项目为独立二开分支，与上游维护者无隶属或背书关系；上游名称与商标归其权利人所有。
