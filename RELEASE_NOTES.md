# 拾云 Shiyun 1.5.0 正式版

## Android 平板 / 大屏适配（正式版）

- 宽度 ≥600dp 使用左侧 NavigationRail；≥840dp 启用双栏：
  - 解析页：左输入 360dp + 右解析结果/分享目录/视频/网页。
  - 我的网盘：左网盘/账号 280dp + 右嵌入式网盘目录浏览，切换网盘保留目录与多选状态。
  - 下载管理：左任务列表 340dp + 右实时详情/操作。
  - 设置页：现代 UI 左分类右内容；经典 UI 与二级设置页最大 860dp 居中。
- 折叠屏：接入 `androidx.window`，垂直铰链自动调整 Expanded 左右分栏，水平铰链/普通设备安全回退。
- 独立全屏页：外部网盘网页登录（内容 860dp、登录弹窗 600dp）、扫码页、下载引擎、插件市场/编辑器在平板居中限宽。
- 弹窗/底部弹窗在平板最大 600dp 居中；外接键盘支持 Ctrl+1..4 切 Tab，Esc 关闭下载详情/多选、网盘子目录、设置子页与主要覆盖层（文本编辑态不拦截）。
- 修复 Android 网盘/分享目录最后一项被悬浮底栏遮挡：列表底部留白自适应（Compact 112dp、Rail 24dp），覆盖夸克、UC、百度、139、115、123、迅雷、光鸭、蓝奏、蓝奏优享、分享目录等。
- 状态保存、旋转/分屏/自由窗口断点切换、Rail 模式 Snackbar 避让。

## Android 其他

- 正式包名 `com.kissmeml.shiyun`（旧 `com.shiyun.app` 因华为安装器按包名误报停用；旧包用户需卸载重装，重新登录即可；之后正常覆盖升级）。
- 应用内「更新内容」弹窗同步为当前版本条目。

## 其他平台包含更新

- iOS：iPad 原生侧栏（`TabView(.sidebarAdaptable)`）与统一背景、液态玻璃、侧栏实时下载速度与最近任务、下载限流并发自动恢复（TurboDL fork 补丁）。
- Windows：响应式下载页局部刷新（修复暂停按钮闪烁/点击丢失）、大列表分批渲染、设置/日志锁解耦、下载停滞恢复与测速平滑。
- 下载引擎保持 **TurboDL 0.8.1 稳定版**（含 iOS fork 限流恢复补丁）；上游 0.8.2 目前仍为 beta，不进入正式版，后续单独测试验证后再升级。

## 下载

- **Android**：`Shiyun-1.5.0-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名，包名 `com.kissmeml.shiyun`）
- **Windows 10/11 x64**：`Shiyun-1.5.0-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.5.0-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.5.0-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）

## 版本

- 三端版本同步升级到 1.5.0（Android versionCode 78，iOS build 78）。
