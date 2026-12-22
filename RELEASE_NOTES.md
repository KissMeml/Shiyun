# 拾云 Shiyun 1.2.5 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **修复 iOS 26 现代 UI 点击网盘子文件夹无反应**：
  - iOS 26 现代网盘页从旧 `NavigationView` + destination NavigationLink 迁移到 `NavigationStack(path:)` + `DriveFolderRoute` value 导航，逐级进入子文件夹在 Liquid Glass 界面下恢复正常；
  - iOS <26 轻量 UI 保持原有原生 List 导航不变；
- 保留 1.2.4 iOS 迅雷文件取链修复与下载反馈、1.2.3 三端波浪进度条、1.2.2 迅雷登录修复；

- **修复 iOS 迅雷网盘文件点击下载无反应**：
  - Go 端迅雷文件详情取链接口对齐 Android，补齐 `thumbnail_size / with` 参数，修复无法拿到直链的问题；
  - iOS 点击下载立即把按钮切为加载态（修正 @Published Set 原地修改不触发刷新）；解析失败/链接无效时弹出底部错误提示，不再静默；
- 保留 1.2.3 iOS/Windows 波浪下载进度条、1.2.2 迅雷登录修复；

- **iOS 下载进度条新增流动波浪动画**：Canvas + TimelineView 绘制，下载中波浪滚动，暂停/失败自动静止，低端机保持轻量；
- **Windows 下载进度条新增流动波浪动画**：MyGo Painter 绘制波浪高亮，存在传输中任务时以约 12fps 触发重绘，其余状态保持静态；
- 保留 1.2.2 迅雷修复（独立短信验证完整请求、网页登录提取加固、Android 退出清 WebView 会话、iOS 钥匙串保存兜底）与 1.2.1 Android 波浪进度条；

- **修复迅雷短信验证码发送失败[13]**：
  - 根因：迅雷密码登录触发 `review_panel` 后不能复用其设备/creditkey 继续发短信；短信验证码应走独立流程；
  - Go 解析桥改为独立 `sendsms` 挑战，并补齐官方请求体缺失的 `appid / peerID / sequenceNo / netWorkType / hl` 等字段；`smslogin` 同步补齐；错误信息不再重复拼接 `[13]`；
  - Android 仓库同步改为独立短信挑战，避免 review 状态污染；
- **iOS 迅雷网页登录凭据提取加固**：扫描 localStorage/sessionStorage 所有键并递归查找 access_token，兼容页面改版后的存储键；
- **修复 Android 迅雷无法退出登录**：退出/删除账号时清理 pan.xunlei.com 等站点的 WebView Cookie 与 localStorage，避免退出后网页登录再次自动带回旧账号；
- **修复 iOS 老机型账号保存失败**：Keychain 保存改为仅更新数据字段，失败时删除旧项重新添加并放宽 accessibility 兜底；
- 保留 1.2.1 Android 波浪进度条、1.2.0 迅雷手机 UA 网页登录与 iOS 双 UI、1.0.26 YunGet v2.8.16 核心同步；

- **修复 Android 下载进度条不动**：恢复使用 Material 3 Expressive 原生 `LinearWavyProgressIndicator`，去掉迁移 MiuiX 时误替换成的静态 `LinearProgressIndicator` 兼容桩；下载中进度条重新显示滚动的波浪动画；

- **iOS 双 UI 体系**：iOS 26+ 使用原生 Liquid Glass 卡片与悬浮底栏；iOS 26 以下使用第一版轻量原生 `TabView + List/Form` UI，去掉渐变与卡片阴影，旧设备更流畅；
- **迅雷登录全面修复**：
  - 网页登录改用手机 UA 打开 `pan.xunlei.com`（Android 手机 Chrome UA / iOS iPhone Safari UA），自动点击「登录查看我的云盘」直达官方登录页，支持双指缩放；
  - 账号密码触发安全验证后，Go 解析桥与 Android 仓库复用同一 deviceId 并透传 review creditkey/token，修复短信验证「身份信息已失效[13]」/「拉取验证页面[1007]」；
- **下载反馈**：iOS / Android 点击下载入队后明确提示「已添加到下载」，iOS 提供底部轻提示；
- **同步 YunGet v2.8.16 核心更新**：混合多链接识别去重与提取码配对、移动云盘/115 域名修复、夸克临时转存清理、缓存与图片内存上限、Snackbar 队列防死锁、预测性返回更新、Windows 写盘防抖/脏检查/更新缓存清理；
- **Android MiuiX 蓝白配色与稳定性**：恢复 MiuiX 默认蓝白配色、修复 Android 12 RuntimeShader 启动崩溃、全量生命周期感知状态收集与云盘请求取消保护；
- 三端版本同步升级到 1.2.5（Android versionCode 39，iOS build 39）。

## 下载说明

- **Android**：`Shiyun-1.2.5-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.2.5-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.2.5-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.2.5-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
