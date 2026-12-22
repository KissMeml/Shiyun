# 拾云 Shiyun 1.0.27 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **iOS 双 UI 正式合入**：
  - iOS 26+（Xcode 26 SDK 编译）使用系统原生 Liquid Glass：卡片走 `.glassEffect(.regular, in: RoundedRectangle)`，悬浮底部导航栏走 `.glassEffect(.regular, in: Capsule())`；
  - iOS 15–25 保持经典不透明卡片与胶囊底栏，不做仿玻璃；
  - 构建工作流自动选择 Xcode 26（已实测 Xcode 26.3 编译归档通过），旧 Xcode 自动走经典 UI；
- **iOS 迅雷新增内嵌网页登录**：
  - 设置 → 迅雷云盘新增「网页登录（推荐）」，内嵌 WKWebView 打开 `pan.xunlei.com`，自动从 localStorage/sessionStorage 提取 access_token / refresh_token / sub / device_id 并验证保存；
  - 保留原有账号密码 / 短信验证码登录与手动粘贴 JSON 方式；
- **同步 YunGet v2.8.16 核心更新**：
  - 混合多链接识别去重与提取码就近配对、解析页批量预检；
  - 移动云盘新域名 `caiyun.139.com`、115 下载域名与 `platform = "pan115"`；
  - 夸克/UC 取链失败立即清理临时转存目录；启动清理过期更新缓存；远程图片缓存 24 MiB 上限与 `onTrimMemory`；
  - Snackbar 队列防死锁、设置页检查更新内联状态、预测性返回容器更新；
  - Windows 任务状态 300ms 防抖写盘、SHA-256 脏检查、速度历史防泄漏、启动清理旧更新缓存、修复手动查更被吞；
- 保留 1.0.25 MiuiX 默认蓝白配色与 1.0.24 Android 12 RuntimeShader 崩溃修复；
- 三端版本同步升级到 1.0.27（Android versionCode 29，iOS build 29）。

## 下载说明

- **Android**：`Shiyun-1.0.27-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.0.27-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.0.27-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.0.27-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
