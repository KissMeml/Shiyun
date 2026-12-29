# 拾云 HarmonyOS NEXT 适配方案

> 原则：**现有 Android / iOS / Windows / Go 代码保持不动**。鸿蒙端在 `harmony/` 内独立演进，通过协议与桥接复用现有能力；只有经过明确评审后才会反向改动共享代码。

## 1. 现状矩阵

| 能力 | 现有端 | HarmonyOS 现状（M0） | 后续方案 |
|---|---|---|---|
| 链接识别（Detect） | Go `internal/parser` / Kotlin core | ✅ 纯 ArkTS `LinkDetector`，规则对齐 Go | 与 Go 测试用例保持同步；后续可改为调用原生核并保留本地兜底 |
| 网盘分享在线解析 | Go parser（Windows/iOS）、Kotlin core（Android） | ✅ 已接入 Go 解析核（`libshiyun_core.so` + `libshiyun_napi.so`），支持 resolve / 目录浏览 / resolveDownloadLink（无 Cookie，待真机验证） | 真机验证；补账号登录与 Cookie |
| 目录浏览 / 登录 / Cookie | 各端已有 | ✅ 分享目录浏览、网页登录（扫描/手机号/账号密码均在官网页面内完成）已接入；凭证由 Asset Store Kit 加密保存（单账号）；多账号与扫码快捷入口待补 | 多账号切换；真实账号回归网页登录提取规则 |
| 直链下载 | TurboDL / 系统能力 | ✅ 已内置 TurboDL C++20 引擎（精简 HTTP/HTTPS 版，NAPI 桥接，待真机验证） | 真机验证；后续补 HLS/DASH 与 BT |
| 下载导出 | 各端写公共目录/文件 App | ✅ 完成后经 `DocumentViewPicker` 导出 | 评估直接写入系统 Download 目录 |
| 双语界面 | iOS 全量、Android/Windows 核心 | ✅ 中文默认 + 英文切换（`L10n.t`） | 持续补齐长尾文案 |
| 深色模式 | 各端支持 | ✅ `resources/dark` 资源 | 跟随系统 |
| 扫码 / 网盘 Tab / 更新 | 各端已有 | ❌ | M2–M4 |
| 自动化构建 | GitHub Actions 三端 | ✅ 本地已用 OpenHarmony SDK 26 + hvigor CLT 编出并签名 HAP（`harmony/dist/`）；尚未接 GitHub Actions | 见 §7 |

### 2026-12-25 最新进展

- **UI 改为鸿蒙原生 ArkUI 组件**：底部 `Tabs` + `BottomTabBarStyle` + 系统 symbol 图标；各页使用 `List`/`ListItem`、`Chip`、`ButtonStyleMode`、`SymbolGlyph` 与 `sys.color.*` 系统颜色 token；模拟器验证无崩溃、四页渲染正常。
- **Go 解析核已接入应用**：`libshiyun_core.so` / `libshiyun_napi.so` 放入 `entry/libs/arm64-v8a/`；`CoreBridge` 默认 `NativeCore` 调用 `resolve` / `listShareDir` / `resolveDownloadLink` / `verifyLoginCookie` / `listDriveDir`；`ResolveView` 支持文件夹点击打开与返回上一级；`DownloadService.start` 在提交引擎前先把分享条目换成下载直链并自动带上已登录账号 Cookie。
- **账号体系与加密存储**：`SecretStore` 使用 HarmonyOS Asset Store Kit 按账号 id 将 Cookie/Token 加密存入系统资产库，`AccountStore` 仅把元数据写入 preferences 并在首次加载时迁移旧明文凭证；支持同平台多账号与默认账号切换（`addAccount` / `updateAccount` / `setActive` / `remove` 自动提升剩余账号 / `replaceAll` 备份恢复），`cookiesJson` 每平台取默认账号；`AccountsView` 仅保留网页登录入口（不再提供 Cookie 粘贴、账号密码、短信验证码表单）；`WebLoginView` 通过 `WebCookieManager.fetchCookieSync` 与 `runJavaScript` 提取凭证并自动校验保存。
- **下载能力增强**：`DownloadService` 持久化任务并在启动时恢复，未完成任务用同一 `stableKey` 复用 TurboDL checkpoint 续传；设置页可调最大并发、单任务连接数、全局限速、失败自动重试、DoH 并即时生效；下载页支持搜索、状态筛选、多选批量、失败重试、实时速度/ETA/线程数/总速度统计与窄屏详情；重复提交同一文件会被拦截；支持手动添加下载（`addManual`，直链 + 可选文件名，按 URL 路径自动命名）与已完成任务重命名（`renameCompletedTask`，同步重命名本地文件与任务记录）。
- **网络与诊断**：设置页新增 DoH 预设/自定义配置并透传到 TurboDL `dohUrl`；新增下载代理（http/https/socks5/socks4）透传 `proxy` 与 GitHub 镜像前缀（在 `CoreBridge` 对 `github` 条目下载地址应用，行为与 Go `applyGitHubMirror` 一致）；诊断卡片汇总引擎能力与运行状态、任务与设置（含 DoH/代理/镜像），使用 `@kit.NetworkKit` 对目标地址发起 Range 请求测量状态码与耗时，结果可复制；每次诊断写入 `DiagnosticStore` 保留最近 10 条历史。
- **开发菜单**：设置页新增独立「开发菜单」分类（窄屏为卡片），显示账号/收藏/历史/任务/诊断历史/日志统计，支持重置下载设置、清空下载任务记录、清空解析历史/收藏/诊断历史/运行日志、复制应用信息，破坏性操作统一 `AlertDialog` 确认并写 AppLog。
- **更新检查与深链**：`UpdateChecker` 通过 GitHub Release API（支持 GitHub 镜像回退）比较版本并在启动时自动提示（每个版本一次），设置页提供手动检查、更新说明、下载 HAP 到下载列表与打开发布页；`EntryAbility` 注册 `ohos.want.action.viewData` + `yung://resolve` / `shiyun://resolve`，`DeepLinkStore` 统一解析 URI/参数并分发到解析页自动解析。
- **转存 / 配额 / 网盘文件管理**：新增 `SaveToDriveView`（转存到网盘目录选择与保存）、网盘账号配额进度条、网盘浏览页新建文件夹/刷新/重命名/批量删除；Go 桥新增 `ShiyunSaveShareToDrive`、`ShiyunFetchQuota`、`ShiyunDeleteDriveItems`、`ShiyunRenameDriveItem`、`ShiyunCreateFolder`（`shiyun-mygo/mobilebridge/drive_extra.go` 仅新增文件，不改现有文件），NAPI 与双 ABI 原生库已重编。
- **网盘分享 / 移动 / 上传**：网盘浏览页工具栏新增「上传文件」，多选模式新增「分享 / 移动」；`DriveShareView`（`createShareLink`：夸克/UC/百度/115/123/迅雷/移动云盘/光鸭，提取码模式按平台区分，生成链接文案一键复制）、`DriveMoveView`（`moveDriveItems` + 目录逐级选择）、`DriveUploadView`（`DocumentViewPicker` 多选文件、复制进应用缓存、逐个 `uploadLocalFile`、显示进度与取消、结束后清理缓存）；Go 桥在 `shiyun-mygo/mobilebridge/share_extra.go`（新增文件）实现 uc/123/移动云盘/光鸭分享，`drive_extra.go` 追加 `MoveDriveItems` / `UploadLocalFile`，`internal/parser/c139_sign_export.go` 仅导出既有 `c139SignHeader`；NAPI `libshiyun_napi.so` 与双 ABI 库已重编。
- **并发任务诊断**：网络诊断卡片可对目标地址运行 1/2/3 并行真实下载任务，输出完成数、耗时、合计平均速度并写入诊断历史，测试任务结束后自动清理。
- **平台品牌资源**：补齐 `resources/base/media/logo_*.png`（仓库现有 Android/iOS 平台图标 + 官方站点补充阿里云盘/天翼云盘/腾讯微云/联通沃盘/PikPak），`Providers.ets` 统一中文名称与图标映射，网盘/账号/下载/解析/设置/网页登录全部改用官方图标。
- **深色模式核对**：全部页面使用 `sys.color.*` 动态语义色，已切换系统深色实测解析/网盘/设置页面无白底或低对比残留；硬编码颜色仅保留阴影黑色与扫码遮罩。
- **下载/账号页深色与交互补充**：深色下两类空状态卡片化、移除按钮统一警示色、任务卡/平台胶囊/设置分类/收藏历史条目增加 `clickEffect` 按压反馈。
- **界面细节与动效**：统一卡片阴影与图标容器；Tabs 切换动画、侧边导航与设置分类图标缩放/底色过渡；解析输入聚焦描边、按钮内嵌 LoadingProgress、折叠区 animateTo、结果/任务卡进出场过渡与空状态引导卡；下载进度平滑动画与状态色过渡；网盘比例进度条与默认账号高亮；扫码框扫描线动画。
- **下载页交互**：任务卡片支持左滑操作（按状态显示暂停/继续/重试/导出 + 删除）；单项删除、详情移除与多选批量删除均使用 `AlertDialog` 二次确认；任务详情展示实际下载地址。
- **应用内预览**：新增 `PreviewTypes` 与全屏 `PreviewView`，支持图片（Pinch 缩放、双击还原、缩放比例提示）、视频（AVPlayer + XComponent Surface，Android Media3 风格覆盖式控制条：播放/暂停、时间、进度条、0.75x–2x 倍速、全屏沉浸且隐藏系统栏与顶部栏、播放中自动隐藏控件、点击画面切换显隐、缓冲指示）、音频（AVPlayer 播放器界面）、文本（前 512KB、可复制、截断提示；字节缓冲严格 UTF-8 → GBK → ISO-8859-1 解码）；`.md` / `.markdown` 由 `Markdown.ets` 离线解析渲染（标题、粗体/斜体/删除线/行内代码/链接、引用、列表、围栏代码块、分割线、图片占位、表格行），相对链接按源地址补全；解析结果、网盘浏览页、已完成下载详情均提供预览入口；远程文件先经 Go 核取直链与请求头，网络请求失败/格式不支持时给出错误与重试；播放器按状态机在 initialized 后绑定 surfaceId，打开预览自动收起输入法。
- **解析页收藏与历史**：新增 `ResolveStore` 持久化收藏与历史（历史最多 15 条）；解析页支持收藏当前链接/提取码、收藏夹展开与删除、快捷方式固定与横向卡片、最近解析列表单条删除与清空；收藏标题在解析成功后自动更新为条目名。
- **剪贴板建议与扫码**：使用原生 `PasteButton` 安全控件获得临时剪贴板授权，检测到链接时展示建议卡并支持「忽略 / 粘贴并解析」；扫码使用 ArkWeb 加载本地 `scan.html` + 随包 `jsQR.js`，申请相机权限后全屏实时识别，通过 `javaScriptProxy` 回传结果并自动解析；扫描页支持「从相册选择」——`PhotoViewPicker` 选图后 ImageKit 解码缩放并打包为 JPEG data URL 交给 jsQR，识别期间暂停相机取帧。
- **设置页备份与日志**：`BackupService` 使用 PBKDF2-SHA256 + AES-256-GCM 导出/导入密码加密备份（账号凭证、下载设置、收藏、历史、语言），文件选择器保存/读取；`AppLog` 收集运行期日志并在设置页「备份与日志」中展开、导出文本与清空。
- **Pad 适配**：宽度 ≥600vp 时主框架切换为左侧竖向导航栏；解析、网盘、下载、账号管理、设置页均切换双栏布局（设置页左分类右内容、账号管理左账号右登录），已在 MatePad Pro 13 模拟器验证。
- **下载引擎已内嵌**：TurboDL commit `e3cbd95` 精简引擎（源码副本见 [../third_party/README.md](../third_party/README.md)）编译为 `libturbodl_engine.so`（LibreSSL 4.4.1 + curl 8.23.0 + SQLite + pugixml，关闭 MEDIA/BITTORRENT/JNI/CLI），NAPI 包装 `libshiyun_download.so`（`shiyun_download` 模块）已接入 `entry/libs/arm64-v8a/`；ArkTS `DownloadService` 已切换到该引擎。详见 [../spike/engine/README.md](../spike/engine/README.md)。
- **HAP 已构建并签名**：1.4.46 下载详情新增最近 30 秒实时速度曲线（`DownloadTask.speedHistory` + `DownloadTaskDetail.speedChart()` 柱状条，暂停/完成清空隐藏）；1.4.45 下载速度改为约 1 秒窗口均速+平滑（减少 250ms 瞬时抖动）并每 2 秒写入运行日志 `speed … active=… bytes=…`；1.4.44 修复下载页任务卡每 250ms 重建导致图标/进度条跳动（`@Observed` + `@ObjectLink` + 稳定 ForEach key、去掉卡片级入场动画），网页登录页忽略 `ERR_ABORTED`、瞬时网络错误自动重试 2 次并中文化错误提示；**严禁调用 `WebviewController.setHttpDns`**（ArkWeb 会 "Mojo has not been initialized" SIGTRAP 闪退）；`harmony/dist/Shiyun-1.4.46-OpenHarmony-arm64-x86_64-unsigned.hap` / `-signed.hap`（同时含 arm64-v8a 与 x86_64 原生库，x86_64 供本地模拟器；1.4.43 把 TurboDL 源码复刻进 `harmony/third_party/TurboDL/`（MIT，上游 e3cbd95 + OHOS 补丁），引擎参数对齐安卓原生引擎预览：`max_total_connections` 32→512（选 512 线程不再被全局上限截到 32）、缓冲 16→64 MiB、窗口 4→16 MiB、`autoConcurrency`/`skipFinalHash`/`httpVersion`/`cooldownGroup` 对齐、无 UA 时补桌面 Chrome 125 UA；1.4.42 窄屏底部栏改为 Navigation 外置的悬浮 Dock 胶囊（Tabs 隐藏内置底栏 `.barHeight(0)`，Navigation `layoutWeight(1)` 占 Dock 上方，网盘浏览/账号管理/网页登录等压栈子页底栏常驻可见；点 Dock 项先 `rootStack.clear()` 回主标签再切 Tab），宽屏仍用左侧竖向导航；1.4.41 网盘页窄屏改为始终展示网盘列表（总览/管理账号/隐藏未登录开关/已登录与待登录分组，点账号进全页浏览），新增 `DriveBrowserPage` + `DriveAccountStrip` 同平台多账号切换条（添加账号/管理），对齐安卓 `DriveScreen` 与 `CloudAccountSwitcherStrip`；下载设置线程选项扩到 `[1,2,4,8,16,32,64,128,192,256,512]`（默认 32，NAPI 原样传递 512），并发 `[1,2,3,5,8]`、重试 `[0,1,2,3,5,8,10]` 对齐安卓并加 `ThreadCountAdvice` 分级提示；1.4.40 修复设置页切换语言后界面文案不即时刷新（`Index` 用 `ForEach([this.lang])` 包裹 `Navigation` 按语言重建主界面，Tab 标题/分类胶囊/卡片同步更新），并完成引导页全部按钮与 1–6 页巡检；1.4.39 修复引导页「上一步」被上层全宽 Row 拦截点击的问题（按钮合并到同一 Row 并扩大热区）；1.4.38 修复登录非夸克/百度/115 网盘后闪退：`Resolver.FetchQuota` 对不支持平台由返回 `(nil,nil)` 改为返回错误，`mobilebridge.FetchQuota` 增加 nil 保护并补回归测试，重编双 ABI `libshiyun_core.so`；1.4.37 新增开屏动画（`view/SplashOverlay.ets`，2×2 品牌图标分块旋转缩放滑入拼合后淡出，对应 Android `ShiyunSplash` / iOS `SplashView`，更新检查在开屏结束后触发）并新增 `view/OnboardingView.ets` 6 页首次引导（欢迎/网盘/TurboDL/安全生态/协议/权限准备，权限页可请求相机与通知并实时刷新授权徽标）、`view/UpdateDialog.ets` 结构化更新说明与更新弹窗（下载更新/打开发布页/稍后/忽略本次，忽略版本写入偏好）、`Index` 串联开屏→引导→自动更新检查）并重构网盘登录后浏览页 `DriveBrowserView`（对齐 Android `CloudDriveScreen`：目录名+计数页头、刷新/搜索切换/排序菜单/`+` 菜单、可点击面包屑胶囊、居中加载/失败/空目录状态页、当前目录本地过滤、长按多选与底部紧凑操作栏），已在模拟器连拍验证开屏并由测试备份注入账号验证浏览页框架、菜单、选择态与错误态；1.4.35 修复网页登录加载到移动端推广页的问题：各平台对齐桌面 UA 与注入脚本、开启缩放/桌面视口/多窗口支持、新增加载与失败重试覆盖层和弹窗 Web 承载，主 Web 改为直接 `src` 登录页地址避免初始 `about:blank` 中止导航；实测夸克 PC 扫码/手机号登录页与百度桌面登录框正常；1.4.34 优化设置页窄屏分类切换（横向分类胶囊复用 `section`/`selectedSection()`）与网盘登录/浏览直达（空账号点平台直开网页登录、登录或取消后自动返回，有账号直接显示默认账号 `DriveBrowserView` + 顶部账号切换胶囊 + 管理入口）；1.4.33 新增解析页多链接候选切换（`LinkDetector.extractMultiLineLinkCandidates` + 候选胶囊）与结果多选批量下载（`service/BatchDownloader.ets`，支持长按/多选、全选、下载所选、文件夹递归保持相对目录、进度浮层中断、汇总 toast、完成后切下载页、Back 退出多选），同步 `APP_VERSION` / `CURRENT_VERSION` 为 1.4.33；1.4.32 新增解析页下载直链弹窗 `view/DownloadLinkView.ets` + `common/DirectLinkExport.ets`：编辑文件名、复制直链 / curl / aria2 命令、按自定义文件名开始下载；1.4.31 新增预览页系统返回键拦截 `common/BackDispatcher.ets`）；SDK 为 OpenHarmony 7.0-Release 内的 26.0.0.38-Beta（API 26），hvigor 6.26.2；签名用 OpenHarmony 公共调试材料，零售 HarmonyOS NEXT 仍建议用华为证书在 DevEco 重新签名。
- **HLS 与直播（1.4.30）**：预览播放器直接使用系统 AVPlayer 播放 m3u8（无需 FFmpeg）。直播流（无 `ENDLIST`）隐藏总时长并禁用进度条、显示「直播」标签；针对模拟器上直播流只发 `BUFFERING_START` 不发 `END`、`pause()/play()` Promise 延迟或不回调的现象，直播态忽略缓冲事件并对暂停/恢复做乐观 UI 更新。已用本机 `python -m http.server` + `hdc rport` 的 VOD/直播测试流在手机模拟器验证，真机待回归。
- **工程配置调整**：`build-profile.json5` 改为 `compileSdkVersion/compatibleSdkVersion/targetSdkVersion: "26.0.0"`、`runtimeOS: "OpenHarmony"`；`modelVersion` 升到 `6.0.0`；`deviceTypes` 使用 OpenHarmony 的 `default/tablet/2in1`。如需在 DevEco + 华为 HarmonyOS SDK 下构建，请按 README 调整回华为 SDK 对应配置（`phone` + `runtimeOS: "HarmonyOS"`）。
- **仍待完成**：真机安装/运行/下载/登录验证；FFmpeg（HLS/DASH 下载）与 libtorrent（BT/磁力）接入；后台保活与通知；正式华为签名与 GitHub Actions。说明：TurboDL 引擎内置 SSRF 网络策略，拒绝回环/私网/链路本地/CGNAT 目标（`Destination rejected by network policy`），属预期行为；公网直链下载已在 1.4.31 手机模拟器端到端验证通过。

## 2. 目标架构

```mermaid
flowchart LR
  UI["ArkUI 页面层<br/>Resolve / Downloads / Settings"] --> Bridge["CoreBridge (CoreApi)"]
  Bridge --> Local["LocalCore<br/>LinkDetector + 直链"]
  Bridge -. M1 切换 .-> Native["NativeCore<br/>NAPI 桥接"]
  Native --> GoCore["Go 解析核<br/>shiyun-mygo/internal/parser"]
  UI --> DL["DownloadService"]
  DL --> SysDL["@ohos.request.downloadFile<br/>（M0）"]
  DL -. M3 .-> Engine["分片下载器 / TurboDL OHOS"]
```

- **UI 与解析核心解耦**：页面只依赖 `CoreApi`（`resolve` / `listShareDir` / `resolveDownloadLink` / `supportedProviders`）。M1 接入原生库后，通过 `setCoreApi(new NativeCore(...))` 切换，页面不用改。
- **协议一致**：`model/Models.ets` 的字段名与 Go `parser.ResolvedItem`、iOS `Models.swift` 完全一致（`id / name / size / isDir / url / platform / headers / ...`），桥接层继续使用 JSON 字符串交换数据，最大限度复用 `mobilebridge` 的契约与测试。
- **去云取化**：不实现/不请求上游统计、社区、版本策略、默认插件源与官网下载 CDN；更新只面向本仓库 `KissMeml/Shiyun`。

## 3. 关键技术决策

### 3.1 解析核心：Go → OHOS NAPI（首选）

M1 首选把 `shiyun-mygo` 的 Go 解析核编译为 HarmonyOS 可加载的原生库，通过 Node-API（NAPI）暴露给 ArkTS：

- 用 OHOS NDK（`aarch64-unknown-linux-ohos` clang / musl）以 `c-shared` 方式构建，产出 `libshiyun_core.so`，放进 `entry/libs/arm64-v8a/`。
- 在 `entry/src/main/cpp/` 写薄 NAPI 包装（或者用现有 gomobile 导出思路），入参出参与 iOS `mobilebridge` 相同，均为 JSON 字符串。
- 需要先做 **spike 验证**（M1 第一件事）：
  1. Go 运行时在 HarmonyOS NEXT 上的兼容性（Linux 内核系统调用、musl、线程/网络栈、DNS、TLS）。
  2. 目标设备是否允许应用 `.so` 使用 Go 的对齐/链接方式（`c-shared` + NAPI 注册）。
  3. 包体大小（Go 运行时 + 解析器约数 MB～十几 MB）与启动耗时。

  **2026-12-25 编译验证结果**：使用补丁版 Go 1.27.3（[go-patch](https://github.com/openharmony-command-package/go-patch) `v1.27.3`）与 OpenHarmony 7.0 native SDK（26.0.0.38-Beta，API 26）在 Windows 上跑通：
  - 纯 Go `ohos-probe` → ELF64 AArch64 EXEC（6.3 MB）
  - `libshiyun_core.so`（c-shared，链接 `mobilebridge` + 完整解析核）→ ELF64 AArch64 DYN（15 MB），仅依赖 `libc.so`，导出 `ShiyunProviders` / `ShiyunResolve` / `ShiyunFree`
  - `libshiyun_napi.so`（NAPI 包装，`-static-libstdc++`）→ 仅依赖 `libshiyun_core.so` / `libace_napi.z.so` / `libc.so`
  - 复跑脚本与记录：[../spike/README.md](../spike/README.md)、[../spike/build-ohos-core.sh](../spike/build-ohos-core.sh)
  - **尚未做真机运行验证**（加载、网络/DNS/TLS、HAP 打包签名、后台保活）；这是 M1 下一步。
- 如果 spike 不通过，再评估备选：
  - **B（兜底）**：用 ArkTS + NetworkKit 重写解析器。成本高且会形成第三套实现，必须配套契约测试，避免与 Go/Kotlin 漂移。
  - **C（不推荐）**：把 Go 做成独立进程/本地服务。HarmonyOS NEXT 应用沙盒限制较多，保活与分发都麻烦。

### 3.2 下载引擎

- **M0**：系统 `request.downloadFile`，后台任务 + 进度事件 + `suspend/restore/delete`。优点是零原生依赖、系统负责后台调度；缺点是不支持分片并发、HLS/DASH、BT/磁力。
- **M3 起步**：优先做一个 ArkTS/原生 HTTP 分片下载器（Range 并发、断点续传、SHA-256、直链过期重解析），对齐现有端的「按网盘安全并发上限」策略（`ProviderDownloadPolicy` / `ProviderConcurrency`）。
- **TurboDL**：现有 Android 预编译 `.so` 是 Bionic ABI，不能直接用于鸿蒙；若要用需用 OHOS NDK 交叉编译 LibreSSL/curl/FFmpeg/libtorrent 等依赖，评估成本后再决定是否投入。BT/磁力可后置。
  - **2026-12-25 curl 编译验证**：curl 8.23.0 用 OHOS NDK 官方 CMake 工具链、不改源码即可编译出 AArch64 `libcurl.so` + CLI（NEEDED 仅 `libz.so`/`libc.so`）；无 TLS 与 mbedTLS 3.6.8 HTTPS 两种配置均通过，见 [../spike/curl/README.md](../spike/curl/README.md)。TurboDL 锁定的 LibreSSL 及 FFmpeg/libtorrent 等其余依赖仍待在 Linux 环境逐个验证。

### 3.3 凭证与存储

- 偏好设置：`@kit.ArkData` 的 `preferences`（用于语言设置与账号元数据，键名 `shiyun_prefs`）。
- 账号 Cookie/Token：已使用 HarmonyOS Asset Store Kit（`@kit.AssetStoreKit`）以 `SECRET` 形式加密保存（`Accessibility.DEVICE_FIRST_UNLOCKED`），别名 `shiyun_cookie_<platform>`；preferences 中仅保存平台/昵称/更新时间，旧明文在首次加载时自动迁移并清除。
- 下载文件：M0 保存在 `context.filesDir/downloads`，通过系统文件选择器导出；后续评估 `ohos.file.environment` 或 Download 目录权限，避免申请过宽的存储权限。
- 备份/迁移：后续按需实现导出/导入（与现有端备份格式评估兼容后再做）。

### 3.4 权限

M0 仅声明：

- `ohos.permission.INTERNET`
- `ohos.permission.GET_NETWORK_INFO`
- `ohos.permission.KEEP_BACKGROUND_RUNNING`（配合 Ability `backgroundModes: ["dataTransfer"]` 的后台下载）

后续新增权限必须同时更新隐私说明：

- 扫码：已声明 `ohos.permission.CAMERA`（user_grant，运行时弹窗，设置页/扫码时说明用途）。
- 剪贴板：`ohos.permission.READ_PASTEBOARD` 为 `system_basic` 权限，普通应用不申请；改用系统安全控件 `PasteButton` 获取临时授权后读取剪贴板，读取失败时降级为长按输入框手动粘贴。
- 安装更新 / 深链：按 HarmonyOS 的应用内更新与 Want 机制评估，不使用未知来源安装权限。

### 3.5 界面与交互

- 使用 ArkUI 声明式语法与系统组件（`Tabs`、`Scroll`、`Progress`、`Button` 等），默认浅色/深色跟随系统资源限定词。
- 信息架构先对齐现有端核心流程：解析（粘贴/提取码/识别结果/条目/下载）→ 下载（进度/暂停/继续/导出）→ 设置（语言/解析能力/关于）。后续补「网盘」Tab 与平板/2in1 自适应布局。
- 文案约定：默认中文、可切英文；统一 `L10n.t("中文", "English")`，与 iOS 端规则一致。

## 4. 里程碑

| 里程碑 | 内容 | 验收标准 |
|---|---|---|
| **M0（本次）** | 工程骨架、链接识别、直链解析、系统后台下载、导出、双语、深浅色 | DevEco 可打开并运行；粘贴直链可下载并导出；分享链接能正确识别平台并给出清晰提示 |
| **M1** | Go 解析核 OHOS NAPI 桥接 | spike 通过；`NativeCore` 接入后夸克/UC/迅雷/百度/123/115/蓝奏/城通等分享可解析并列出目录；模型字段与 Go 契约一致 |
| **M2** | 账号与登录 | ✅ Cookie/Token 加密保存、网盘 Tab、网页登录、同平台多账号与默认账号切换已完成；剩余真实账号登录回归 |
| **M3** | 下载增强 | 并发分片、断点续传、进度/速度、直链过期自动换链、按网盘并发限制；评估 HLS/DASH 与 BT/磁力 |
| **M4** | 体验与发布 | 扫码、深链（Want）、服务卡片/桌面卡片、平板与 2in1 布局、应用内更新检查、签名包与发布流程、CI 出包 |

## 5. 与现有端的对齐清单

- **模型字段**：`harmony/entry/src/main/ets/model/Models.ets` 与 `ios/Shiyun/Models.swift`、`shiyun-mygo/internal/parser/parser.go` 保持一致。
- **平台 id**：`quark / uc / xunlei / baidu / c139 / pan123 / pan115 / guangya / feijipan / ctfile / ilanzou / lanzou / github / direct / magnet / douyin / bilibili / xhs / kuaishou / weibo / acfun / pixiv`。
- **链接识别规则**：修改 `LinkDetector.ets` 时同步检查 `shiyun-mygo/internal/parser/parser.go` 与相关测试（`parser_test.go`、`parser_detect_all_test.go`、`wave3b_parity_test.go`）。
- **发版版本号**：除现有三端外，新增同步 `harmony/AppScope/app.json5` 的 `versionName` / `versionCode`；更新 `docs/ARCHITECTURE.md` 与 `docs/BUILD.md` 时再补鸿蒙条目（在此之前不改主文档，保持隔离）。
- **应用包名**：`com.kissmeml.shiyun`，与 Android 正式包一致，便于用户识别。

## 6. 风险与待验证项

1. **Go 运行时 on OHOS**：尚无官方 `GOOS=ohos`；补丁版 Go 1.27.3 + OHOS NDK 的交叉编译与 NAPI 链接已验证通过（见 spike），剩余风险在真机运行时（网络/TLS/文件/线程）与设备加载行为。
2. **后台下载限制**：HarmonyOS NEXT 后台任务有配额与场景限制，长时间下载需真机验证保活表现；必要时接入系统长时任务或用户可见的通知。
3. **导出体验**：M0 通过文件选择器导出，多文件批量导出与默认目录体验待优化。
4. **签名与分发**：无华为开发者证书时只能本地调试/侧载；仓库不保存任何华为签名材料，CI 签名需要自备 secrets 与专用 runner。
5. **API 版本**：当前按 API 12（HarmonyOS 5.0）作为最低兼容版本；若后续使用 API 13+ 能力（如更完整的后台/文件 API），需评估最低版本策略。
6. **依赖与包体**：若接入原生解析库，关注 `arm64-v8a` 包体与启动耗时，必要时按需拆包。

## 7. CI 与构建说明

- 仓库现有的 GitHub Actions 三端 job 不包含 HarmonyOS，因为 GitHub 托管 runner 没有 HarmonyOS SDK / DevEco Studio。
- 当前鸿蒙构建在 **DevEco Studio 本地完成**；如需自动出包，建议：
  - 使用安装了 DevEco Studio Command Line Tools 的自托管 runner；或
  - 在受支持的 CI 环境提供 HarmonyOS SDK 后，新增独立的鸿蒙工作流。
- 新增工作流时只新增 `.github/workflows/harmony.yml` 一类独立文件，不修改现有三端工作流；在 M1 之后根据实际签名与 SDK 方案再落地。

## 8. 本次 M0 改动范围

仅新增 `harmony/` 目录：

- 鸿蒙工程配置与资源（`AppScope`、`entry`、`hvigor`、`build-profile.json5` 等）
- ArkTS 起步代码（模型、链接识别、核心桥接、下载服务、偏好存储、三个页面）
- 本文档与 `harmony/README.md`

未修改仓库根目录、Android、iOS、Windows、Go 解析核与现有工作流的任何文件。
