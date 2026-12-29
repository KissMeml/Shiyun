# 拾云 HarmonyOS 页面布局对照（参考 Android 设计 · 鸿蒙原生实现）

> 原则：**只参考 Android 版的布局、信息架构与交互设计，不照搬 Jetpack Compose 写法**；所有界面用 HarmonyOS 官方设计规范与原生 ArkUI / ArkTS 实现。
>
> 官方依据：
> - HarmonyOS 设计规范和指南：<https://developer.huawei.com/consumer/cn/design/>
> - 文档中心（ArkUI 开发指南、组件参考、一多开发）：<https://developer.huawei.com/consumer/cn/doc/>
> - 本机 SDK 26 官方声明（组件/属性/系统颜色/系统符号）：`ohos-sdk-26/26.0.0/ets/component`、`ets/api`、`ets/build-tools/ets-loader/sysResource.js`

## 1. 官方规范基线（鸿蒙端统一遵守）

| 项目 | 约定 |
|---|---|
| 栅格与间距 | 4vp / 8vp 基础栅格；页面左右边距 16vp；卡片内边距 16vp；模块间距 12vp；按钮间距 8–12vp |
| 触控热区 | 可点击元素不小于 44vp × 44vp；列表项高度 56–72vp；小字号按钮用 `ButtonStyleMode` 原生高度而非强行压扁 |
| 字体阶梯 | 页面大标题 28–30fp Bold；分组标题 16fp Medium；列表主文案 15–16fp；正文 14fp；辅助说明 12–13fp；行高约 1.4–1.5 |
| 色彩 | 只用 `$r('sys.color.*')` 语义 token 自动适配深浅色：`background_primary/secondary`、`comp_background_list_card`、`comp_background_tertiary`、`font_primary/secondary/tertiary`、`brand`、`font_on_primary`、`warning`、`confirm`、`comp_divider` |
| 图标 | 系统符号优先：`SymbolGlyph($r('sys.symbol.*'))`、`BottomTabBarStyle` + `TabBarSymbol`；不自行绘制图标 |
| 导航 | 手机底部 `Tabs` + `BottomTabBarStyle`；二级页面用 `Navigation` + `NavPathStack`/`NavDestination`；平板/2in1 用分栏或侧边导航 |
| 响应式断点 | 跟随 HarmonyOS 一多规范：sm < 600vp（单栏 + 底部 Tab）、md 600–840vp（加宽/侧边导航）、lg ≥ 840vp（分栏或侧边栏）；实现用 `GridRow/GridCol` 断点或窗口宽度判断 |
| 弹层与反馈 | 轻提示 `promptAction.showToast`；确认 `AlertDialog`；复杂表单/编辑用 `bindSheet`；更多操作用 `Menu`；加载 `LoadingProgress`；下拉刷新 `Refresh` |
| 状态与动效 | 使用系统组件自带的选中态/过渡/几何动效；切 Tab 保留页面状态（`Tabs` 默认保留或 `Navigation` 栈） | 已补充卡片阴影、Tabs/侧边栏/设置分类过渡、输入聚焦描边、LoadingProgress、折叠区 animateTo、列表进出场过渡、进度平滑动画、空状态引导卡与扫码扫描线动画 |

## 2. 全局导航对照

| Android 版设计（MainScreen） | HarmonyOS 原生实现（Index） | 说明 |
|---|---|---|
| 4 个主 Tab：解析 / 网盘 / 下载 / 设置 | `Tabs` + `BottomTabBarStyle`，4 个 `TabContent` | 已完成；对应图标：`magnifyingglass` / `folder` / `arrow_down_circle` / `gearshape` |
| 竖屏底部导航栏 | `Tabs({ barPosition: BarPosition.End })` | 已完成 |
| 横屏切换侧边导航栏 | 宽度 ≥600vp 切换为 `Tabs({ barPosition: BarPosition.Start }).vertical(true)`，左侧 92vp 竖向图标 + 文字导航 | 已完成（MatePad Pro 13 验证） |
| 平板双栏（左列表、右详情） | 解析 / 网盘 / 下载 / 账号管理 / 设置页按宽度 ≥600vp 切换双栏 | 已完成（MatePad Pro 13 验证） |
| 顶部可折叠大标题，标题随 Tab 变化 | 根 `Navigation` + 各页面标题；二级页面使用 `NavDestination` 原生标题栏与返回键 | 二级页面（账号管理/网盘浏览）已完成；Tab 页标题后续可升级 `Navigation` |
| 切 Tab 保留页面状态 | `Tabs` 子页面保留在组件树中，或每 Tab 独立 `NavPathStack` | 已具备基础 |
| 账号管理作为网盘/设置下的二级页面 | 根 `Navigation` + `NavDestination`（从网盘页「管理账号」或平台「登录」进入，全屏、隐藏底部 Tab，带原生返回键） | 已完成 |

## 3. 分页面布局对照

### 3.1 解析页（Android `ResolveScreen` → HarmonyOS `ResolveView`）

| 区域 | Android 版设计 | HarmonyOS 原生布局/组件 | 当前状态 |
|---|---|---|---|
| 页头 | 大标题「解析」+ 可折叠 | `Navigation` 标题「解析」；或页面标题 28fp Bold + 副标题 14fp | 已有页面标题，待换 `Navigation` |
| 剪贴板建议卡 | 检测到剪贴板有链接时显示，右侧「粘贴 / 忽略」 | `PasteButton` 安全控件授权后读取剪贴板；检测到链接显示卡片：标题（平台分享/下载链接）+ 链接预览 +「忽略 / 粘贴并解析」 | 已完成（遵循 HarmonyOS 剪贴板安全模型，需点击粘贴授权） |
| 输入区 | 多行链接输入；粘贴 / 扫码 / 提取码切换；提取码输入；主按钮「开始解析/开始下载」 | 卡片内 `TextArea` + `TextInput` + 原生 `PasteButton` +「扫码」按钮 + 主按钮；扫码全屏 `QrScannerView`（ArkWeb + jsQR），支持相机预览与「从相册选择」（PhotoViewPicker + ImageKit 压缩 + jsQR 图片识别） | 已完成（相机/相册实扫真机待回归；多链接候选待做） |
| 首页快捷区 | 常用/历史/收藏快捷网格 + 说明提示卡 | 输入卡内「收藏 / 收藏夹 / 历史」按钮；横向 `Scroll` + 卡片展示已固定的快捷方式，点击回填并解析；收藏夹/历史为可展开卡片，支持删除与清空 | 已完成（MatePad Pro 13 验证；收藏分类/重命名待做） |
| 识别结果卡 | 识别类型、平台、分享 ID、提取码、备注 | `ListItem` 卡片 + 平台/类型标签（`Chip` 或胶囊 `Text`） | 已完成 |
| 结果列表 | 文件/文件夹行，尾部「下载」或进入下一级；顶部路径/返回 | `List` + `ListItem`，分割线；文件夹用 `symbol.folder`，文件用 `symbol.doc_text`；可预览文件增加「眼睛」按钮，点击打开 `PreviewView`；尾部小按钮 `ButtonStyleMode.EMPHASIZED/NORMAL` | 已完成（目录可逐级进入） |
| 多链接候选 | 文本中发现多条链接时显示可切换列表 | `List` 或 `Chip` 横向选择 + 结果更新 | 待做 |
| 平板布局 | 双栏：左输入、右结果 | 宽度 ≥600vp 自动双栏：左 400vp 输入/识别结果，右结果列表；窄屏单列 | 已完成（MatePad Pro 13 验证） |
| 空状态 | 说明支持的平台与链接类型 | 居中 `SymbolGlyph(magnifyingglass)` + 说明文案 | 已完成 |

### 3.2 网盘页（Android `DriveScreen` → HarmonyOS `DriveView`，待新建）

| 区域 | Android 版设计 | HarmonyOS 原生布局/组件 | 备注 |
|---|---|---|---|
| 页头 | 大标题「网盘」 | 页面标题 28fp Bold + 副标题（后续可换 `Navigation` 标题栏） | 已完成 |
| 总览卡 | 「x / y 个平台已登录」+ 提示语 + 「管理账号」按钮 | `ListItem` 卡片 + `Button`（`NORMAL`）→ 跳转账号管理 `NavDestination` | 已完成 |
| 平台分组 | 按平台分组，组头含平台名与数量 | 已登录账号列表 + 其他平台列表；后续按平台分组时改 `ListItemGroup` | 基础完成 |
| 账号卡片 | 头像字、昵称、描述、容量条、更多菜单、登录/浏览按钮 | `ListItem` 卡片：首字头像 `Text` + 平台/昵称 + 描述 + 「浏览」按钮；配额条/更多菜单待配额接口 | 基础完成 |
| 文件夹浏览 | 逐级进入、面包屑返回、搜索、排序、多选 | `NavDestination` 页面：`Search` + `Select` 排序（名称/大小、文件夹优先）+ `Checkbox` 多选/全选 + 底部「下载所选」+ 文件夹打开/文件下载；文件行增加预览按钮，点击打开 `PreviewView`；工具栏「上传文件」按钮打开 `DriveUploadView`；多选模式提供「分享 / 移动 / 重命名 / 删除」，分享打开 `DriveShareView`、移动打开 `DriveMoveView` | 排序与多选已补齐；在线预览、上传、分享、移动已接入（分享/移动/上传待真机登录账号回归） |
| 空/未登录状态 | 提示选择平台登录 | 其他平台列表的「登录」按钮直接进入账号管理并预选平台 | 已完成 |
| 平板布局 | 双栏：左账号/平台列表，右文件浏览 | 窗口宽度 ≥600vp 自动双栏：左 380vp 账号/平台列表，右 `DriveBrowserView`；窄屏仍走 `NavDestination` | 已完成（MatePad Pro 13 验证） |

### 3.3 下载页（Android `DownloadScreen` → HarmonyOS `DownloadsView`）

| 区域 | Android 版设计 | HarmonyOS 原生布局/组件 | 当前状态 |
|---|---|---|---|
| 页头 | 大标题「下载」 | `Navigation` 标题「下载」 | 已有页面标题 |
| 搜索与筛选 | 搜索文件/平台/主机；筛选 全部 / 进行中 / 已完成 | `Search` 组件 + `Select` 筛选（全部 / 下载中 / 已暂停 / 已完成 / 失败） | 已完成 |
| 任务列表 | 图标、文件名、来源平台、状态、进度、速度、操作按钮 | `List` + `ListItem`：主文案 + 状态副文案 + `Progress` + 进度/速度/ETA/线程数文案 + 尾部按钮；失败任务提供「重试」；顶部汇总进行中/已完成与总速度；`swipeAction` 左滑按状态露出暂停/继续/重试/导出 + 删除 | 已完成（MatePad Pro 13 验证左滑与删除确认） |
| 多选批量 | 长按/菜单进入多选；底栏 暂停 / 继续 / 重试 / 删除；确认弹窗 | 「多选」进入选择模式，`Checkbox` + 全选/取消全选 + 批量暂停/继续/重试/删除；删除统一走 `AlertDialog` 确认 | 已完成 |
| 平板布局 | 双栏：左列表、右任务详情 | 宽度 ≥600vp 自动双栏：左 440vp 任务列表/筛选（选中高亮），右任务详情；窄屏点击任务进入详情并可返回列表 | 已完成（MatePad Pro 13 验证） |
| 空状态 | 提示去解析页粘贴直链 | 居中 `SymbolGlyph(arrow_down_circle)` + 引导文本 + 特性标签 + 「手动添加下载」按钮 | 已完成 |
| 已完成任务预览 | 点击已完成文件可打开/预览 | 详情操作区增加「预览」按钮，直接读取下载沙盒文件打开 `PreviewView`（图片/视频/音频/文本/Markdown） | 已完成（MatePad Pro 13 验证本地文本预览、Markdown 渲染与视频控制条） |
| 手动添加下载 | 输入直链与文件名手动创建任务 | 右下角悬浮按钮「＋ 手动添加下载」与空状态按钮打开原生模态弹窗：URL `TextInput`、可选文件名 `TextInput`、校验错误提示、取消 /「开始下载」带 `LoadingProgress`；文件名留空时按 URL 路径自动命名并在占位符提示「留空自动命名：xxx」 | 已完成（MatePad Pro 13 验证自动命名、自定义命名与任务落盘） |
| 重命名已完成任务 | 已完成任务支持重命名本地文件 | 任务详情「重命名」按钮打开弹窗，预填当前文件名；保存时校验已完成状态、空名/路径分隔符/重名，调用 `fileIo.renameSync` 重命名应用下载目录文件，并同步更新任务名、路径与持久化记录 | 已完成（MatePad Pro 13 验证改名与重启后保留） |

### 3.4 设置页（Android `SettingsScreen` → HarmonyOS `SettingsView`）

| 区域 | Android 版设计 | HarmonyOS 原生布局/组件 | 当前状态 |
|---|---|---|---|
| 页头 | 大标题「设置」 | `Navigation` 标题「设置」 | 已有页面标题 |
| 分组结构 | 下载与引擎 / 解析、插件与网络 / 外观与系统 / 备份、迁移与更新 / 关于拾云 | `List` + `ListItemGroup`（组标题 `header`，说明 `footer`）；组内 `ListItem` 行 | 目前是平铺卡片，待改分组 |
| 行样式 | 标题 + 摘要 + 右侧控件/箭头 | `ListItem`：左 `Column`（标题 16fp + 摘要 12fp），右 `Toggle` / `Select` / `Chevron`（`symbol.chevron_right`） | 待做 |
| 语言切换 | 跟随外观或系统 | `SegmentButton` 或 `Row` 两个原生按钮（当前已是原生按钮） | 已完成基础 |
| 下载设置 | 最大并发、线程数、限速、失败自动重试 | 4 个原生 `Select`，修改即时写偏好并调用引擎 `setMaxActiveTasks` / `setSpeedLimit` | 已完成（MatePad Pro 13 验证持久化） |
| 备份与恢复 | 加密导出/导入网盘认证与设置 | 密码输入（至少 8 位）+ 导出/导入按钮，PBKDF2 + AES-256-GCM 加密文件，文件选择器读写；保留同平台多账号、默认标记、收藏与历史，导入覆盖现有对应数据 | 已完成（MatePad Pro 13 验证导出/错误密码/多账号导入） |
| 日志 | 实时日志、导出日志、清空 | 内存环形日志（500 条），展开滚动查看、导出 txt、清空 | 已完成（MatePad Pro 13 验证） |
| 网络与 DoH | GitHub 镜像、自定义 DoH、代理等 | DoH `Select` 预设 + 自定义 URL；下载代理输入与应用（http/https/socks5/socks4）；GitHub 镜像前缀输入与应用；DoH/代理透传 TurboDL，镜像在 CoreBridge 应用到 GitHub 条目 | 已完成（MatePad Pro 13 验证） |
| 诊断 | 并发任务诊断、连接诊断结果分享 | 引擎状态与 capabilities、任务/总速度/设置汇总、`@kit.NetworkKit` HTTP Range 连通性测试与耗时；「并发任务诊断（1/2/3 并行）」运行真实临时任务并输出耗时与合计速度；支持复制/清空；诊断历史最近 10 条可展开、载入、复制、删除、清空 | 已完成（MatePad Pro 13 验证） |
| 更新检查 | 检查更新、预发布开关、更新弹窗（含镜像下载） | 启动自动检查（每版本提示一次）+ 设置页「版本与更新」手动检查，展示版本/说明，支持下载 HAP 到下载列表或打开发布页；GitHub 镜像回退 | 已完成（MatePad Pro 13 验证；预发布通道待做） |
| 深链 | `yung://resolve`、ACTION_VIEW/SEND/PROCESS_TEXT | `ohos.want.action.viewData` + `yung://resolve` / `shiyun://resolve`（url/text/link + pwd/password/code），`DeepLinkStore` 分发到解析页自动解析；兼容参数内链接文本 | 已完成（MatePad Pro 13 验证） |
| 开发菜单 | 检查更新、并发诊断、开发调试与日志 | 独立「开发菜单」分类/卡片：账号、收藏、解析历史、下载任务、诊断历史、运行日志统计；重置下载设置、清空下载任务记录/解析历史/收藏/诊断历史/运行日志、复制应用信息、刷新统计，全部带确认弹窗 | 已完成（并发诊断/模拟检查更新待后续） |
| 子对话框 | 备份/诊断/开发菜单等弹窗 | `bindSheet` 半模态面板或 `AlertDialog` | 破坏性操作确认已完成；复杂弹窗待按需补充 |
| 平板布局 | 左侧分类列表 + 右侧内容 | 左侧 240vp 分类（语言 / 下载 / 解析能力 / 关于）+ 右侧滚动内容 | 已完成（MatePad Pro 13 验证） |

### 3.5 账号与登录（Android `AccountManagerScreen` + 各 `*LoginScreen` → `AccountsView`/`NavDestination`）

| 区域 | Android 版设计 | HarmonyOS 原生布局/组件 | 当前状态 |
|---|---|---|---|
| 入口 | 网盘页「管理账号」进入账号管理列表 | `NavDestination` 页面（从网盘页/设置进入） | 已收进网盘页（全屏二级页面） |
| 账号列表 | 按平台列出账号，支持多账号、主账号标记、备注、删除 | `List` + `ListItem` 卡片：平台/昵称 +「默认」徽标 + 脱敏凭证 +「设为默认 / 重新登录 / 删除」；删除默认账号自动提升同平台剩余账号 | 已完成（MatePad Pro 13 验证） |
| 平板布局 | 双栏：左账号列表、右登录面板 | 宽度 ≥600vp 双栏：左 420vp 已保存账号列表，右平台选择 + 网页登录卡片 | 已完成（MatePad Pro 13 验证） |
| 新增/编辑 | 半屏/全屏登录页，按平台显示：网页登录（自动提取 Cookie）、账号密码、短信验证码、粘贴 Cookie | `NavDestination` 登录页：平台 `Chip` +「打开网页登录」按钮；全屏 ArkWeb `Web` 页 + 顶部「返回 / 提取并保存」；不再提供 Cookie 粘贴、账号密码、短信验证码表单（这些方式均在官网网页内完成） | 网页登录为唯一登录入口 |
| 登录验证 | 保存前调用解析核验证，失败给出明确错误 | 网页登录页面内自动轮询提取并调用 `verifyLoginCookie` 校验；状态用 `warning/confirm` 语义色 | 验证接口已接 |
| 凭证存储 | Android Keystore 加密保存 | `SecretStore` 使用 HarmonyOS Asset Store Kit 加密保存，preferences 仅存元数据；旧明文自动迁移 | 已完成（MatePad Pro 13 模拟器验证重载） |
| 进度与提示 | Snackbar / 加载态 | `promptAction.showToast` + `LoadingProgress` | 已有 toast |

## 4. Android → HarmonyOS 原生组件映射总表

| Android / Compose 设计元素 | HarmonyOS 原生组件 |
|---|---|
| Scaffold / TopAppBar（大标题、折叠） | `Navigation` + `NavDestination` 标题栏（或页面标题 `Text`） |
| NavigationBar / NavigationRail | `Tabs` + `BottomTabBarStyle`；宽屏侧边导航/`SideBarContainer` |
| LazyColumn | `List` + `ListItem`（分组用 `ListItemGroup`，分割线用 `divider`） |
| LazyVerticalGrid | `Grid` / `GridRow` + `GridCol`（响应式断点） |
| Card | `ListItem` 卡片（`comp_background_list_card`、圆角 16vp）或 `Column` + 系统圆角 |
| OutlinedTextField / TextField | `TextInput` / `TextArea`（输入底色 `comp_background_tertiary`） |
| Button / FilledTonalButton / TextButton | `Button` + `ButtonStyleMode.EMPHASIZED / NORMAL / TEXTUAL` |
| FilterChip / InputChip | `Chip`（`activated`、`allowClose: false`）或 `ChipGroup` |
| TabRow（分段切换） | `SegmentButton` / `Tabs`（`SubTabBarStyle`）或 `Chip` 组 |
| SearchBar | `Search` 组件 |
| LinearProgressIndicator | `Progress({ type: ProgressType.Linear })` |
| AlertDialog / ModalBottomSheet | `AlertDialog` / `bindSheet` / `promptAction.openCustomDialog` |
| Snackbar | `promptAction.showToast` |
| DropdownMenu | `Menu` / `bindMenu` |
| Icon (Material Icons) | `SymbolGlyph($r('sys.symbol.*'))` 系统符号 |
| SwipeToDismiss | `List`/`ListItem` 的 `swipeAction` |
| PullToRefresh | `Refresh` 组件 |
| 平板 WindowSizeClass 双栏 | `Navigation` 分栏模式 / `GridRow` 断点 |

## 5. 当前实现差距与推进顺序

1. **导航对齐**：合并为 Android 同款四 Tab（解析 / 网盘 / 下载 / 设置），账号管理改为网盘页「管理账号」子页面；接 `Navigation` 原生标题栏与 `NavPathStack`。
2. **新建网盘页**：总览卡 + 平台分组 + 账号卡片 + 文件浏览（复用 `listDriveDir` 与已验证的 NAPI）。
3. **解析页补齐**：历史与收藏、快捷方式、剪贴板建议、扫码、平板双栏已完成；剩余多链接候选与相册扫码入口。
4. **下载页补齐**：搜索、状态筛选、多选批量、失败重试、实时速度/ETA/线程/总速度统计、左滑操作、删除确认弹窗、任务详情与持久化恢复已完成。
5. **设置页分组**：已拆分语言与更新 / 下载 / 备份与日志 / 网络与诊断 / 解析能力 / 开发菜单 / 关于，接入下载参数、加密备份恢复、运行日志、DoH、下载代理、GitHub 镜像、网络诊断与并发任务诊断、诊断历史、开发菜单与更新检查；剩余预发布更新通道与更多外部分享入口。
6. **账号与登录补齐**：网页登录（ArkWeb + CookieManager）与 Asset Store Kit 加密存储已完成，其他登录入口已移除；剩余为同平台多账号 + 主账号切换、真实账号回归各平台网页登录提取规则。
7. **自适应**：宽屏左侧竖向导航栏、解析/网盘/下载/账号管理/设置双栏均已完成（≥600vp 断点，MatePad Pro 13 验证）；2in1 与窗口缩放细节待继续打磨。

> 说明：本文件是设计对照，不是实现清单的终稿；每完成一项，在对应行的「当前状态」更新，并按官方文档核对所用组件/属性是否属于对应 API 版本。
