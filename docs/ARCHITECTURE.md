# 架构说明

## 目录

```
app/                 Android 客户端（Kotlin / Compose / MiuiX / Room）
core/                Kotlin 共享解析、模型、下载策略（Android 使用）
shared-ui/           Compose 共享主题与组件（Android）
ios/Shiyun/          iOS SwiftUI 客户端 + gomobile 结果解析桥
shiyun-mygo/         Windows Go 客户端、MyGo 原生 UI、Go 解析核心、更新器
  internal/parser/   网盘解析/目录/下载直链（Windows + iOS 共用）
  internal/plugin/   JS 插件沙箱与校验
  internal/updater/  GitHub Release 更新检测与下载校验
  mobilebridge/      gomobile 导出给 iOS 的 JSON 桥
keystore/            Android 固定发布签名（见 keystore/README.md）
.github/workflows/   三端构建与 Release 同步
```

## 解析核心

- Android 使用 Kotlin `core`：负责分享链接、网盘 API、视频站解析与模型。
- Windows/iOS 使用 Go `internal/parser`：通过 `mobilebridge` 以 JSON 暴露 `Resolve`、`ListShareDir`、`ListDriveDir`、`ResolveDownloadLink`、Cookie 验证与登录等方法。
- 两套解析实现需保持能力对齐；新增平台或协议变更时优先检查两端测试与目录浏览支持。

## 下载数据面

- Android：TurboDL 0.8.3-beta.2 原生引擎（默认）或 Gopeed 可选内核；`ProviderDownloadPolicy` 提供按网盘的安全并发上限与用户覆盖；默认全局并发 32 线程；支持断点续传、动态分片、慢启动、镜像/多源回退与 APK 增量更新。
- Windows：Go 侧下载管理器调用 TurboDL Windows 原生 DLL；支持安装版（NSIS）与便携版，更新由 `internal/updater` 校验 SHA-256 后应用。
- iOS：`DownloadManager` 统一调用 TurboDL 0.8.3-beta.2 C API（`CTurboDL.xcframework`，由 `scripts/build-turbodl-ios.sh` 在 macOS CI 上编译 LibreSSL/curl/FFmpeg/libtorrent 与引擎）；支持 HTTP/1.1-3、FTP、SFTP、HLS/DASH、Metalink、磁力/BT、断点续传、分片重试与直链过期重解析。iOS 26+ 界面使用系统原生 Liquid Glass 组件，iOS 15–25 使用 `LegacyUI`。

## 凭证与存储

- Android：Room + Android Keystore AES-256-GCM；数据库 `yunget.db` / SharedPreferences 名保留历史兼容。
- iOS：Keychain 保存账号 Cookie/Token；下载文件写入「文件」App 的 `拾云/Downloads`。
- Windows：本地凭据加密与口令加密备份/WebDAV 同步。

## 发布与更新

1. 推送 `main` 触发 `.github/workflows/build.yml`，Android / Windows / iOS 三端并行构建。Android job 在打包后用 `keytool -printcert` 验证 APK 证书 SHA-256 与 `keystore/shiyun-release.jks` 一致。
2. Android 校验固定发布证书后构建 arm64-v8a 单 APK，重命名为 `Shiyun-<版本>-Android-arm64-v8a.apk`；Windows 生成 `Shiyun-<版本>-Windows-x64-Setup.exe` 与 `portable.zip`；iOS 生成 `Shiyun-<版本>-iOS-unsigned.ipa`。
3. 三个 job 完成后把资产上传到同名 GitHub Release；`.github/workflows/sync-release.yml` 可在不本地构建的情况下按 Actions run id 重新同步三端资产。
4. 发版必须同步递增以下位置：
   - `gradle.properties` 的 `shiyunVersion` 与 `app/build.gradle.kts` 的 `versionCode`
   - `ios/project.yml` 的 `MARKETING_VERSION` / `CURRENT_PROJECT_VERSION`
   - `shiyun-mygo/internal/version/version.go`（Windows）
   - `.github/workflows/build.yml` 的 `APP_VERSION` 与 `.github/workflows/sync-release.yml` 默认 tag
   - `RELEASE_NOTES.md` 与 `docs/BUILD.md` 中的版本文件名
5. Android 应用内更新从 GitHub Releases API 选择最高版本，按 ABI 选 APK 并校验 SHA-256，下载完成后自动调起系统安装器；版本比较以 `versionName` 为主，因此每次发版必须提升版本号。

## 已知技术债

- Keystore 私钥与口令随公开仓库提交（用户要求固定发布签名）；需权衡公开仓库泄露风险。
- iOS 构建暂用 `macos-15-intel` runner，GitHub/Apple 已提示 Intel macOS 支持将结束，后续需迁移 runner。
- Android 与 Go 的解析实现、登录与目录浏览支持需持续对齐。
- iOS 尚无自动化测试；Windows MyGo UI 测试存在偶发时序问题，已改用稳定帧 + 原始右键事件并等待重建完成。
- 历史包名 `com.yunget.app`、偏好键、`yung://` scheme 与备份标识保留兼容；用户可见品牌与文件名已统一为 Shiyun/拾云。
