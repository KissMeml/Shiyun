# 拾云 Shiyun 1.0.4 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **iOS 界面现代化重设计**：全新渐变背景与圆角玻璃卡片、悬浮胶囊底部导航、胶囊按钮、图标色块与重新设计的解析 / 网盘 / 下载 / 设置 / 支持开发页面；
- **iOS 下载并发**：大文件（≥8MB）最多 8 路后台 Range 分片并行下载并合并，不支持 Range 自动回退单连接；
- **Android 下载提速**：默认全局并发提升到 32 线程，夸克/123/139/天翼/微云/沃盘等可直接使用 32 连接；百度/迅雷等风控严格平台保留安全封顶并支持手动调节；
- **CI 与测试修复**：Android SDK 安装固定为 `platforms;android-37.2` + `build-tools;37.0.0`，setup-java 升至 v5；Android 发布前自动校验 APK 签名证书；修复 Windows 右键菜单 UI 测试偶发时序问题；
- **文档与旧命名整理**：重写 `PRODUCT.md`/`DESIGN.md`、新增架构说明、修正构建与 iOS 路线图文档；重命名旧 `YunGet` 文件/诊断导出/资源名（保留历史包名、scheme 与偏好键兼容升级）；
- 打开 App 不再自动弹出「更新内容」，仍可在设置页手动查看；三端 Release 附件统一为 `Shiyun-版本-平台` 命名。


## 下载说明

- **Android**：`Shiyun-1.0.4-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.0.4-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.0.4-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.0.4-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
