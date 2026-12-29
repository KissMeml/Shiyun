# 拾云 Shiyun · HarmonyOS NEXT

本目录是拾云 **HarmonyOS NEXT（鸿蒙）** 客户端的独立工程，与仓库里的 Android / iOS / Windows 代码隔离。当前已经做到「**可构建、可签名、内置 TurboDL 下载引擎的 HAP**」，但还没有在真机上验证运行。

> 产品定位与各端一致：本地优先的网盘分享解析与下载客户端；不包含上游匿名统计、社区、版本策略、默认插件源与官网下载 CDN。

## 当前进展

### 已实现

- **内置 TurboDL 下载引擎**：C++20 引擎 `libturbodl_engine.so`（AArch64，静态链接 LibreSSL 4.4.1 + curl 8.23.0 + SQLite + pugixml）已经打包进 HAP；NAPI 桥 `libshiyun_download.so` 暴露给 ArkTS。
  - 支持能力：HTTP/HTTPS 多连接分段并发（按偏移直写、无合并阶段）、断点续传、镜像、SHA-256 校验、ED2K-over-HTTP 校验、Metalink。
  - 应用内下载服务 `DownloadService` 已切换为 TurboDL，支持进度、实时速度（EMA 平滑）、剩余时间 ETA、活动连接数、总速度汇总、暂停/恢复、重试、取消/移除、完成后经系统文件选择器导出。
  - 下载引擎支持 DoH（DNS over HTTPS，`dohUrl`）与代理（`proxy`，http/https/socks5/socks4），设置页可选择预设 DoH 或自定义地址，仅作用于下载引擎域名解析与下载连接。
  - GitHub 镜像前缀在解析结果返回后应用到 `github` 条目的下载地址（解析、目录展开、下载直链兜底均覆盖），不修改 Go 解析核。
  - 下载任务持久化到 preferences：应用被强杀后重启会自动恢复任务列表，未完成任务用同一 `stableKey` 重新提交，借助引擎 checkpoint 从断点续传；已完成任务校验本地文件是否存在。
  - 下载设置可调并持久化：最大同时下载任务数、单任务连接数、全局速度限制、失败自动重试次数，修改后即时调用引擎 `setMaxActiveTasks` / `setSpeedLimit` 生效。
  - 随包携带 `cacert.pem`，运行时释放到沙盒并交给引擎做证书校验。
  - 引擎源码复刻在本仓 `third_party/TurboDL/`（上游 `e3cbd95`，MIT，保留 LICENSE 与 OHOS 兼容补丁），不再依赖仓外目录；参数与安卓原生引擎预览对齐：全局总连接上限 512（此前写死 32 导致选 512 线程实际只跑 32 路）、缓冲预算 64 MiB、单连接请求窗口 16 MiB、多连接走 HTTP/1.1、跳过无预期哈希的最终校验、默认桌面 Chrome 125 UA。详见 [third_party/README.md](third_party/README.md)。
- **鸿蒙原生 ArkUI 界面**：
  - 四个主 Tab（解析 / 网盘 / 下载 / 设置）与 Android 对齐：手机 `Tabs` + `BottomTabBarStyle` + 系统符号图标；宽屏（≥600vp）切换为左侧竖向导航栏；根 `Navigation` + `NavDestination` 提供全屏二级页面（账号管理、网盘浏览）
  - 下载页支持搜索、状态筛选（全部 / 下载中 / 已暂停 / 已完成 / 失败）、多选与批量暂停/继续/重试/删除、失败任务重试；任务卡片与详情展示实时速度、ETA、活动线程数，顶部汇总进行中/已完成数量与总速度；任务卡片支持左滑快捷操作（按状态显示暂停/继续/重试/导出 + 删除），单个删除与批量删除均带确认弹窗；详情展示下载地址；窄屏支持任务详情页返回列表，宽屏保持左右双栏
  - 下载页支持「手动添加下载」与已完成任务「重命名」：空状态引导卡与右下角悬浮按钮均可打开添加弹窗，输入 http/https 直链并可选填保存文件名；文件名留空时按 URL 路径自动命名（仅在路径完整后提示，例如 `Release`），弹窗内实时显示「留空自动命名：xxx」；已完成任务详情提供「重命名」，直接重命名应用下载目录中的本地文件并同步更新任务名与路径，重名/非法名称/非完成任务会被校验拦截；任务与改名结果随 preferences 持久化，重启后保留
  - 设置页「网络与诊断」：DoH 预设（系统 DNS / Cloudflare / Google / 阿里 DNS / DNSPod）与自定义 DoH；下载代理（http/https/socks5/socks4，留空直连）；GitHub 镜像前缀（留空直连，解析出的 GitHub 下载地址自动拼接前缀）；诊断卡片汇总引擎状态、引擎能力 JSON、当前任务与总速度、生效设置，并对指定地址发起 HTTP Range 测试显示状态码与耗时，可复制结果或清空
  - 诊断历史：每次诊断自动保存最近 10 条记录（时间、目标地址、摘要、完整结果）到 preferences，可在诊断卡片内展开查看、点击载入、单条复制/删除或清空
  - 开发菜单：宽屏左侧分类独立入口（窄屏为设置列表卡片），展示账号/收藏/解析历史/下载任务/诊断历史/运行日志统计，提供重置下载设置、清空下载任务记录（保留沙盒文件）、清空解析历史、清空收藏夹、清空诊断历史、清空运行日志、复制应用信息与刷新统计；清空与重置操作均带确认弹窗
  - Pad 双栏布局：解析页（左输入 / 右结果）、网盘页（左账号平台 / 右文件浏览）、下载页（左列表 / 右详情）、账号管理（左已保存账号 / 右网页登录）、设置页（左分类 / 右内容）
  - 列表统一使用原生 `List` / `ListItem`（解析结果、下载任务、账号、设置）
  - 平台选择使用原生高级组件 `Chip`；按钮使用 `ButtonStyleMode` 原生样式（EMPHASIZED / NORMAL / TEXTUAL）
  - 全部界面颜色改用 `$r('sys.color.*')` 系统颜色 token，自动跟随深浅色；中文默认、可切英文
  - **动效与细节**：全局卡片圆角 + 柔和阴影；Tabs 切换动画 220ms；Pad 侧边导航图标缩放与选中底色过渡；解析输入框聚焦描边动画、主按钮与扫码状态内嵌 `LoadingProgress`、收藏夹/历史展开收起 `animateTo`、结果卡图标容器与进出场过渡、空状态引导卡（平台/引擎/本地优先标签）；下载进度条平滑动画、状态文字颜色过渡、任务图标容器、任务卡进场过渡；网盘页登录比例进度条与默认账号高亮边框；设置分类图标缩放/底色过渡、折叠区动画；扫码框内扫描线动画
- **平台官方图标与中文品牌名**：从仓库现有 Android/iOS 资源复用 20 个平台官方 Logo，并补充从各平台官方站点获取的阿里云盘、天翼云盘、腾讯微云、联通沃盘、PikPak 图标（统一 128×128 PNG 放在 `resources/base/media/logo_*.png`）；`Providers.ets` 补齐全部平台中文名（阿里云盘、天翼云盘、腾讯微云、联通沃盘、中国移动云盘、迅雷云盘、夸克网盘等），网盘页平台列表/账号卡片、账号管理平台选择、下载任务图标、解析识别结果与结果徽标、网页登录标题、设置页解析能力标签均改用官方图标。
- **链接识别**：纯 ArkTS `LinkDetector`，规则对齐 Go 的 `Detect`（夸克、UC、迅雷、百度、139、123、115、光鸭、小飞机、城通、蓝奏、GitHub、视频站、直链、磁力）。
- **账号管理（同平台多账号）**：`AccountStore` 支持同一平台保存多个账号，每个平台有一个「默认」账号；账号管理页可添加账号、重新登录指定账号、设为默认、删除（删除默认账号时自动提升同平台剩余账号）；网盘页展示账号总数与默认标记，非默认账号可一键设为默认并刷新右侧浏览；解析、浏览与下载直链默认使用各平台默认账号的 `cookiesJson`。旧版本按平台单账号保存的凭证首次加载时自动迁移（账号 id 沿用平台名，资产库别名兼容）。
- **备份兼容多账号**：导出/导入备份保留账号 id、默认标记与同平台多账号关系；导入时覆盖现有账号、收藏、历史与设置。
- **Cookie 加密存储**：新增 `SecretStore`（`@kit.AssetStoreKit`），网页登录提取的 Cookie/Token 以 `SECRET` 形式加密保存到 HarmonyOS 系统资产库（`Accessibility.DEVICE_FIRST_UNLOCKED`）；preferences 只保存平台、昵称、时间等非敏感元数据。旧版本明文 Cookie 在首次加载时自动迁移到资产库并清除明文。
- **网页登录（唯一登录方式）**：`WebLoginView` 使用 ArkWeb `Web` 组件加载各平台官方登录页（夸克、UC、百度、移动云盘、115、123、阿里云盘、天翼、微云、联通沃盘、城通、迅雷、PikPak、哔哩哔哩、小红书），通过 `WebCookieManager.fetchCookieSync` 与 `runJavaScript` 提取 Cookie/Token，自动轮询并调用 `verifyLoginCookie` 校验，成功后写入加密存储；失败时可手动点「提取并保存」。账号页不再提供 Cookie 粘贴、账号密码或短信验证码登录入口。
- **网盘页已上线**：`DriveView` 显示登录平台总览、已登录账号（浏览/管理账号）、其他平台登录入口；`DriveBrowserView` 在 `NavDestination` 中以 `Search` + `List` 浏览 `listDriveDir` 返回的文件夹/文件并可直接发起下载。账号管理已从一级 Tab 移为网盘页的二级页面，可预选平台。
- **更新检查**：`UpdateChecker` 调用 GitHub 最新 Release API（直连，配置了 GitHub 镜像时同时尝试镜像地址），按数字版本比较判断是否有新版本；应用启动 1.5 秒后自动检查并每版本只弹窗提示一次，设置页「语言与更新」可手动检查并展示版本/更新说明；若 Release 含 `.hap` 资产可一键加入下载列表（应用镜像前缀），否则提示前往 Release 页面查看。
- **深链与外部入口**：`EntryAbility` 声明 `ohos.want.action.viewData` + `yung://resolve` / `shiyun://resolve`，支持 `url`/`text`/`link` 与 `pwd`/`password`/`code` 查询参数；`onCreate` 与 `onNewWant` 统一经 `DeepLinkStore` 分发，启动时消费待处理链接，运行中收到新链接自动切回解析 Tab、回填并解析；也兼容 `want.parameters` 中的链接文本与 http(s) 分享链接 URI。
- **并发任务诊断**：网络诊断卡片新增「并发任务诊断（1 / 2 / 3 并行）」，对诊断地址分别启动 1、2、3 个真实 TurboDL 临时任务，记录完成数、耗时与合计平均速度，诊断结束后自动移除临时任务并清理沙盒测试文件，结果写入诊断历史。
- **应用内预览**：新增 `PreviewTypes` 识别图片/视频/音频/文本/Markdown 后缀，全屏 `PreviewView` 支持图片双指缩放与双击还原、视频播放（AVPlayer + XComponent，控制条改为 Android Media3 风格：底部渐变控制条 / 播放暂停 / 当前时间与总时长 / 进度条 / 倍速 0.75x–2x / 全屏沉浸，播放中 3.2 秒自动隐藏控件，点击画面切换显隐，画面中央大播放/暂停按钮，缓冲时显示加载指示）、音频播放器、文本前 512KB 等宽预览与复制；`.md` / `.markdown` 由纯 ArkTS `Markdown.ets` 离线解析渲染（标题、段落、粗体/斜体/删除线/行内代码/链接、引用、有序与无序列表、围栏代码块带语言标签、分割线、独立图片占位、表格按引用行展示），相对链接按文件地址补全；文本读取改用字节缓冲并按 UTF-8（严格）→ GBK → ISO-8859-1 逐级解码，GBK 文本不再乱码；解析结果行、网盘浏览页文件行、已完成下载任务详情均提供预览入口；远程文件先经 Go 解析核取直链与请求头，图片/文本/媒体请求失败时展示错误并可重试；本地已完成文件直接读取沙盒路径预览，不依赖网络。
- **剪贴板建议**：遵循 HarmonyOS 剪贴板安全模型，使用原生 `PasteButton` 安全控件替代普通按钮；用户点击「粘贴」授权后读取剪贴板，若识别为分享链接/直链则显示建议卡（平台/直链类型、链接预览、「忽略 / 粘贴并解析」），确认后自动回填并解析，识别不了链接的普通文本直接填入输入框。
- **扫码与相册识码**：解析页「扫码」按钮先申请相机权限，再显示 `QrScannerView` 全屏扫描页（ArkWeb 加载本地 `scan.html` + 随包 `jsQR.js`，摄像头预览 + 取帧识别）；扫描页右上角「从相册选择」调用系统 `PhotoViewPicker` 选择图片，在 ArkTS 侧用 ImageKit 解码并按最长边 1280 缩放后压缩为 JPEG data URL，交给页面内 jsQR 识别；识别期间暂停相机取帧、失败自动恢复；识别结果回填解析页并自动解析；支持关闭取消，相机不可用/无权限时给出明确提示。
- **设置页备份与日志**：`BackupService` 支持导出/导入密码加密备份（PBKDF2-SHA256 派钥 + AES-256-GCM，随机 salt/IV），备份包含已登录账号凭证、下载设置、收藏与历史、语言；导入后凭证重新经 Asset Store 加密保存并刷新界面。`AppLog` 记录本次运行期间的启动、解析、下载、备份等事件（内存环形缓冲 500 条），设置页可展开查看、导出为文本、清空。
- **Go 解析核已接入**：`libshiyun_core.so`（`shiyun-mygo/mobilebridge` + 完整解析器）+ `libshiyun_napi.so`（模块 `shiyun_napi`）已打包到 `entry/libs/arm64-v8a/` 和 `entry/libs/x86_64/`；`CoreBridge` 默认使用 `NativeCore`，支持 `resolve`、`listShareDir`、`resolveDownloadLink`、`verifyLoginCookie`、`listDriveDir`。
  - 粘贴网盘分享链接可解析出文件/文件夹列表；文件夹可点击「打开」逐级浏览与返回；点击下载时先调用 `resolveDownloadLink` 换到真实下载直链，再交给 TurboDL。
  - 已接入账号登录与 `cookiesJson`，需要登录态的解析、网盘浏览与下载直链会自动带上对应平台的凭证。
- **直链解析兜底**：`LocalCore`（纯 ArkTS 链接识别 + 直链）仍保留，可通过 `setCoreApi` 切换。
- **构建产物**：
  - `dist/Shiyun-1.4.45-OpenHarmony-arm64-x86_64-unsigned.hap`（未签名，多 ABI，约 30 MB）
  - `dist/Shiyun-1.4.45-OpenHarmony-arm64-x86_64-signed.hap`（使用 OpenHarmony 公共调试材料签名，`hap-sign-tool verify-app` 通过，约 30 MB）
  - HAP 内同时包含两套原生库：
    - `libs/arm64-v8a/`：真机用，`libturbodl_engine.so`（4.1 MB）、`libshiyun_download.so`、`libshiyun_core.so`（8.2 MB）、`libshiyun_napi.so`
    - `libs/x86_64/`：DevEco 本地模拟器用，同样四个库（约 4.4 / 446 KB / 9.0 MB / 368 KB）
  - 另含 `resources/rawfile/cacert.pem`、`ets/modules.abc`。

### 尚未完成

- **真实账号与真机回归**：已在 MatePad Pro 13 模拟器完成安装、启动、网页登录页加载、加密存储持久化、下载设置与任务断点恢复验证；真实网盘账号登录与真机（arm64）仍待验证。
- **账号登录增强**：登录入口已收敛为网页登录 + Asset Store 加密存储；已支持同平台多账号与默认账号切换；部分平台网页登录的 Cookie/Token 提取规则需用真实账号进一步验证（网页登录页内可直接扫码）。
- **完整下载协议**：HLS/DASH（FFmpeg）与 BT/磁力（libtorrent + Boost）尚未编译接入；当前是精简引擎。
- **后台保活**：引擎在应用进程内运行，ArkTS 每 250ms 轮询事件；退后台后的表现待真机验证。
- **签名**：仓库使用 OpenHarmony 公共调试材料签名；零售 HarmonyOS NEXT 真机通常需要用 DevEco Studio/华为开发者证书重新签名。
- 解析页多链接候选等仍待后续补齐；扫码/相册识码在无摄像头、相册为空的模拟器上只能验证权限申请、扫描页 UI 与相册选择器打开/取消，实际二维码识别需真机或带照片的相册验证。

## 目录结构

```
harmony/
├── AppScope/                     应用级配置（bundleName: com.kissmeml.shiyun，版本 1.4.45）
├── entry/
│   ├── libs/arm64-v8a/           真机原生库：libturbodl_engine / libshiyun_download / libshiyun_core / libshiyun_napi
│   ├── libs/x86_64/              DevEco 模拟器原生库（同名四个库）
│   └── src/main/
│       ├── cpp/                  NAPI 源码（shiyun_download_napi.cpp）与类型声明 types/libshiyun_download/
│       ├── module.json5          模块声明、Ability、权限（deviceTypes: default/tablet/2in1）
│       ├── ets/
│       │   ├── entryability/     EntryAbility：初始化偏好与下载服务
│       │   ├── pages/Index.ets   四 Tab 主框架 + 根 Navigation
│       │   ├── view/             ResolveView / DriveView / DriveBrowserView / DownloadsView / SettingsView / AccountsView / WebLoginView / QrScannerView
│       │   ├── service/          DownloadService（TurboDL 驱动）、TurboDownloadEngine（NAPI 封装）、BackupService、UpdateChecker
│       │   ├── core/             LinkDetector、CoreBridge（NativeCore 接 Go 解析核 / LocalCore 兜底）
│       │   ├── data/             PreferencesStore、AccountStore、SecretStore（Asset Store 加密）、DownloadSettingsStore、ResolveStore、DiagnosticStore
│       │   ├── model/            Models
│       │   └── common/           L10n、Format、Providers、WebLoginConfig、AppLog、DeepLink
│       └── resources/            base / zh_CN / en_US / dark / rawfile/{cacert.pem,scan.html,jsQR.js}
├── scripts/build-hap.sh          一键构建 HAP（自动处理中文路径）
├── dist/                         已构建的 unsigned / signed HAP
├── spike/                        编译验证与引擎移植记录（Go 核心、curl、TurboDL 引擎）
├── third_party/TurboDL/          自持 TurboDL 源码副本（MIT，上游 e3cbd95 + OHOS 补丁）
├── docs/ADAPTATION.md            适配方案、里程碑与风险
└── build-profile.json5           构建配置（OpenHarmony SDK 26.0.0 / API 26）
```

## 如何构建

### 1. 准备工具

- **OpenHarmony SDK（API 26）**：`https://repo.huaweicloud.com/openharmony/os/7.0-Release/ohos-sdk-windows_linux-public.tar.gz`
  - 包内是各组件 zip，解压到 `<SDK_ROOT>/26.0.0/` 下：`ets/`、`js/`、`native/`、`toolchains/`、`previewer/`。
- **Command Line Tools 26.0.0.621**：
  - `https://repo.huaweicloud.com/openharmony/compiler/hvigor/26.0.0.621/command-line-tools.tar`
  - SHA-256：`83888fb65cb80d40f07af0bd27d76cae005551265a3b0cd437b8a4f0c93d13cc`
  - 解压后包含 `hvigor/bin/hvigorw.js`（用本机 Node 运行）与 `ohpm`。
- Node 22+；Git Bash（Windows）或 bash。

### 2. 构建命令

```bash
export OHOS_SDK_ROOT=/path/to/ohos-sdk        # 内部包含 26.0.0/
export OHOS_CLT_ROOT=/path/to/command-line-tools
bash harmony/scripts/build-hap.sh
# 产物：<OUT_DIR 或 stage>/Shiyun-1.4.45-OpenHarmony-arm64-x86_64-unsigned.hap（脚本只输出未签名 HAP，签名用 hap-sign-tool 另做）
```

说明：

- `hvigor 6.26` 会拒绝包含中文的项目路径（本仓库路径含中文），`build-hap.sh` 会自动把工程复制到 `/tmp/shiyun-harmony-build`（可用 `STAGE_DIR` 改到其他 ASCII 路径）再构建。
- 也可用 DevEco Studio 直接打开 `harmony/` 目录，配置华为 HarmonyOS SDK 与个人签名后运行；此时需把 `build-profile.json5` 的 `runtimeOS`/SDK 版本改回华为 HarmonyOS SDK 对应的配置，并把 `module.json5` 的 `deviceTypes` 换回 `phone`（华为 SDK 使用 `phone`，OpenHarmony SDK 使用 `default`）。
- 原生库的来源与重新编译命令见 [spike/engine/README.md](spike/engine/README.md)。
- 签名：`dist/` 中 signed HAP 由 `hap-sign-tool.jar` + OpenHarmony 公共调试材料生成；只用于验证与 OpenHarmony 设备/模拟器，零售鸿蒙真机请用自己的华为证书重新签名。

### 3. 版本与包名

- `bundleName`：`com.kissmeml.shiyun`（与 Android 正式包名一致）
- `versionName`：`1.4.45`，`versionCode`：`1000045`（位于 `AppScope/app.json5`）
- 发版时除现有三端版本号外，还需要同步更新 `harmony/AppScope/app.json5`。

## 验证记录（2026-12-25）

- hvigor `assembleHap`：**BUILD SUCCESSFUL**（CompileArkTS 约 11s，整体约 18s）。
- HAP 签名：`hap-sign-tool` `sign-app` 成功，`verify-app` 通过。
- HAP 内含 4 个原生库（TurboDL 引擎 + 引擎 NAPI + Go 核心 + Go NAPI）、CA 证书与 `modules.abc` 已检查。
- MatePad Pro 13 模拟器（2880×1920）：安装启动成功；宽屏显示左侧竖向导航栏（解析 / 网盘 / 下载 / 设置）；设置页为左分类 + 右内容双栏；账号管理为左已保存账号 + 右网页登录双栏；账号管理仅显示平台选择与「打开网页登录」入口（无 Cookie 粘贴 / 账号密码 / 短信验证码表单）；夸克网页登录页在 ArkWeb 中正常渲染（含扫码/手机/微信登录）；未登录页点「提取并保存」调用 `verifyLoginCookie` 并给出校验失败提示。
- Cookie 加密存储：保存测试 Cookie 后，hilog 显示 Asset 服务创建密钥并执行 `AssetService::add`；强杀应用重启后账号仍能从资产库加载显示，说明 preferences 中不含明文凭证。
- 下载增强（MatePad Pro 13 模拟器）：设置中改限速为 512 KB/s 后重启仍保持；解析公开 39.2 MB 直链并下载，中途强杀应用重启后任务自动恢复并从 checkpoint 续传（3.5 MB → 8.9 MB → 继续下载至 13.6 MB）；暂停后强杀重启仍恢复为暂停状态；多选全选并批量删除任务生效；重复下载同一文件会被拦截。
- 下载设置与任务持久化：任务列表、状态和进度写入 preferences；速度限制、并发、连接数与重试次数重启后沿用。
- 解析页收藏与历史（MatePad Pro 13 模拟器）：解析直链后自动出现「最近解析 · 1」并记录时间/链接/删除；点「收藏」后收藏夹计数变为 1、标题自动取解析到的文件名 `ls-lR.gz`；设为快捷方式后出现横向快捷卡片，点击卡片可回填并重新解析；强杀应用重启后收藏、快捷方式与历史均保留。
- 剪贴板建议（MatePad Pro 13 模拟器）：在输入框全选复制直链后点原生「粘贴」，系统授权读取剪贴板并出现「检测到下载链接 / 是否粘贴到解析框并开始解析？」建议卡；点「粘贴并解析」自动回填、解析并写入历史。
- 扫码（MatePad Pro 13 模拟器）：点「扫码」弹出相机权限说明并可授予；进入全屏扫描页，确认本地 `scan.html` 加载、jsQR 识别循环运行、提示「将二维码放入框内，自动识别」且「关闭」可返回；模拟器无相机画面，真机实扫待回归。
- 备份与日志（MatePad Pro 13 模拟器）：设置页「备份与日志」可展开日志、查看启动/下载/备份事件；带密码导出备份生成 `shiyun-backup-*.json`，文件内容为 KDF 参数 + 随机 salt/IV + 密文，不含明文密码或账号字段；用错误密码导入提示「解密失败：密码错误或备份文件损坏」并记录日志，正确密码导入成功恢复并写入日志。
- 日志记录覆盖：应用启动、TurboDL 引擎初始化与任务恢复、下载开始/暂停/继续/重试/移除/状态流转与失败原因、解析成功/失败、剪贴板读取、备份导出/导入、设置更新。
- 同平台多账号（MatePad Pro 13 模拟器）：通过备份导入 2 个夸克账号 + 1 个百度账号后，网盘页显示「2 / 13 个平台已登录 · 3 个账号」、默认账号带「默认」标记、非默认账号显示「设为默认」；切换默认后右侧浏览立即使用新默认账号重新加载；账号管理页显示每个账号的默认标记/设为默认/重新登录/删除；删除当前默认的夸克小号后，夸克主号自动成为默认账号。
- 下载速度与统计（MatePad Pro 13 模拟器）：设置 512 KB/s 限速后下载 39.2 MB 直链，下载页顶部显示「进行中 1 · 已完成 0」「总速度 536.3 KB/s」，任务行与详情显示「3.4 MB / 39.2 MB · 9% · 536.3 KB/s · 剩余 1:09 · 16 线程」与「速度 536.3 KB/s · 线程 16 · 剩余 1:09」。
- 网络与诊断（MatePad Pro 13 模拟器）：DoH 切换为「阿里 DNS」后生效并显示当前地址；诊断输出应用版本、TurboDL 引擎已就绪、完整 capabilities JSON、任务/总速度、下载设置（含 DoH）以及 `HTTP GET https://mirrors.aliyun.com/ -> 200 (932 ms)`；随后用该 DoH 下载公开直链成功。
- 代理与 GitHub 镜像（MatePad Pro 13 模拟器）：应用代理 `http://127.0.0.1:7890` 后显示「已应用下载代理」；应用镜像 `https://gh.example.com/` 后解析 GitHub Release 链接，任务详情显示实际下载地址 `https://gh.example.com/https://github.com/KissMeml/Shiyun/releases/download/v1.0.0/demo.bin`，确认前缀正确拼接。
- 左滑与删除确认（MatePad Pro 13 模拟器）：下载任务卡片左滑露出「重试 / 删除」按钮；点删除弹出「删除下载任务 / 确定删除「demo.bin」吗？」确认框，确认后任务数与列表清空为 0 / 0。
- 诊断历史与开发菜单（MatePad Pro 13 模拟器）：连续诊断两次显示「诊断历史 · 2」，展开后显示时间、目标地址、`HTTP GET` 摘要及复制/删除；开发菜单显示「账号 0 · 收藏 0 · 解析历史 0 / 下载任务 0 · 诊断历史 2 · 运行日志 3」；点「清空诊断历史」确认后统计中的诊断历史变为 0、运行日志计数增加。
- 更新检查（MatePad Pro 13 模拟器）：应用启动后自动检查并弹出「发现新版本 v1.5.2」及 Release 说明（当时 v1.4.27）；设置页手动检查同样识别 v1.5.2，因该 Release 暂无 HAP 资产，显示提示并提供「打开发布页」。
- 深链（MatePad Pro 13 模拟器）：通过 `aa start -A ohos.want.action.viewData -U 'yung://resolve?url=...'` 冷/热启动，自动填入链接并解析出直链结果、写入最近解析历史。
- 并发任务诊断（MatePad Pro 13 模拟器）：对 250 KB 测试地址运行 1/2/3 并行，输出「1 并行：完成 1/1，耗时 0.64s，合计 392.1 KB/s」「2 并行：完成 2/2，耗时 0.41s，合计 1.2 MB/s」「3 并行：完成 3/3，耗时 0.43s，合计 1.7 MB/s」，并写入诊断历史。
- 官方图标与中文名称（MatePad Pro 13 模拟器）：网盘页平台列表显示夸克网盘、UC 网盘、百度网盘、123 云盘、115 网盘、中国移动云盘、迅雷云盘、阿里云盘、天翼云盘、腾讯微云、联通沃盘、城通网盘、PikPak 官方 Logo 与中文名；账号管理平台选择改为带图标的胶囊，解析/下载/网页登录/设置同步使用 Logo。
- 相册扫码入口（MatePad Pro 13 模拟器）：扫描页右上角显示「从相册选择」，点击后打开系统照片选择器（所有图片/所有相册/拍照），取消后回到扫描页并恢复相机扫描；模拟器相册为空，实际选图识别与失败提示需真机或带图片的相册回归。
- 深色模式检查（MatePad Pro 13 模拟器）：系统切换深色后，解析页、网盘页、设置页均自动跟随系统 `sys.color.*` 语义色；卡片、输入框、侧边导航选中态、平台官方 Logo、空状态引导卡与标签对比度正常，无白底残留；同时移除账号管理页 Pad 双栏中重复的「账号管理」标题。
- 下载页与账号页深色细节（MatePad Pro 13 模拟器）：深色下下载空状态与右侧详情空状态改为带图标容器/提示标签的卡片，任务卡选中边框、完成绿色状态、导出/移除按钮与账号默认徽标、设为默认/重新登录/删除按钮对比度正常；卡片点击补充 `clickEffect` 轻量缩放反馈（任务卡、平台胶囊、设置分类、收藏/历史条目）。
- 视觉与动效打磨（MatePad Pro 13 模拟器）：解析页空状态改为带图标与「20+ 平台 / TurboDL 引擎 / 本地优先」标签的引导卡，卡片阴影与结果图标容器生效；输入框聚焦描边、加载态、展开/收起与页面切换过渡已启用，整体观感不再是最初的纯功能骨架。
- 手动添加与重命名（MatePad Pro 13 模拟器）：下载页空状态与右下角悬浮按钮均可打开「添加下载任务」弹窗；输入 `https://mirrors.aliyun.com/ubuntu/dists/noble/Release` 后占位符提示「留空自动命名：Release」，提交后任务以 `Release` 完成并保存到应用下载目录；填写 `custom-name.txt` 时按自定义文件名保存；已完成任务详情点「重命名」预填当前名称，修改保存后任务卡、详情与文件路径同步更新，强制停止重启后任务与改名结果仍保留。
- 应用内预览（MatePad Pro 13 模拟器）：解析直链 `gpl-3.0.txt` 点眼睛按钮打开文本预览，显示「文件较大，仅显示前 512 KB 内容」与等宽正文；拉取百度 Logo `result.png` 打开图片预览黑底缩放显示；`sample-3s.mp3` 打开音频预览并播放到 0:03 结束；`flower.mp4` 打开视频预览自动播放到 0:05，可暂停/重播，播放进度与暂停按钮状态正确；下载 `Release` 为 `Release.txt` 后在已完成任务详情点「预览」直接读取本地文件展示文本内容。`sample-5s.mp4` 在模拟器只有声音无画面（真机待回归）；HLS/m3u8 直链已于 1.4.30 在手机模拟器验证（见下条）。
- 网盘分享 / 移动 / 上传（stage51，MatePad Pro 13 模拟器）：网盘浏览页工具栏新增「上传文件」，多选模式新增「分享 / 移动 / 重命名 / 删除」；`DriveShareView` 按平台切换提取码模式（夸克/UC/123 可选、百度必填、迅雷自动、115/移动云盘由服务端返回）与有效期选项，生成链接与提取码后可整段复制；`DriveMoveView` 逐级浏览目标目录后「移动到此处」；`DriveUploadView` 通过 `DocumentViewPicker` 最多选 5 个文件，复制到应用缓存后逐个上传并显示进度，可取消；Go 桥新增 `CreateShareLink` / `MoveDriveItems` / `UploadLocalFile`（`mobilebridge/share_extra.go`、`drive_extra.go` 追加、`internal/parser/c139_sign_export.go` 仅导出既有签名函数）。模拟器未登录真实网盘账号，三个弹窗的完整网络链路需在真机登录后回归；`shiyun-mygo` `go test ./...` 全部通过。
- HLS 视频与直播控制条（1.4.30 / stage70，独立 Mate 90 Pro 手机模拟器，本机 `python -m http.server` + `hdc rport tcp:8765 tcp:8765` 提供测试流）：
  - VOD HLS（`vod.m3u8`）：打开预览自动播放，进度 0:05/0:05，显示当前时间/总时长/可拖动进度条，播完显示重播图标；VOD 回归通过。
  - 直播 HLS（`live.m3u8`，无 `#EXT-X-ENDLIST`，轮询刷新）：画面播放正常，底部显示琥珀色「直播」标签，进度条与总时长隐藏/禁用；点击画面显隐控制条；点中央按钮暂停（图标切为播放、控制条保持可见 ≥10 秒），再点继续播放并在约 3–5 秒后自动隐藏控制条；整个过程无白色缓冲圈常驻。
  - 修复的问题：① 直播流反复发 `BUFFERING_START` 不发 `BUFFERING_END`，原逻辑会让缓冲圈常驻并挡住中央按钮——直播态改为忽略缓冲事件，加载态交给 loading/playing；② 模拟器上直播 `pause()/play()` Promise 与 `paused` 状态不回调或延迟数秒——暂停/恢复先乐观更新 UI 并在 Promise 回调时校正，出错回滚。
  - 模拟器现象（非应用逻辑）：`snapshot_display` 截图比界面滞后约 3–5 秒；静态测试播放列表播完后 AVPlayer 仍处于 playing 状态并停在最后一帧。
- 1.4.28–1.4.30 其他增量（stage70 手机模拟器已确认界面）：解析结果目录内「搜索当前目录」输入框与「收藏分享」按钮、预览页顶部「返回」；下载页新增「全部暂停 / 全部开始」、已完成任务详情「打开」（调起系统应用打开）与「预览」（应用内 `PreviewView` 读取沙盒文件）、删除弹窗「仅删除记录 / 删除记录和本地文件」。
- 预览页系统返回键（1.4.31 / stage71，手机模拟器）：新增 `common/BackDispatcher.ets`，`PreviewView` 显示期间注册处理器，`Index.onBackPress` 与根路由两个 `NavDestination.onBackPressed` 先交给分发器。实测：解析结果打开 `flower.mp4` 预览后按系统 Back 关闭预览并停留在解析页（不再退出到桌面）；视频全屏时第一次 Back 退出全屏且保留预览，第二次 Back 才关闭预览；没有预览等拦截层时 Back 仍按系统默认退出到桌面（行为不变）。解析页、网盘浏览页、下载页三处 `PreviewView` 共用同一拦截逻辑，本地预览（下载详情「预览」）按 Back 同样回到下载详情。
- 下载端到端验证（1.4.31 / stage71，手机模拟器，公网直链 `https://mirrors.aliyun.com/ubuntu/dists/noble/Release`）：解析后点「下载」，下载页显示「1 / 1 个任务 · 已完成 1」、`249.0 KB / 249.0 KB · 100%`、绿色「已完成」与「导出」；点任务进入详情显示路径 `/data/storage/el2/base/haps/entry/files/downloads/Release`；「打开」调起系统打开方式（模拟器无匹配应用，系统弹「暂无可用打开方式」）；「重命名」为 `Release.txt` 后出现「预览」按钮，点击在应用内展示 Ubuntu Release 文本内容，按系统 Back 回到详情；「移除」弹窗选择「删除记录和本地文件」后任务被移除、详情回到空状态。
- 下载直链弹窗（1.4.32 / stage72，手机模拟器）：解析结果行点「下载」不再直接入队，先弹出下载直链弹窗（`view/DownloadLinkView.ets` + `common/DirectLinkExport.ets`，对应 Android `DownloadLinkDialog` / `DirectLinkExport.kt`）：显示解析得到的直链、可编辑「保存文件名（下载前可修改）」，提供「复制链接 / curl / aria2」按钮（按 Android 规则拼带请求头、转义与排序的命令，`headers` 含 Go 直链默认的 `User-Agent: Shiyun/3.0.0`）、「关闭 / 开始下载」。实测（`http://127.0.0.1:8765/flower.mp4`）：弹窗显示直链与提示，复制链接/curl/aria2 分别提示「下载链接已复制 / 已复制含请求头的 curl 命令 / 已复制含请求头的 aria2 命令」，关闭弹窗后在粘贴建议卡中验证剪贴板内容为 `aria2c -x 16 -s 16 -o "flower.mp4" --header="User-Agent: Shiyun/3.0.0" "http://127.0.0.1:8765/flower.mp4"`；按系统 Back 关闭弹窗停留在解析页。公网直链 `https://mirrors.aliyun.com/ubuntu/dists/noble/Release` 在弹窗内改名为 `Release-dialog.txt` 点「开始下载」，下载页显示 `Release-dialog.txt` 已完成 249.0 KB / 100%；预览页内的下载按钮同样先关闭预览再打开该直链弹窗。未实现「推到电脑」（鸿蒙端无 PC 中继客户端，Android 对应 `PcRelayClient`）。
- 解析页多链接候选与结果多选批量下载（1.4.33 / stage73，手机模拟器）：
  - 多链接候选：`LinkDetector.extractMultiLineLinkCandidates` 对应 Android 同名函数（多行时优先逐行识别分享/直链，否则正则提取 URL 去重）；粘贴建议卡确认或输入框内容变化时检测，>1 条时在输入框下方显示「检测到 N 条链接，点击切换：」与可横向滚动的候选胶囊（`1. 链接前 28 字…`），点胶囊切换输入框内容并自动提取提取码，选中项品牌色描边；「收起」折叠候选。实测输入两条 URL（`http://127.0.0.1:8765/flower.mp4 https://mirrors.aliyun.com/ubuntu/dists/noble/Release`）出现 2 个候选，点第 2 个后输入框替换为该链接并高亮，点「收起」列表折叠；粘贴建议卡确认路径复用同一逻辑并弹出「检测到 N 条链接，已提取第 1 条，可在下方切换」。
  - 结果多选批量下载：结果标题栏新增「多选」，长按结果行直接进入多选并选中该行；多选态标题显示「已选 N 项 / 全选（取消全选）/ 取消」，隐藏搜索框、面包屑与行内操作按钮，行首显示勾选框、选中行品牌色描边，底部操作栏「下载所选 (N) / 取消」；`BatchDownloader` 先递归展开所选文件夹（深度上限 12，保持「文件夹/子目录/文件」相对路径，`DownloadService.start` 支持 relativeDir 并自动建目录）再逐个取直链入队，进度浮层显示「批量处理中」与「正在收集文件… / 正在获取下载链接 i/n」，可「中断」（已入队任务保留），结束按成功/失败汇总 toast（含首个失败原因），有成功项时自动切到下载页，系统 Back 在多选态先退出多选、批量处理中拦截返回，结束后自动退出多选。实测公网直链 `https://mirrors.aliyun.com/ubuntu/dists/noble/Release`：「多选」→「全选」显示「已选 1 项」、行高亮、底部「下载所选 (1)」可点 → toast「已加入 1 个下载任务」并切到下载页显示 `Release` 已完成 249.0 KB / 100%；「多选」后点行可切换勾选；长按结果行进入多选并预选该行；系统 Back 退出多选停留在解析页。文件夹递归展开与多文件/失败汇总因模拟器无真实网盘分享链接未实测。
  - 顺带修正：`SettingsView` 的 `APP_VERSION` 与 `UpdateChecker` 的 `CURRENT_VERSION` 之前停在 `1.4.27`，已同步为 `1.4.33`，设置页「版本与更新」显示 v1.4.33。
- 设置页窄屏精简与网盘登录/浏览直达（1.4.34 / stage74，手机模拟器）：
  - 设置页（`SettingsView`）：窄屏不再把 10 张卡片一次性堆进一个 `List`，改为顶部横向可滚动分类胶囊（语言与更新 / 下载 / 备份与日志 / 网络与诊断 / 解析能力 / 开发菜单 / 关于，复用 `section` 与 `selectedSection()`，与宽屏左侧分类一致），下方只渲染当前分类内容；窄屏与宽屏标题统一由 `sectionTitle()` 生成。实测设置页初始只显示「语言与更新」两张卡片与 v1.4.34，点「下载」胶囊切到「下载设置」卡片，分类选中态品牌色描边。
  - 网盘页（`DriveView` / `AccountsView` / `Index`）：无账号时窄屏直接展示平台登录列表，整行点击即用 `initialPlatform` 打开 `AccountsView`，`aboutToAppear` 直接进入该平台 `WebLoginView`（路由标题「夸克网盘 登录」），不再出现「选择平台」与「添加账号并打开网页登录」二次选择；网页登录成功后 `onLoginDone` 自动 pop 回网盘页，取消也直接返回网盘页。实测点「夸克网盘」行直达网页登录页，点「返回」回到网盘登录列表。有账号时窄屏网盘页直接内嵌默认账号的 `DriveBrowserView`（顶部横向账号切换胶囊 + 「管理」进账号管理，切换胶囊会 `setActive` 并刷新浏览），不再先停在账号卡片列表；宽屏仍保留左侧账号列表 + 右侧浏览双栏。`DriveBrowserView` 内有账号的路径因模拟器无真实网盘凭证未实测。
- 网页登录桌面版修复（1.4.35 / stage75，手机模拟器）：
  - 根因：`WebLoginView` 之前用 ArkWeb 默认移动 UA，夸克等平台返回的是移动端推广落地页（「夸克网盘 全新网盘体验 / 立即下载」），不是 PC 网页登录页；且缺少桌面视口缩放、新窗口（`target=_blank`）承载和加载失败提示。
  - 修复：`common/WebLoginConfig.ets` 为 15 个平台补齐与 Android `*LoginScreen` / iOS `LoginConfig.swift` 对齐的桌面 UA 与注入脚本（夸克 `QuarkPC/6.0.8.649`、UC Chrome120、百度 Chrome124、115/123 Chrome127、阿里/天翼/沃盘/哔哩哔哩/小红书/PikPak Chrome131、迅雷移动 Safari UA + 自动点登录入口脚本、小红书 1280 视口脚本）；`view/WebLoginView.ets` 增加 `setCustomUserAgent`、`zoomAccess` / `overviewModeAccess` / `metaViewport` / `mixedMode` / `multiWindowAccess`、加载中与失败重试覆盖层、`onWindowNew` 弹窗 Web 覆盖层（系统 Back 先关弹窗）、`onLoadIntercept` 拦截 `weixin://` 等外部 scheme。主 Web 的 `src` 直接设为登录页地址，`onControllerAttached` 只设 UA——此前在 `onControllerAttached` 里 `loadUrl` 会被初始 `src: 'about:blank'` 中止（hilog `ERR_ABORTED`）导致白屏。
  - 实测：点「夸克网盘」后加载出 PC 网页登录页（右侧「请使用夸克网盘APP扫码登录 / 手机登录 / 微信登录」，点「手机登录」切到手机号 + 短信验证码表单）；返回后点「百度网盘」加载出桌面版首页，点「去登录」弹出百度网盘账号登录框（扫码/账号登录、手机号/密码输入框）。
- 网盘浏览页重构与开屏动画（1.4.36 / stage76，手机模拟器）：
  - 开屏动画：新增 `view/SplashOverlay.ets`，对齐 Android `ShiyunSplash` / iOS `SplashView`——品牌图标按 2×2 切成四块（剪裁 + 负偏移），从四角旋转（[-28,28,24,-24]°）、缩放（0.58→1）、平移（62vp）错峰滑入拼合，约 1.48 秒叠盖完整图标遮缝、1.94 秒淡出、2.26 秒回调移除遮罩；`Index` 用 `Stack` 叠在 `Navigation` 之上（`showSplash`），自动更新检查在开屏（及首次引导）结束后才触发；背景复用 `start_window_background`。实测冷启动连拍：四块分离旋转 → 拼合 → 完整图标 → 淡出进入解析页。
  - 网盘浏览页（`view/DriveBrowserView.ets`）：对齐 Android `CloudDriveScreen`——顶部标题（当前目录名）+ 计数（`共 N 项` / 搜索时 `匹配 N / M 项`），搜索改为当前目录本地过滤（`displayItems()`，不再额外请求服务端），工具栏「刷新 / 搜索切换（展开搜索框）/ 排序菜单（按名称、按大小）/ `+` 菜单（新建文件夹、上传文件、多选文件、刷新）」；面包屑改为可点击胶囊（`上一级` + 平台 › 各级目录，点击 `goToLevel` 直接回退）；加载中 / 失败（含重试与上一级）/ 空目录（区分无匹配与空目录，按层级给提示）改为居中状态页；长按行进入多选，底部改为紧凑操作栏（下载 / 分享 / 移动 / 重命名 / 删除，按选中状态启用与着色）。
  - 实测：通过应用自身「设置 → 备份与日志 → 导入备份」注入一条测试夸克账号（AES-256-GCM 备份由脚本生成）后，网盘标签直接内嵌新的 `DriveBrowserView`：显示「夸克网盘 / 共 0 项」、刷新/搜索/名称/`+` 工具栏、面包屑胶囊、居中错误态（`夸克目录加载失败 (code=31001 require login [guest])`）与「重试」；`+` 菜单四项正常弹出，点「多选文件」进入选择态显示「取消 / 已选 0 项 / 全选(禁用)」与底部五项操作栏，点搜索图标展开「搜索当前目录文件」输入框。测试后卸载重装清除了注入账号。真实账号下的文件列表、全选、多选批量操作与新建/上传/移动/分享因无真实凭证仅验证了代码与失败/空态，未实测；Android 的下拉刷新与滚动到顶部未移植。
- 下载详情实时速度曲线（1.4.46 / stage89–90，手机模拟器）：
  - 对齐 Android 下载详情：`DownloadTask` 新增 `speedHistory: number[]`，`DownloadService.updateSpeed` 每秒把平滑后的速度追加进去（`concat([speed]).slice(-30)` 整体替换数组，`@ObjectLink` 才能感知变化），任务暂停/完成/移出时清空；`DownloadsView` 的 `DownloadTaskDetail` 新增 `speedChart()` 用 `Row` + `ForEach` 柱条画最近 30 秒速度曲线（无 Canvas），柱高按窗口峰值归一化到 36vp，标题显示「速度曲线 · 最近 N 秒（峰值 …）」；仅下载中/排队中且已有 ≥2 个采样时显示。
  - 修复：峰值取最大值从 `0` 起算，全零采样时显示「峰值 0 B/s」而不再误显示 `1 B/s`。
  - 实测：手机模拟器把速度限制设为 512 KB/s，下载 `speed.cloudflare.com/__down?bytes=41943040`（40 MB，1 线程），详情页柱条每秒增长、标题秒数与峰值随之刷新（3 秒时 429.5 KB/s → 23 秒时峰值 525.8 KB/s），约 75 秒完成后曲线自动隐藏并显示「已完成 40.0 MB / 40.0 MB · 100%」。期间 GitHub 直链在模拟器失败（`Network retry limit`），换 Cloudflare 确认是模拟器到 GitHub 的网络问题而非代码；限速、暂停隐藏/继续重画均正常。
- 下载速度显示平滑与速度日志（1.4.45 / stage88，手机模拟器）：
  - 现象：用户反馈下载速度「总觉得不稳定」。用临时 hilog 采样（每 250ms 打印下载字节/线程数）在模拟器复现并对比：32 线程下载 GitHub 69 MB 直链，第一次跑到 43.7 MB 后 32 条连接同时静默 17.3 秒（CDN 限流/挂住），随后恢复并完成；同链接 8 线程两次稳定在 12–20 MB/s（4 秒完成）无停顿；32 线程第二次也顺利（8–40 MB/s 瞬时波动）。结论：卡顿来自对端 CDN 按连接突发限流（与线程数相关，线程越多越容易触发），不是引擎算错；但界面每 250ms 用瞬时差分做 EMA，分片一阵一阵返回时读数会剧烈跳动，放大了「不稳定」的观感。
  - 修复：`DownloadService.updateSpeed` 改为约 1 秒窗口均速（`speedBytes`/`speedAt`），再做一次 0.45/0.55 平滑，速度文字每秒更新一次（进度条仍 250ms 刷新）；速度归零分支保留。每 2 秒往 `AppLog` 写一条 `download speed <速度> active=<线程> bytes=<已下>/<总大小> (<文件名>)`，设置 → 备份与日志 → 运行日志/导出日志即可回看速度曲线，真机排查不用再抓 hilog。
  - 实测：1.4.45 重装，运行日志出现 `speed 0 B/s active=1 bytes=0/0`（等待建连）→ `speed 18.6 MB/s active=32 bytes=35856616/69109976` → `running -> completed`；本机首连 github.com 偶发卡 ~25 秒属模拟器网络/对端建连问题，非代码缺陷。
- 下载页任务卡不跳动 + 网页登录加载加固（1.4.44 / stage86，手机模拟器）：
  - 下载页「图标和进度条一起跳」：根因是 `DownloadsView` 的 `ForEach` key（`taskKey`）拼进了 `downloadedBytes|totalBytes|speedKb|activeRequests`，`DownloadService` 每 250ms 轮询都会生成新 key → 任务卡被销毁重建 → 卡片的入场 `.transition`（`translate y:10` + 透明度）与 `.animation(180)` 被反复重放，表现为图标和进度条一起上下弹跳。修复：`DownloadTask` 加 `@Observed`，`DownloadService` 给 UI 的列表只做数组浅拷贝（`uiSnapshot()`，保持对象身份），`Index` 用 `tasks: $tasks` `@Link` 传入；`DownloadsView` 拆出 `DownloadTaskCard` / `DownloadTaskDetail` 两个子组件用 `@ObjectLink` 订阅，字段原地更新只重绘数值；`taskKey` 只含结构性字段（`id|status|selected|highlighted|selectMode`）；去掉卡片级 `.transition` / `.animation`，只保留状态文字的颜色过渡。
  - 网页登录页（`WebLoginView`）加载失败：主帧 `ERR_ABORTED(-3)`（重定向/新导航取消旧请求）不再当作失败显示；DNS/连接/超时等瞬时错误自动重试 2 次（1.2s / 2.4s 退避，状态条显示「网络异常，正在自动重试（n/2）…」）；错误文案中文化并给出排查提示（`-105` 域名解析失败提示检查网络/关闭私人 DNS 或代理，连接类提示切换 Wi-Fi/移动数据，超时提示检查网络）同时附上原始错误信息；`onPageEnd` 成功加载后清零重试计数并恢复默认状态。
  - 踩坑：曾尝试在 `aboutToAppear` 调用 `webview.WebviewController.setHttpDns(SecureDnsMode.AUTO, 'https://dns.alidns.com/dns-query')` 给 ArkWeb 兜底 DoH，结果在手机模拟器上打开登录页即 SIGTRAP 闪退（faultlog `cppcrash-...`，栈在 `libarkweb_engine.so`，hilog：`Mojo has not been initialized in this process. You must call mojo::core::Init() as an embedder.`）。已彻底移除该调用并在代码中留下警告注释，**不要再用 `setHttpDns`**。
  - 实测：1.4.44 重装后打开夸克网页登录，PC 扫码登录页正常加载、无 cppcrash；下载页 Git 直链任务从「排队中 → 下载中 → 已完成」全程卡片不重建，图标位置稳定、进度条连续推进。用户真机「登录页加载失败」的具体网络原因模拟器未能复现（模拟器冷启动后 DNS 曾报 `ERR_NAME_NOT_RESOLVED(-105)`，重启后恢复），已由上述容错逻辑覆盖。
- 下载引擎 512 线程真正生效 + TurboDL 复刻进仓（1.4.43 / stage85，手机模拟器）：
  - 问题：用户视频里选择 512 线程但任务只显示「线程 32」、速度在 1–4 MB/s 间大幅波动。根因是 `TurboDownloadEngine.init` 调用 `create(engineDir, 4, 32, 16 MiB)`，把引擎全局 `max_total_connections` 写死为 32——单任务 `connections=512` 传到引擎也会被全局上限截到 32；同时窗口 4 MiB、缓冲 16 MiB、无默认 UA/无 `skipFinalHash`/HTTP 版本未设置，均落后于安卓原生引擎预览（`NativePreview`：`maxConnections=512`、64 MiB 缓冲、16 MiB 窗口、Chrome 125 桌面 UA、多连接 HTTP/1.1）。
  - 复刻：将 TurboDL 源码（含 `native/engine`、`turbodl-native`、`turbodl-core`，排除 `.git`/构建产物）复制到 `harmony/third_party/TurboDL/`，保留 MIT `LICENSE` 与两处 OHOS NDK 15 补丁（`std::make_unique_for_overwrite` → `std::make_unique`），说明见 `third_party/README.md`；后续引擎能力缺口可直接改本副本重编。
  - 修复：`create(engineDir, 16, 512, 64 * 1024 * 1024)`；`buildOptions` 对齐安卓——`windowBytes=16 MiB`、`autoConcurrency=connections>=8`、`skipFinalHash=true`、`httpVersion=connections>1 ? 1 : 0`、`cooldownGroup=host`；未带 `User-Agent` 的请求头统一补桌面 Chrome 125 UA。
  - 实测（Mate 90 Pro 手机模拟器，选 512 线程，GitHub Release 20 MB 直链）：任务详情出现「线程 194」「线程 188」「线程 124」等 >32 的活动连接，起步 6.7 MB/s，证明全局连接上限修复生效；高并发下自适应并发会主动下调线程数（引擎 `AdaptiveSlots` 行为，与安卓一致），且模拟器 + GitHub CDN 在大并发时出现限流/重试上限（16.0/19.8 MB 报 `Network retry limit reached; saved bytes retained`，重试后可继续）。测试任务已全部清理；UC 3 GB 实测需真实 UC Cookie，未在模拟器验证。注意安卓正式版仍用 Kotlin `TurboDL-core` 引擎，只有安卓原生预览用本 C++ 引擎。
- 悬浮 Dock 底栏与子页常驻（1.4.42 / stage84，手机模拟器）：
  - 问题：窄屏底部 Tab 栏用系统 `BottomTabBarStyle` 画在 `Tabs` 内，而网盘浏览 / 账号管理 / 网页登录是 `NavPathStack` 压栈的全屏 `NavDestination`，压在 Tabs 之上把底部栏盖住，用户在这些界面看不到底栏也无法切 Tab。
  - 修复：窄屏 `Tabs` 隐藏内置底栏（`.barHeight(0)`），在 `Navigation` 外、外层 `Column` 底部新增悬浮 Dock（`dockBar()` / `dockItem()`）：92% 宽圆角胶囊（`comp_background_list_card` + 描边 + 阴影），四项「解析 / 网盘 / 下载 / 设置」图标 + 文字，选中项品牌色 + 高亮胶囊 + 轻微放大；`Navigation` 占 `layoutWeight(1)`，压栈子页只占 Dock 上方内容区，因此**所有页面**底栏都常驻可见。点 Dock 项先 `rootStack.clear()` 回到主标签页再切换（`tabsController.changeIndex`）。宽屏仍用左侧竖向导航栏不变。
  - 实测：首次进入解析页见悬浮 Dock；点「网盘」切到网盘页；点「登录」进入压栈的夸克网页登录页（内容区结束于 Dock 之上），此时点 Dock「解析」直接清栈回到解析页；Dock 选中态、圆角与文字正常。
- 网盘列表与下载线程全量对齐安卓（1.4.41 / stage82，手机模拟器）：
  - 网盘页：窄屏不再在登录后把整页替换成内嵌浏览，改为与安卓一致的网盘列表——始终显示总览卡（「N / 13 个平台已登录 · K 个账号」+ 管理账号）、「隐藏未登录网盘」开关（持久化 `PreferenceKeys.DRIVE_HIDE_UNLOGGED`，无已登录账号且开启时显示空态卡与「显示全部网盘」）、「已登录 / 待登录」（无账号时「全部网盘」）分组，已登录账号可点「浏览」或整卡进入全页浏览；宽屏保持左列表 + 右浏览双栏。
  - 全页浏览新增 `DriveBrowserPage` + `DriveAccountStrip`（对齐安卓 `CloudAccountSwitcherStrip`）：同平台账号数 > 1 时顶部显示账号胶囊（点选 `setActive` 并同步刷新网盘列表默认标记与浏览页）、`＋ 添加账号`（带平台直达登录页）与 `管理`；单账号时隐藏切换条。`Index` 的 `browser` 路由改用 `DriveBrowserPage`，账号变更通过 `onChanged` 回传 `accountVersion`。
  - 下载设置：`CONNECTION_CHOICES` 改为 `[1,2,4,8,16,32,64,128,192,256,512]`（NAPI 把 `connections` 原样传给 TurboDL 引擎，引擎上限 512 可用），默认 32 线程；`MAX_ACTIVE_CHOICES` `[1,2,3,5,8]` 默认 1，`RETRY_CHOICES` `[0,1,2,3,5,8,10]` 默认 3；旧存档值按最近合法选项归一（`closestInt`）；`BackupService` 回退默认值同步。
  - 设置项改为「最大下载线程数 / Max download threads」，描述按安卓 `ThreadCountAdvice.describe` 分级（<64 普通、≥64 提醒、≥128 严重，提醒/严重时文字用 warning 色）。
  - 实测（手机模拟器，经加密备份注入 2 个夸克 + 1 个 UC 测试账号，测完卸载重装并删除测试备份）：网盘页登录后仍显示「已登录」3 个账号与「待登录」百度/123 等；点「浏览」或点默认账号卡进入全页浏览，夸克浏览页顶部出现 夸克甲 / 夸克乙 / ＋添加账号 / 管理，点夸克乙后返回列表默认标记移到夸克乙；UC（单账号）浏览页不显示切换条；「隐藏未登录网盘」开关生效且可恢复。设置 → 下载显示最大下载线程数默认 32、选项含 512，选 512 后提示切换为严重级文案且日志记录 `connections=512`。
- 引导页全量巡检与切换语言即时刷新（1.4.40 / stage80，手机模拟器）：
  - 引导页巡检（1.4.39 基础上逐项实测）：`跳过导览`（1/6 → 5/6）、五页「下一步」、页 5↔6 的「上一步」（6/6 → 5/6）、页面左右拖动翻页（`uitest drag` 4→5→4，`uitest swipe` 速度过快 Swiper 不响应属测试工具特性）、相机/通知系统授权后徽标刷新、存储「无需授权」、「开始使用」完成引导并弹出更新弹窗（v1.5.2 / 当前 v1.4.40）、「稍后」关闭、GitHub 仓库卡片调起系统浏览器，均正常。翻页后底部按钮区域与内容不再重叠；页 3/4 较长正文在 `Scroll` 内可滚动查看。
  - 顺带发现并修复：设置页切换「English / 简体中文」后当前页面文案不刷新（仍显示中文，需切分类或重启才变），底部 Tab 标题与顶部「N / 6」类胶囊也不变。根因是 `L10n` 为静态字段、`Tabs`/`tabBar`/`@Builder` 参数按值缓存，`lang` 状态变化不会重建既有节点。修复：`Index.build()` 用 `ForEach([this.lang], …, key => 'nav-'+lang)` 包裹 `Navigation`，切换语言时整棵主界面按新语言重建（`currentIndex` 等状态在 `Index` 上保留）。
  - 实测：设置页点「English」后标题/分类胶囊/卡片/底部 Tab 立即全量变英文，点「简体中文」立即全量回中文；切换后点「网盘」标签页正常显示英文界面（`Drive / Sign in to a cloud drive`），状态无丢失。
- 修复引导页「上一步」点不动（1.4.39 / stage79，手机模拟器）：
  - 根因：`OnboardingView.bottomBar()` 用 `Stack` 把「上一步」Row 和「下一步」Row 叠成两层，后声明的「下一步」Row 宽度 100% 透明覆盖在「上一步」上方拦截了点击；同时 `ButtonStyleMode.TEXTUAL` 自定义内容按钮实际可点高度只有约 16vp。
  - 修复：两个按钮合并到同一个 `Row`（`上一步` + `Blank()` + `下一步`），并给「上一步」设置 `.height(42)` 与左右内边距扩大热区。
  - 实测：1/6 点「下一步」→ 2/6，点「上一步」→ 回到 1/6，计数与圆点指示同步。
- 修复登录网盘后闪退（1.4.38 / stage78，手机模拟器）：
  - 根因：`DriveView.loadQuotas()` 对每个默认账号调用 `fetchQuota` → `ShiyunFetchQuota`（`libshiyun_core.so`）→ `Resolver.FetchQuota`。解析层只实现 `quark` / `baidu` / `pan115`，其余平台（UC、迅雷、123、阿里云、天翼等）返回 `(nil, nil)`，而 `mobilebridge/drive_extra.go` 直接解引用 `quota.UsedBytes`，Go 空指针在 c-shared 导出内变成 SIGSEGV 令整个应用闪退（faultlog 帧 `_cgoexp_..._ShiyunFetchQuota`）。因此登录任意非夸克/百度/115 网盘后一保存账号就崩。
  - 修复：解析层不支持平台改为返回错误 `该平台暂不支持容量查询`；`mobilebridge.FetchQuota` 增加 `quota == nil` 保护；新增 `mobilebridge/drive_extra_test.go` 回归测试（uc / aliyundrive / xunlei / 123 / tianyi / unknown 均必须返回错误）。重新交叉编译 `entry/libs/arm64-v8a/libshiyun_core.so` 与 `entry/libs/x86_64/libshiyun_core.so`。
  - 实测：通过加密备份导入 UC / 迅雷 / 123 / 夸克 4 个默认账号后进入网盘页，页面正常显示「UC 网盘 · UC账号 / 共 0 项 / UC 云盘接口异常 (code=31001 require login [guest])」与诊断账号胶囊，进程存活、无新 faultlog；`go test -count=1 ./mobilebridge/... ./internal/parser/...` 通过。测试备份与注入账号已清理并重装全新 1.4.38。
- 引导页、权限授权页与更新弹窗重做（1.4.37 / stage77，手机模拟器）：
  - 首次启动引导：新增 `view/OnboardingView.ets`（6 页 `Swiper`，对齐 Android `OnboardingScreen` / `OnboardingPermissionPage`）：① 欢迎（品牌图标、`Shiyun · v1.4.37 · 开源免费无广告`、能力胶囊、四项特性、GitHub 仓库卡片）② 多网盘聚合解析（解析演示卡、平台胶囊、三项指标）③ TurboDL 引擎（进度演示卡 + 三项特性）④ 安全本地与开放生态（本地加密、口令加密备份、网页登录多账号、开源；未宣称插件体系）⑤ 用户协议 / 免责声明 / 开源协议三张卡片 + 同意提示 ⑥ 权限准备（相机 `requestPermissionsFromUser`、通知 `requestEnableNotification`、存储与文件无需授权，`PermissionCard` 独立 `@Component` 以 `@Prop` 实时刷新「已授权 / 已开启」徽标，另附跳过影响说明）。顶部「N / 6」+「跳过导览」（1–4 页跳到协议页，第 6 页隐藏「跳过」），底部圆点指示 +「上一步 / 下一步 / 开始使用」。完成后写 `PreferenceKeys.ONBOARDED`，后续启动不再展示。
  - 更新弹窗：新增 `view/UpdateDialog.ets`——`parseReleaseLines` / `inlineCodeToPlain` 把 GitHub Release 正文解析为标题/无序列表/编号/段落（去掉反引号、`**`、markdown 链接），`ReleaseNotesView` 结构化渲染（h1 20vp / h2 17vp / h3 15vp / 正文 15vp 行高 24 / 品牌色圆点列表），`UpdateDialogView` 卡片含头部图标、`v新版本` +「测试版」徽标 +「当前 vX」、「更新内容」限高滚动区（maxHeight 340）、有 HAP 时「下载更新 / 打开发布页」、无 HAP 时说明 +「打开发布页」、底部「稍后 / 忽略本次」。`UpdateChecker.trimNotes` 上限 800→6000 字符。
  - 流程与语义（`Index.ets`）：开屏结束后若未完成引导先展示引导，引导完成或已引导过再触发自动检查；自动检查跳过 `UPDATE_IGNORED` 记录的版本，「稍后」不落盘（下次启动再提醒），「忽略本次」写入 `UPDATE_IGNORED` 并 toast 提示；「下载更新」沿用 GitHub 镜像 + `createResolvedItem` + `downloadService().start` 加入下载列表。设置页手动「检查更新」改用 `ReleaseNotesView` 渲染更新说明（不再截断 8 行原文）。
  - 实测：全新安装 → 开屏淡出进入引导 1/6，逐页「下一步」查看 2–6 页（跳过导览、上一步、圆点与计数同步）；权限页点「授权」弹出系统相机/通知弹窗，允许后卡片即时变为「已授权 / 已开启」；点「开始使用」进入解析页并弹出更新弹窗（v1.5.2 / 当前 v1.4.37，正文结构化渲染，当前 Release 无鸿蒙 HAP 显示「打开发布页」）；「稍后」关闭后重启会再次提醒；「忽略本次」后重启不再自动弹窗；设置页手动检查仍显示结构化说明与 v1.4.37。期间修复两处实现坑：`HitTestMode.Block` 会连同子节点一起拦截导致整页按钮无响应（改为默认）；`@Builder` 按值传参会缓存导致授权徽标不刷新（改为 `@Component` + `@Prop`）。
- 关于 `Destination rejected by ...`：这是 TurboDL 引擎内置的网络策略（SSRF 防护，`fast_http.cpp`/`reactor.cpp` 的 `public_v4` / `sockaddr_allowed`）拒绝回环 `127.0.0.1`、私网（10/8、172.16/12、192.168/16）、链路本地（169.254/16）、CGNAT（100.64/10）与组播/保留地址的预期行为，不是下载路径或应用 bug，Android 端同样受限；因此用 `hdc rport` + `127.0.0.1` 的本地服务无法测试 TurboDL 下载（预览不受影响），下载测试需使用公网直链。无扩展名的已完成文件（如 `Release`）在详情不显示「预览」按钮，重命名带可预览扩展名后才会出现。
- 构建日志中剩余 ArkTS 警告：`promptAction.showToast` 已弃用提示、`pasteboard` 需要 `READ_PASTEBOARD` 权限提示、部分函数可能抛异常的提示；不影响构建。

## 相关文档

- 适配方案与里程碑：[docs/ADAPTATION.md](docs/ADAPTATION.md)
- 页面布局对照（参考 Android 设计 · 鸿蒙原生实现）：[docs/UI-LAYOUT-MAPPING.md](docs/UI-LAYOUT-MAPPING.md)
- 引擎编译与接入记录：[spike/engine/README.md](spike/engine/README.md)
- Go 解析核编译验证：[spike/README.md](spike/README.md)
- curl 编译验证：[spike/curl/README.md](spike/curl/README.md)
