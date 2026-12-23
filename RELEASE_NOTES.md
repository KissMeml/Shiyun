# 拾云 Shiyun 1.3.1 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **修复 iOS 账号登录串号（迅雷登录后跳到百度并写入错误 CK）**：
  - 网盘列表改用稳定身份并使用 value 导航，登录页提前捕获平台 key，不再因登录后列表重排把迅雷凭证写入百度；
- **iOS 账号登录界面统一去掉手动粘贴 Cookie / Token**：
  - 网盘统一走网页登录；没有网页登录的网盘走账号密码 / 短信登录；
  - 新增小红书、哔哩哔哩网页登录配置（小红书补充桌面宽度视口适配）；
  - 账号页只显示当前登录状态与退出登录；
- **iOS 下载线程上限提升**：
  - 自动模式按网盘安全上限并发（夸克/123/139 等 32，天翼/微云/沃盘 64，迅雷 8、百度 4）；
  - 手动可选 16 / 32 / 64 / 128 / 256 线程，引擎总连接预算提升到 512（HLS/DASH 分片仍最多 16 路）；
- **iOS 26 界面细节修复**：
  - 去掉网盘列表右侧重复箭头；
  - 粘贴/扫码与下载操作按钮使用 `GlassEffectContainer` 组合，减少液态玻璃边缘叠压；
- **CI 缓存优化**：
  - 缓存 gomobile / gobind 与编译好的 xcodegen（macOS Intel 无 Homebrew bottle）；
  - 依赖缓存 key 与构建脚本解耦并支持恢复；
  - 缓存 TurboDL 引擎构建产物与合并后的 `libCTurboDL.a`，版本不变时跳过引擎重编；
  - iOS job 命中缓存后约 5 分钟（冷启动约 28 分钟）；
- 保留 1.3.0 的三端统一下载引擎（iOS TurboDL 完整协议）与 iOS 26 原生 Liquid Glass 界面；
- 三端版本同步升级到 1.3.1（Android versionCode 49，iOS build 49）。

## 下载说明

- **Android**：`Shiyun-1.3.1-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.3.1-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.3.1-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.3.1-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
