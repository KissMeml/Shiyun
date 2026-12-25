# 拾云 Android 平板 / 大屏适配方案

> 状态：Phase 0–3 与补充细节已并入 1.5.0 正式版并随 1.5.1 修复版继续交付；1.5.1（2026-12-25）已修复 Phase 4 验收发现的跨 600dp 断点状态丢失并在 realme GT Neo5 真机回归通过。Phase 4 折叠铰链/真正外接键盘/分屏等真机项仍待设备。
> 目标版本：1.5.0（Phase 0–3）；1.5.1（Phase 4 状态保持修复）。
> 适用范围：Android 手机以外的所有大屏 Android 设备（小米 Pad、华为 MatePad HarmonyOS 4、荣耀 Pad、OPPO/vivo Pad、三星 Tab、折叠屏展开态、Chromebook / 自由窗口）。
> 不按厂商写分支：各厂商都遵循 Android 窗口尺寸与配置变化标准，统一按窗口宽高与折叠状态自适应。

## 0. 实施状态（2026-12-25）

| 阶段 | 状态 | 已落地内容 |
| --- | --- | --- |
| Phase 0：窗口基座 | 已实现，待编译/真机验证 | `WindowLayout.kt` 新增 `AppWindowLayout` / `WindowWidthClass` / `LocalWindowLayout` / `LocalBottomBarClearance`（`useRail` 由宽度 >=600dp 决定；高度 <360dp 通过 `isShortHeight` 暴露，不再强制底栏）；`MainActivity` 用 `calculateWindowSizeClass` 驱动；`MainScreen` 收敛为 `MainAppShell` 单壳并下发断点；`MainActivity` 声明 `resizeableActivity=true`；补充断点单测。 |
| Phase 1：下载页双栏 | 已实现，待编译/真机验证 | `DownloadScreen` Expanded 左 340dp 任务列表 + 右详情栏；选中任务 ID 保存/恢复与失效自动回退；Compact/Medium 保留原单列与详情弹窗；所有页面 `112dp` 底部留白改为 `LocalBottomBarClearance`（Compact 112dp / Rail 24dp）。 |
| Phase 2：解析 + 网盘双栏 | 已实现，待编译/真机验证 | Resolve 拆为 `ResolveTwoPaneContent`（左 360dp 输入常驻 + 右结果/ShareDetail/视频 pane）；ShareDetail 支持嵌入模式并隐藏右栏顶栏返回；Drive 左 280dp 网盘账号列 + 右嵌入 CloudScreen；10 个云盘页新增 `embeddedInPane`（隐藏返回、保留面包屑/搜索/多选/操作、切换网盘不重置目录）；Feijipan/NativeExternalDrive 保持全屏覆盖但自带顶栏/返回并接入自适应底部留白。 |
| Phase 3：设置与细节 | 已实现，待编译/真机验证 | 现代 SettingsScreen 在 Expanded 使用左 220dp 分类栏（5 个分类）+ 右侧选中分组，内容最大宽度 860dp；经典设置、Modern Medium 保持居中限宽；关于/主题/FAQ/账号管理/日志/公告/收藏/引擎高级参数/支持/引导/迁移向导内容限宽。`LocalDialogMaxWidth` 将 AlertDialog 与 ModalBottomSheet 在平板上限宽 600dp 并居中；Compact 不变。硬件键盘 Ctrl+1..4 切主 Tab，Esc 关闭可安全关闭的登录/关于/FAQ/支持/主题/日志/公告/收藏/账号管理/外置网盘覆盖层与解析详情（文本编辑中不拦截）。 |
| Phase 3 补充（1.4.27 后） | 已实现，待 CI/真机验证 | 显式依赖 `androidx.window:window:1.5.0`（与已解析运行时版本一致）；`MainActivity` 在 `STARTED` 期间用 `WindowInfoTracker` 收集 `FoldingFeature`，`WindowLayout` 新增 `WindowHinge` / `twoPaneHingeSpec`：垂直分离铰链把 Expanded 双栏左栏收到铰链左缘、右栏从铰链右缘开始，水平铰链只上报不强行上下拆分；无折叠特性时保持 `WindowHinge.None`。剩余全屏页限宽：`ExternalDriveLoginScreen` 主内容 860dp、原生 WebView 登录弹窗 600dp；`QrScannerActivity` 预览/取景框与权限页 860dp；`DownloadEngineScreen` / `PluginsScreen` / `PluginEditorScreen` 内容 860dp。硬件 Esc 扩展到下载页详情/多选/弹窗、网盘云盘页多选与子目录返回（含经典网盘页）、设置全屏子页（插件页逐层收编辑器/详情）；Rail 模式 Snackbar 避开 Rail 并加系统导航栏留白。经典设置保持 860dp 居中（不强行复用现代分类，见 §4.5）。 |
| Phase 4：多设备 QA | 进行中（手机合成 + 旋转已验证；1.5.1 真机回归通过，平板真机缺设备） | 2026-12-25 在 realme GT Neo5（Android 16）上对 1.5.0 做验收：`wm size/density` 合成 Compact/Medium/Expanded，验证 599/600dp、839/840dp 断点、解析/网盘/下载/设置双栏与单列、弹窗 600dp、关于页 860dp 居中、Ctrl+1..4 与 Esc 关闭弹窗/子页；真机旋转复现 1.5.0 跨 600dp 丢失解析输入与页面状态。1.5.1 将 Rail/底栏两套分支合并为同一 `Scaffold + Row` 结构（内容组合位置稳定）；覆盖安装 1.5.1 后真机复测：竖屏输入链接→横屏（931dp Expanded/Rail）→竖屏（416dp Compact/底栏），输入文本全程保留；`wm density` 620dp↔416dp 切换同样保留；横屏解析双栏、Expanded 设置分类双栏与 Ctrl+1/4 正常。折叠铰链/悬停、真正外接键盘、分屏/自由窗口与需登录网盘目录仍未覆盖。 |

> 折叠屏说明：窗口断点随 `LocalConfiguration` / `calculateWindowSizeClass` 在旋转、分屏、自由窗口拖动时更新。`androidx.window:window` 1.5.0 已显式加入编译依赖（此前仅作为 `material3-window-size-class` 的运行时传递依赖）；`MainActivity` 在 `lifecycleScope` + `repeatOnLifecycle(STARTED)` 内收集 `WindowInfoTracker.windowLayoutInfo`，停止时自动取消，不持有 Activity 泄漏。只有 `isSeparating` 的 `FoldingFeature` 才视为需要避让的铰链；垂直铰链进入 Rail 右侧内容坐标后调整双栏左栏宽度与分隔线前间距，水平铰链只作为状态暴露（不把单列/列表强行上下拆分），普通平板/无折叠特性设备保持原布局。铰链行为仍需折叠屏真机验证。


## 1. 背景与现状

当前 Android 端已经具备基础横屏能力，但还不是完整平板体验：

| 项目 | 现状 | 问题 |
| --- | --- | --- |
| 导航 | `shared-ui/.../WindowLayout.kt` 的 `usesNavigationRail(widthDp, heightDp)`：`widthDp >= 600 && heightDp >= 360` 时用 `MainNavigationRail`，否则用悬浮底栏 | 只看 `screenWidthDp/screenHeightDp`，未使用 `WindowSizeClass`，未处理折叠铰链、自由窗口、分屏；`MainScreen.kt` 里有两套重复的外壳分支（rail / bottom bar） |
| 解析页 | `ResolveScreen` 单列：输入卡片、解析结果、分享目录详情上下排列 | 大屏横向空间浪费；进入分享目录后整页替换，输入区消失 |
| 我的网盘 | `DriveScreen` 列出网盘卡片；点进后 `CloudDriveScreen` 等 11 个网盘/浏览器详情页全屏覆盖 | 大屏只能“列表 → 全屏详情”，不能左侧选网盘/账号、右侧持续浏览；底部留白需单独处理（1.4.27 已把手机端详情列表底部留白修到 112dp） |
| 下载管理 | `DownloadScreen` 单列任务列表 + 弹窗详情 | 大屏不能左列表右详情，任务详情/连接数/速度曲线查看不方便 |
| 设置 | `SettingsScreen` 单列分组列表 | 大屏行宽拉满、可读性差；分类与内容无法分栏 |
| 对话框 / 弹窗 | 大量 `Dialog` / `ModalBottomSheet` 全宽或接近全宽 | 平板上过宽、弹窗和列表底部留白不统一 |
| Manifest / 窗口 | `MainActivity` 未显式配置 `resizeableActivity`、`configChanges`；`targetSdk = 34` | 旋转/分屏/自由窗口/折叠时状态保存和重建行为未系统验证；Android 16+ 大屏会忽略方向锁定 |
| 依赖 | 目前没有 `material3-window-size-class` / `androidx.window` 依赖 | 断点靠 `Configuration.screenWidthDp` 手写，扩展性差 |

已有可复用资产：

- `SharedNavigationRail` / `SharedBottomBar`（`shared-ui/.../PrimaryNavigation.kt`），同时服务现代 UI 与经典 UI。
- `MainScreen.kt` 已有 `useNavigationRail` 分支与 `saveableStateHolder.SaveableStateProvider(tab)`，Tab 切换时能保存各页状态。
- 1.4.27 已给所有 Android 网盘/分享详情列表加底部留白（手机端 112dp），平板端可在此基础上改为按导航形态取值。
- `ShiyunWhatsNewSheet`、`SettingsPreviewContent` 等已有预览/截图基础，可扩展平板预览。

## 2. 目标与非目标

### 目标

1. 手机布局完全不变，现有 600dp 以下行为不回归。
2. 平板/折叠屏/自由窗口下提供真正的分栏体验：
   - 解析：左输入 + 右结果/分享目录。
   - 网盘：左网盘/账号 + 右目录浏览与文件操作。
   - 下载：左任务列表 + 右实时详情与操作。
   - 设置：左分类 + 右设置内容（或至少限制宽度居中）。
3. 平板不再显示悬浮底栏，统一使用 NavigationRail；底部留白由导航形态决定，避免遮挡和过多空白。
4. 分屏变窄、折叠屏折叠时自动回退到上一级布局（expanded → medium → compact），不丢当前输入、选中项、滚动位置。
5. 覆盖所有 Android 厂商设备：不依赖厂商私有 API，只使用 Android 标准窗口/Compose 能力。

### 非目标（本阶段不做）

- 不做 HarmonyOS NEXT ArkTS 版本（另一条线，单独评估）。
- 不重写下载引擎 / Go 解析器；只改 UI 壳与页面布局。
- 不强制平板横屏；竖屏、横屏、分屏、自由窗口都要能用。
- 不新增桌面模式（Samsung DeX / 华为电脑模式）专属窗口边框、多窗口等系统级能力；先保证普通大屏窗口可用。

## 3. 窗口断点与布局规则

推荐引入 Android 官方 `WindowSizeClass`（`androidx.compose.material3:material3-window-size-class` 或新项目使用的 `androidx.window.core.layout.WindowSizeClass`；按现有依赖树选择，避免引入重复 artifact），并保留 `usesNavigationRail` 作为兜底。

| 窗口宽度 | 名称 | 导航形态 | 页面布局 |
| --- | --- | --- | --- |
| `< 600dp` | Compact（手机、分屏 1/3） | 悬浮液态玻璃底栏（现状） | 单列，现有手机布局 |
| `600–839dp` | Medium（小平板竖屏、折叠屏展开、分屏 1/2） | 左侧 NavigationRail | 单列，但页面内容最大宽度约 840dp 居中；解析/下载/网盘可选可展开详情 |
| `>= 840dp` | Expanded（平板横屏、平板竖屏大尺寸、自由窗口宽窗） | 左侧 NavigationRail | 双栏：左输入/列表 + 右内容/详情；设置左分类右内容 |
| 高度 `< 360dp` | 极矮窗口（横屏手机、自由窗口） | 按宽度走 rail/底栏，但隐藏/压缩顶部大标题 | 不显示可折叠大标题，内容区优先 |

补充规则：

- 断点以**窗口尺寸**为准，不是设备物理尺寸；分屏/自由窗口拖动时实时切换。
- 折叠屏展开/折叠：用窗口宽度自然切换即可；铰链/折叠线遮挡问题放 Phase 3（`WindowInfoTracker` 获取 `FoldingFeature`，把双栏分隔线/内容避让铰链）。
- 平板横竖屏均允许；不锁定 `screenOrientation`。
- 导航 Rail 宽度沿用 Miuix `NavigationRail` 现有规格（约 80dp）；在 rail 顶部可补一个品牌入口/设置，不做额外常驻卡片，避免占内容宽度。
- 平板模式下所有列表底部留白从固定 `112dp` 改为由 `LocalBottomBarClearance` / `LocalNavigationMode` 提供：
  - Compact：`112dp`（保留 1.4.27 修复）。
  - Rail（Medium/Expanded）：`24dp`（或 32dp）即可，不再为悬浮底栏预留。

## 4. 各页面详细方案

### 4.1 根壳 `MainScreen.kt`

现状：`useNavigationRail` 分支和底栏分支各写了一套 `Row/Scaffold`；`tabContent`、`topBarContent`、`policyBannerContent` 可复用。

方案：

1. 在 `shared-ui` 增加 `WindowLayout` 抽象：
   ```kotlin
   enum class WindowWidthClass { Compact, Medium, Expanded }
   data class AppWindowLayout(val widthClass: WindowWidthClass, val useRail: Boolean, val twoPane: Boolean, ...)
   ```
   通过 `CompositionLocalProvider(LocalWindowLayout provides layout)` 下发，页面读取 `LocalWindowLayout.current`，避免每页自己算尺寸。
2. `MainActivity` 使用 `calculateWindowSizeClass(this)`（或 `WindowInfoTracker` + `WindowMetrics`），在配置变化时更新。
3. `MainScreen` 收敛成单一 `AppScaffold`：
   - Compact：现状 `Scaffold + MainBottomBar`（保持不动）。
   - Medium/Expanded：`Row { MainNavigationRail; Column { topBar; banner; content } }`；去掉重复分支逻辑。
   - 顶栏：Expanded 下 `LargeTopAppBar` 展开高度可缩小；或保持现状但确保内容区宽度不被压缩。
   - Snackbar：rail 模式下底部居中，不覆盖 rail；与底部留白保持一致。
4. 各 tab 内容通过 `when` 分发，但需要让各页面知道当前是双栏还是单栏（例如传 `layout` 或通过 `LocalWindowLayout`）。

### 4.2 解析页 `ResolveScreen.kt` + `ui/resolve/ShareDetailScreen.kt`

目标：

- Expanded：左输入卡片、右解析结果（含分享目录详情）。
- Medium：左 input 可折叠/或保持单列 + 顶部入口；优先实现“单列 + rail”，不强行分栏。
- Compact：现状单列不变。

实现要点：

1. 把 `ResolveScreen` 当前 LazyColumn 里的输入区与结果区拆成两个独立 Composable：
   - `ResolveInputPane`：链接输入、提取码、解析按钮、粘贴/扫码、书签/历史入口。
   - `ResolveResultPane`：解析结果列表、`ShareDetailScreen` 子目录导航、空态/错误态。
2. Expanded：`Row { ResolveInputPane(Modifier.width(360.dp)); VerticalDivider; ResolveResultPane(Modifier.weight(1f)) }`。
   - 分享目录（`ShareDetailScreen`）留在右侧 pane 内，不再整页替换；返回上一级只影响右 pane。
   - 输入区滚动独立；结果区列表独立滚动；最底部留白按 `LocalWindowLayout` 取值。
3. Medium：保留单列，但输入卡片最大宽度 720dp 居中；进入分享目录仍整页；后续可加“输入/结果”双 pane 阈值（如 >=720dp 可选分栏）。
4. 对话框：书签/公告/二维码扫码保持弹窗；平板下限制最大宽度（见 §4.6）。

### 4.3 我的网盘 `DriveScreen.kt` + 11 个云盘详情页

现状：`DriveScreen` 展示网盘卡片；点击登录/进入后全屏显示各云盘 `CloudDriveScreen` / `UCCoudScreen` / `BaiduCloudScreen` / `C139CloudScreen` / `Pan115CloudScreen` / `Pan123CloudScreen` / `XunleiCloudScreen` / `GuangYaCloudScreen` / `ILanzouCloudScreen` / `LanzouCloudScreen` / `FeijipanBrowserScreen` / `NativeExternalDriveScreen`，返回时整页退出。

方案：

1. Expanded 双栏：
   - 左侧 280–300dp：网盘列表（已登录/待登录分组、账号状态、加载/刷新入口、网盘账号管理）。
   - 右侧：当前选中网盘的目录浏览（复用对应 CloudScreen 的 `Loaded` 列表内容，嵌入到右 pane）。
   - 点击左侧网盘只切换右 pane，不退出到根列表；进入子文件夹仍在该 pane 内通过 `pathNames`/ViewModel 栈完成。
2. 需要给各 CloudScreen 增加“嵌入模式”参数（例如 `embeddedInPane: Boolean`）：
   - 隐藏原有的全屏返回/退出头部（左栏已经提供网盘切换）；
   - 顶部保留当前路径/面包屑、搜索、刷新、多选操作；
   - 列表 `contentPadding` 的 bottom 由 `BottomBarClearance` 提供（rail 24dp / compact 112dp）；
   - 多选底部操作栏平板下改为右侧 pane 底部悬浮或底部条，避免与 rail 冲突；
   - 各网盘 ViewModel 仍独立保存，切换网盘不丢目录与滚动位置。
3. 文件名/操作按钮行在宽 pane 下可使用更宽松布局（例如 2 列 Grid 作为 Phase 2 可选；优先保证列表可用）。
4. Medium：保留单列，从网盘卡片进入全屏详情；进入详情后仍显示 rail（现状 `useNavigationRail` 已能显示 rail，但详情页是覆盖内容层的，需要确认不会把 rail 盖住）。
5. 账号登录/账号管理弹窗继续用现有 Sheet/Dialog；平板上限制宽度。
6. 对 `FeijipanBrowserScreen` 等“独立 Activity/全屏覆盖”的页面统一检查是否也在 `MainScreen` 的 rail/内容区内，若不是，需改为内嵌到 Drive 右 pane 或保持全屏但补 rail/返回一致性。

### 4.4 下载管理 `DownloadScreen.kt`

目标：

- Expanded：左任务列表（约 340dp）+ 右实时详情/操作面板。
- Medium/Compact：单列列表不变；点击任务详情打开对话框/详情页，宽度自适应。

实现要点：

1. 把当前列表与任务详情拆成 `DownloadTaskListPane` 和 `DownloadTaskDetailPane`：
   - 左栏：筛选 Tab（进行中/已完成/失败）、搜索、任务卡片（精简为标题/进度/速度/状态/一键暂停）。
   - 右栏：选中任务的完整详情（进度、速度、ETA、连接数配置/活动/峰值、引擎任务 ID、来源、错误、保存路径）+ 操作按钮（暂停/继续/重试/删除/打开文件/分享/复制链接）。
2. 选中态保存：`rememberSaveable` 保存 `selectedTaskId`；任务被删除/完成后自动选下一个有效任务；横竖屏/分屏切换保持选中。
3. 多选模式：平板下批量操作栏固定在底部或右侧详情栏下方；不遮挡列表最后一项（使用自适应底部留白）。
4. Compact 下保留现有卡片操作按钮布局（不破坏 1.4.20/1.4.26 已有交互）。
5. 详情内的连接数/速度曲线使用现有实时统计状态；注意避免每帧重组整个右栏（沿用已有 LiveStats 节流）。

### 4.5 设置页 `SettingsScreen.kt` + `ui/classic/SettingsScreen.kt`

目标：

- Expanded：左侧分类（下载与引擎 / 解析与网络 / 外观与通知 / 备份迁移 / 关于与支持 / 诊断与日志等），右侧对应分组内容；或至少内容限制在 860dp 居中。
- Medium/Compact：单列列表不变。

实现要点：

1. 把设置分组抽成可过滤的 `SettingsSection` 列表；Expanded 时左栏用 `SharedNavigationRail` 的二级分类或普通 `NavigationRail`/`LazyColumn` 分类项，右栏按分类渲染对应 `SettingsGroup`。
2. 现有 `SettingsScreen` 有现代/经典两套实现（`ui/screens/SettingsScreen.kt` 与 `ui/classic/SettingsScreen.kt`），优先保证现代 UI 分栏，经典 UI 至少限制宽度居中并使用 rail；如时间紧可两套都只做居中最大宽。
   - 本轮结论：经典设置保留 860dp 居中 + 现有 Rail，不做左分类/右内容双栏。经典页是历史单体列表，分类标题与控件散落在多段 `item {}` 中，复用现代 `SettingsCategory` 需要重排整页并可能改变老用户滚动位置/弹窗顺序；在无法本地编译验证的前提下风险高于收益，故明确留作后续单独重构。
3. 设置内二级页面（`EngineAdvancedScreen`、`ProviderConcurrencyView`、`AccountManagerScreen`、`AboutScreen`、`LogViewerScreen` 等）在 rail/Expanded 下内容最大宽度 860dp 居中，不拉伸整屏输入框。
4. 设置内的 `Switch`/`Stepper`/`TextInput` 保留现有 Miuix 组件；平板下加大左右 padding 或双列排布可选。

### 4.6 弹窗、底部弹窗、其他页面

- `Dialog` / `AlertDialog` / 自定义弹窗：Expanded 下最大宽度 560–640dp；底部弹窗（`ModalBottomSheet`）在平板下改为居中对话框或限制宽度 `widthIn(max = 560.dp)`，避免横跨整屏。
- `ShiyunWhatsNewSheet`、`AnnouncementScreen`、`BookmarkScreen`、`AccountEditor/AccountSheet`、`ProviderConcurrencyDialog`、`EngineAdvancedScreen`、`OnboardingScreen`：内容最大宽度 720–860dp 居中；设置/关于等长表单保持可滚动。
- 扫码页 `QrScannerActivity` 平板下相机预览居中、最大宽度限制。
- 日志页 `LogViewerScreen`：使用 `weight` 自适应，不固定宽度。
- Snackbar/Toast：rail 模式下底部居中，不压在 rail 上；Compact 仍避开底栏。
- 本轮补充：`ExternalDriveLoginScreen` 主内容 860dp 居中、原生 WebView 登录弹窗平板限宽 600dp（Compact 仍全宽）；`QrScannerActivity` 预览/取景框与权限页限宽 860dp（独立 Activity 用 `rememberAppWindowLayoutFromConfiguration` 提供 `LocalWindowLayout`）；`DownloadEngineScreen`、`PluginsScreen`、`PluginEditorScreen` 内容 860dp 居中；Rail 模式 Snackbar 加 `padding(start = railWidth)` + `navigationBarsPadding()` + 底部 16dp。

### 4.7 状态、旋转、分屏、折叠

1. `MainActivity` 在 `AndroidManifest.xml` 显式声明：
   - `android:resizeableActivity="true"`；
   - 评估 `configChanges`：若声明 `orientation|screenSize|smallestScreenSize|screenLayout|keyboardHidden`，需要确保 Compose 内部读取 `Configuration` 能更新（`LocalConfiguration` 会随 `onConfigurationChanged` 更新）；若交给 Activity 重建，确认 ViewModel / `rememberSaveable` 保存输入、搜索词、滚动位置、选中网盘/任务/目录。建议优先不拦截配置变化，走系统重建 + 状态保存，减少自行处理难度；再用真机/模拟器验证旋转时下载任务/解析状态不丢。
2. `WindowSizeClass` 在配置变化或窗口 size 变化时更新，页面断点实时切换。
3. 分屏 1/3 / 自由窗口窄：自动回退 Compact，底部栏恢复、双栏收起；拉宽后恢复 rail/双栏。输入内容、选中项、滚动位置保持。
4. 折叠屏：已接入 `WindowInfoTracker` + `FoldingFeature`（见 §0 折叠屏说明）。垂直分离铰链经 `twoPaneHingeSpec` 调整左栏与间距，水平铰链只暴露状态；悬停模式（HALF_OPENED 上下分屏）不强制支持，待真机确认。
5. 硬件键盘：Ctrl+1..4 切 Tab；Esc 关闭主覆盖层/登录页/解析详情后，按当前 Tab 转发请求号到页面：下载页关闭弹窗/多选/单列详情，网盘页退多选或子目录（嵌入模式不退出页面），设置全屏子页逐层收插件编辑器/详情/子页。文本编辑态（IME 接受文本或软键盘可见）不拦截；独立 Compose Dialog/底部弹窗窗口可能收不到 Activity 的 Esc，仍依赖系统返回键，待真机确认。

## 5. 分阶段实施计划

| 阶段 | 内容 | 预估 | 验证 |
| --- | --- | --- | --- |
| Phase 0：窗口基座 | 增加 `WindowSizeClass`/`WindowInfoTracker` 依赖与 `shared-ui/WindowLayout` 抽象（`AppWindowLayout` + `LocalWindowLayout` + `LocalBottomBarClearance`）；重构 `MainScreen` 为单一 rail/底栏壳；`MainActivity` 配置检查；加调试用当前断点信息 | 0.5–1 天 | AVD 平板/手机编译安装，手机行为无回归；旋转/分屏不崩 |
| Phase 1：下载页双栏 | 下载列表/详情拆分；Expanded 双栏、自动选中与状态保存；统一底部留白 helper（替换 1.4.27 的固定 112dp） | 1–2 天 | 任务运行/暂停/完成/删除；旋转/分屏选中保持 |
| Phase 2：解析 + 网盘双栏 | 解析输入/结果拆分与 `ShareDetailScreen` 右侧嵌入；网盘左列表右目录，CloudScreen 嵌入模式（11 个页面）；Cloud 列表底部留白与多选栏适配 | 2–3 天 | 解析→目录→下载；网盘切换/子目录/多选下载/账号管理 |
| Phase 3：设置与细节 | 设置分类双栏或居中限制；弹窗/底部弹窗宽度；关于/公告/日志/引导居中；键盘快捷键；折叠铰链避让（可选） | 1–2 天 | 设置各项，弹窗不拉伸，外接键盘可用 |
| Phase 4：多设备 QA | AVD + 真机矩阵验证，修布局溢出/滚动/状态问题，截图对比 | 1–2 天 | 见第 6 节测试矩阵 |

总计约 5–10 个开发日（不含真机兼容性调试和反馈迭代）。建议先做 Phase 0 + Phase 1，拿到一个可用的平板下载/网盘/解析分栏版本后再打磨设置与细节。

## 6. 测试矩阵

### 窗口尺寸 / 设备

- 手机：411dp、360dp 竖屏/横屏 → 必须保持现有底栏和单列布局。
- 折叠屏：折叠态（手机宽）/展开态（约 673–840dp）/悬停态 → 断点切换、状态保存。
- 小尺寸平板：约 600–800dp 竖屏（Medium）/横屏（Expanded）。
- 大尺寸平板：约 1024–1280dp 横屏（Expanded）。
- 分屏 1/3、1/2、自由窗口反复拖宽/拖窄。
- 厂商真机：华为 MatePad（HarmonyOS 4/Android 兼容层）、荣耀 Pad、小米/Redmi Pad、OPPO/vivo Pad、三星 Galaxy Tab（能借到的设备）。
- 系统版本：Android 7/10/12L/13/14/16（重点 12L+ 大屏和 targetSdk 34 行为）。
- 主题/UI：现代 UI 与经典 UI、深色/浅色、大字体/大显示缩放。
- 输入：手势导航/三键导航、外接键盘、鼠标/触控板。

### 功能回归清单

1. 解析：粘贴/扫码/收藏/分享目录进入/下载/转存。
2. 网盘：各网盘登录、目录进入/返回、搜索、多选、下载、移动/分享/删除（可测范围内）。
3. 下载：新建/暂停/继续/重试/删除/打开文件/分享/多选底部操作栏。
4. 设置：下载线程、分网盘并发、限速、主题、语言、日志查看导出、公告、官网。
5. 状态保持：旋转、分屏、折叠、进程切换后输入内容/选中项/当前目录/下载任务状态不丢。
6. 底栏/rail 遮挡：每个列表滚到最底部，最后一项完整可见，底部操作栏不重叠。

## 7. 风险与注意事项

- 11 个 CloudScreen 代码高度重复（同一套 UI 模式复制多份），嵌入改造容易漏改某个平台；建议先在 `CloudDriveScreen` 抽公共骨架，再逐个接入，或新增共用 `CloudPaneScaffold`。
- `ResolveScreen`、`DriveScreen`、`DownloadScreen` 体量大（MainScreen 也超过 2700 行），分栏改造可能引入重组/状态丢失；先拆 Pane Composable，保留现有 ViewModel 与回调接口。
- 部分页面是独立 Activity/全屏覆盖（`FeijipanBrowserScreen`、`NativeExternalDriveScreen`、扫码等），需确认 rail 模式下的显示层级，避免出现“rail 在底下但全屏页没有 rail/返回”不一致。
- `targetSdk = 34` 升到 35/36 后大屏方向限制会被系统忽略，平板适配应与 targetSdk 升级一起验证。
- 1.4.27 的 `112dp` 底部留白目前在平板上会稍多；Phase 0/1 必须改成 `LocalBottomBarClearance`，不要等所有页面都写完再改。
- 没有本地 Android SDK/模拟器时只能靠 CI 编译与用户真机测试；每个 Phase 都需要至少一台安卓平板或 Android Studio AVD 验证后再合并到发布流程。
- 本轮本地仅完成 `WindowLayout.kt` + `WindowLayoutTest` 的离线编译/单测（19 项通过）、Go 测试与静态括号/EOL 检查；Android 工程仍需 CI 全量编译。`androidx.window:window:1.5.0` 显式依赖与 `WindowInfoTracker` API 已按本地缓存 AAR 的 `javap` 签名核对，但未做本地整包构建。
- 折叠屏避让仅在垂直分离铰链时调整双栏分隔；水平铰链/悬停态、不同厂商折叠屏的 `FoldingFeature.bounds` 与系统多窗口行为需真机验证。若某些 ROM 的窗口坐标与内容坐标不一致，`twoPaneHingeSpec` 有最小右栏宽度与左缘回退保护，但可能需要真机微调。
- 经典设置页未做分类双栏；`FeijipanBrowserScreen` / `NativeExternalDriveScreen` 仍是全屏覆盖（非嵌入），仅保证宽度/底部留白一致；硬件 Esc 对独立 Compose Dialog/底部弹窗窗口无效，依赖系统返回键。

## 8. 涉及文件清单（预估）

- `app/src/main/kotlin/com/yunget/app/ui/MainScreen.kt`
- `shared-ui/src/main/kotlin/com/yunget/app/ui/navigation/WindowLayout.kt`
- `shared-ui/src/main/kotlin/com/yunget/app/ui/navigation/PrimaryNavigation.kt`
- `app/src/main/kotlin/com/yunget/app/ui/screens/ResolveScreen.kt`
- `app/src/main/kotlin/com/yunget/app/ui/resolve/ShareDetailScreen.kt`、`ui/classic/ShareDetailScreen.kt`
- `app/src/main/kotlin/com/yunget/app/ui/screens/DriveScreen.kt`
- `CloudDriveScreen.kt`、`UCCoudScreen.kt`、`BaiduCloudScreen.kt`、`C139CloudScreen.kt`、`Pan115CloudScreen.kt`、`Pan123CloudScreen.kt`、`XunleiCloudScreen.kt`、`GuangYaCloudScreen.kt`、`ILanzouCloudScreen.kt`、`LanzouCloudScreen.kt`、`FeijipanBrowserScreen.kt`、`NativeExternalDriveScreen.kt`
- `app/src/main/kotlin/com/yunget/app/ui/screens/DownloadScreen.kt`
- `app/src/main/kotlin/com/yunget/app/ui/screens/SettingsScreen.kt`、`ui/classic/SettingsScreen.kt` 及二级设置页
- `app/src/main/AndroidManifest.xml`、`app/build.gradle.kts`、`gradle/libs.versions.toml`
- 可能新增 `shared-ui` 的窗口布局/底部留白工具与平板截图预览测试。
