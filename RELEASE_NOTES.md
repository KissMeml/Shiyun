# 拾云 Shiyun 1.5.5 三端修复版

## 1.5.5 更新

- 修复 Android 百度网盘单文件（>300MB）在「限速提示」确认后不下载的问题：限速提示弹出时文件操作弹窗会先关闭并清空选中文件，确认后下载逻辑直接静默返回。现在确认后会正常取链并弹出下载确认弹窗。
- 三端对齐百度网盘 >300MB 限速提示：Windows 桌面端/窄屏移动端与 iOS 均新增确认提示（iOS 可在「设置 → 传输 → 百度大文件限速提示」关闭），确认后正常开始下载。
- 三端持久化限流退让档位：迅雷等严格限流网盘触发 429/503 后按来源把降并发档位保存到本机（30 分钟内有效，下载成功后清除），应用重启或恢复任务时仍从低并发起步，不再重新按高覆盖并发拉满；Windows 首次限流退让算法同步对齐 Android（先收敛到安全上限再逐轮减半）。
- 三端同步升级到 1.5.5（Android versionCode 83，iOS build 83）；下载引擎保持 TurboDL 0.8.2。

## 1.5.4 更新（沿用）

- iOS 设置页视觉与交互优化：
  - 重新整理为品牌头部、通用、下载、传输、账号、支持与关于、诊断与日志、隐私与开源等清晰分组。
  - 统一彩色渐变图标与行式排版，补充当前设置摘要与说明文案；网盘与 GitHub 账号收进「账号与平台」二级页并显示已登录数量。
  - 「官方公告」入口新增重要公告未读角标；修正「最大同时下载任务数」设置页默认显示与引擎实际默认值不一致的问题。
  - iOS 26 Liquid Glass 现代界面与 iOS 15–25 经典界面共用同一套设置内容，避免设置项分叉；「分网盘并发」页同步优化图标、状态与档位样式。
- 三端同步升级到 1.5.4（Android versionCode 82，iOS build 82）；下载引擎保持 TurboDL 0.8.2，其余功能与 1.5.3 相同。

## 1.5.3 更新（沿用）

- 三端下载引擎升级到 **TurboDL 0.8.2 正式版**（2026-12-25 发布，上游已结束 beta）：
  - 高并发 HTTPS 下载加入全尺寸 TLS 波次节流与预热连接复用，消除冷 TLS 握手停顿（512 并发基准快至 4.62x，峰值 socket 数减半）。
  - 分片级 HTTP 403/404 有限恢复：已通过并行身份校验的单分片瞬时 403/404 不再直接中断整任务；持续失效或过期直链仍快速失败。
  - 静默尾部批次回收：已提交 ≥75% 数据后按批次回收卡住的尾部慢分片（hang:64:32 快 2.85x，请求数减少 43%）。
  - RFC 9112 §9.8 keep-alive 失效保护：复用 HTTP/1.1 连接遇到零字节 EOF/重置时自动新建连接重试一次，不消耗任务重试次数，403/404 响应标记禁止复用。
  - 遥测指标扩展：CLI JSON 与原生 metrics API 新增 `new_connections`、`finished_requests`、`task_first_byte_us`、`tls_us_sum`。
- 三端 CI 直接使用上游 `jiayuxuan123/TurboDL` 的 `v0.8.2` 标签：Android SDK 由 CI 从上游源码发布 `dev.turbodl:*:0.8.2`，原生引擎取上游 `TurboDL-v0.8.2-polyglot-local.zip`；iOS 在 macOS CI 上由仓库内 `scripts/build-turbodl-ios.sh` 从上游源码自包含交叉编译 `CTurboDL.xcframework`，不再依赖任何外部 fork。
- iOS 引擎构建时应用仓库内 `scripts/patches/turbodl-rate-limit-recovery.patch`，保留原 fork 的「限流并发上限自动恢复」补丁（适配上游 v0.8.2）；Android/Windows 原生引擎原本即取自上游 Release，不受影响。
- 1.5.2 及之前全部修复与功能保持不变（UC/夸克登录态校验、横竖屏/折叠状态保持、平板大屏适配等）。

## 1.5.2 修复（沿用）

- 修复 UC / 夸克网盘登录保存不校验真实登录态：游客 Cookie 也带 `__pus`/`__puus`，旧版会兜底保存成「UC用户 / 夸克用户」，账号显示已登录，但打开网盘全部 401 / `require login [guest]`。
- `saveUCAccount` / `saveQuarkAccount` 现在必须通过 `/account/info` 验证为真实登录态（拿到昵称，或有效账号 ID/容量）才落库；游客/未登录 Cookie 会直接提示“未检测到登录态，请先完成登录”，不再产生假账号。
- 刷新会话 `refreshSession` 不再把 401/403 当成功；Cloud 列表遇到 HTTP 401 直接提示“登录已过期，请重新登录（HTTP 401）”。
- 已存在旧版保存的“UC用户/夸克用户”假账号需要到「我的网盘 → 账号管理」退出/删除后重新登录一次。

## 1.5.1 / 1.5.0 修复与功能（沿用）

- 修复 Android 跨 600dp 宽度断点（手机竖屏 ↔ 横屏、折叠屏展开/折叠、分屏/自由窗口拖拽）时，解析页已输入链接、提取码及页面内可保存状态丢失的问题。
- Android 平板 / 大屏适配：≥600dp 左侧 NavigationRail，≥840dp 解析/网盘/下载/设置双栏；折叠屏铰链避让；弹窗最大 600dp 居中；外接键盘 Ctrl+1..4 切 Tab、Esc 返回；网盘/分享目录底部留白自适应。
- Android 正式包名 `com.kissmeml.shiyun`（旧 `com.shiyun.app` 需卸载重装一次）；应用内「更新内容」同步为当前版本条目。
- iOS：iPad 原生侧栏、液态玻璃与统一背景、下载限流并发自动恢复。
- Windows：响应式下载页局部刷新、大列表分批渲染、下载停滞恢复与测速平滑。

## 下载

- **Android**：`Shiyun-1.5.5-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名，包名 `com.kissmeml.shiyun`）
- **Windows 10/11 x64**：`Shiyun-1.5.5-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.5.5-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.5.5-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）

## 版本

- 三端版本同步升级到 1.5.5（Android versionCode 83，iOS build 83），下载引擎 TurboDL 0.8.2。
