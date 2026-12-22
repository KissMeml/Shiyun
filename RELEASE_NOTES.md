# 拾云 Shiyun 1.0.23 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **Android 按 miuix-skill 规范全面审计与修复**：
  - 状态收集统一改为 `collectAsStateWithLifecycle`，根壳层不再因下载统计高频重组；插件页轮询与任务监听绑定前台生命周期；
  - 云盘列表与网盘转存目录改用稳定实体 Key，修复搜索/排序后条目状态错位；补齐账号管理、开发者错误池等列表 Key；
  - 云盘 ViewModel 新增请求取消与代次保护，快速切目录/刷新不再被旧响应覆盖；UI 异步动作补全取消重抛与 `try/finally`；
  - 修复小飞机浏览器、外置网盘、插件编辑器、公告页、下载引擎页的主线程 IO 与取消吞掉问题；
  - 主题颜色模式重新接线：默认「拾云蓝」、动态取色、自定义种子色均实际生效；状态栏/导航栏图标随应用深浅色同步；
  - 下载页与引导/预览/支持/下载引擎页 Pager 统一关闭边缘过滚（`overscrollEffect = null`）；
  - 安全提示复制改用 Miuix Snackbar；修复重命名/分享/批量操作/分类编辑等 remember 缓存键，避免切换对象显示旧草稿；
  - 2 页切换统一 300ms EaseInOut，页面壳背景与玻璃采样层统一 `MiuixTheme.colorScheme.surface`；
- 保留 1.0.22 的 KernelSU 悬浮玻璃底栏、四拼块慢速开屏、自动更新与 TurboDL 0.7.0；
- 三端版本同步升级到 1.0.23（Android versionCode 25，iOS build 25）。

## 下载说明

- **Android**：`Shiyun-1.0.23-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.0.23-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.0.23-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.0.23-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
