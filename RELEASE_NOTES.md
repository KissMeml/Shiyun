# 拾云 Shiyun 1.4.27 平板适配测试版

## Android 平板 / 大屏适配（测试版）

- 宽度 ≥600dp 自动从悬浮底栏切换为左侧 NavigationRail；≥840dp 启用双栏：
  - 解析页：左输入 360dp 常驻 + 右解析结果/分享目录/视频/网页。
  - 我的网盘：左网盘/账号 280dp + 右嵌入式网盘目录浏览，切换网盘保留当前目录与多选状态。
  - 下载管理：左任务列表 340dp + 右实时详情/操作（进度、速度/ETA、连接数、任务 ID、错误与暂停/继续/删除/分享等）。
  - 设置页：现代 UI 左分类右内容；经典 UI 与各二级设置页在平板最大 860dp 居中。
- 共享 AlertDialog / ModalBottomSheet 在平板最大 600dp 居中；外接键盘支持 Ctrl+1..4 切 Tab、Esc 关闭主要覆盖层（文本输入/输入法组合态不拦截）。
- 窗口配置：接入 WindowSizeClass 断点，`MainActivity` 增加 `resizeableActivity="true"`；分屏/自由窗口/折叠屏展开按窗口宽度切换布局，状态尽量保存。
- 修复 Android 网盘/分享目录最后一项被悬浮底栏遮挡：列表底部留白改为自适应（手机 Compact 112dp、Rail 24dp），覆盖夸克、UC、百度、139、115、123、迅雷、光鸭、蓝奏、蓝奏优享、分享目录等。
- 包含 1.4.26 的 Android 新包名 `com.kissmeml.shiyun`（规避华为安装器按旧包名误报）与同步后的应用内更新内容。
- 包含 1.4.24 的 iPad 原生侧栏与统一背景、1.4.23 的 iPad 液态玻璃、1.4.21 的 iOS 限流恢复。

> 说明：本版平板适配为测试版，完整 Android Gradle 编译与真机验证由本次 CI 和真机验收完成；已知未做项：折叠屏铰链避让、部分独立全屏页限宽、外接键盘在部分二级页的 Esc 接管。

## 下载

- **Android**：`Shiyun-1.4.27-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名，包名 `com.kissmeml.shiyun`）
- **Windows 10/11 x64**：`Shiyun-1.4.27-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.4.27-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.4.27-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）

## 版本

- 三端版本同步升级到 1.4.27（Android versionCode 77，iOS build 77）。
