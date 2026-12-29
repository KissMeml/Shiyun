package com.yunget.app.ui.screens

import com.yunget.app.ui.navigation.LocalBottomBarClearance
import com.yunget.app.ui.navigation.LocalPageContentMaxWidth
import com.yunget.app.ui.navigation.LocalWindowLayout
import com.yunget.app.ui.navigation.twoPaneHingeSpec
import com.yunget.app.ui.i18n.tr

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.shape.RoundedCornerShape
import com.yunget.app.ui.miuix.Surface
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.semantics.toggleableState
import androidx.compose.ui.state.ToggleableState

import dev.turbodl.core.TurboHttpClients
import dev.turbodl.core.DnsMode
import android.Manifest
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.content.ContextCompat
import android.content.Intent
import android.net.Uri
import android.os.PowerManager
import android.provider.Settings
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.expandVertically
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.shrinkVertically
import androidx.compose.ui.graphics.graphicsLayer
import com.yunget.app.ui.theme.effectsFast
import com.yunget.app.ui.theme.spatialDefault
import com.yunget.app.ui.theme.spatialFast
import androidx.compose.foundation.background
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.combinedClickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.outlined.Article
import androidx.compose.material.icons.automirrored.outlined.ReceiptLong
import androidx.compose.material.icons.outlined.Backup
import androidx.compose.material.icons.outlined.Analytics
import androidx.compose.material.icons.outlined.ChevronRight
import androidx.compose.material.icons.outlined.ContentCopy
import androidx.compose.material.icons.outlined.Key
import androidx.compose.material.icons.outlined.ContentPaste
import androidx.compose.material.icons.outlined.Memory
import androidx.compose.material.icons.outlined.Bolt
import androidx.compose.material.icons.outlined.Dns
import androidx.compose.material.icons.outlined.Extension
import androidx.compose.material.icons.outlined.FolderOpen
import androidx.compose.material.icons.outlined.Groups
import androidx.compose.material.icons.outlined.HelpOutline
import androidx.compose.material.icons.outlined.Image
import androidx.compose.material.icons.outlined.Info
import androidx.compose.material.icons.outlined.Public
import androidx.compose.material.icons.outlined.Layers
import androidx.compose.material.icons.outlined.Campaign
import androidx.compose.material.icons.outlined.Notifications
import androidx.compose.material.icons.outlined.Palette
import androidx.compose.material.icons.outlined.Power
import androidx.compose.material.icons.outlined.Refresh
import androidx.compose.material.icons.outlined.Restore
import androidx.compose.material.icons.outlined.Speed
import androidx.compose.material.icons.outlined.Storefront
import androidx.compose.material.icons.outlined.SystemUpdate
import androidx.compose.material.icons.outlined.VerifiedUser
import androidx.compose.material.icons.automirrored.outlined.TrendingUp
import androidx.compose.material.icons.outlined.Tune
import androidx.compose.material.icons.outlined.VolunteerActivism
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.ExperimentalMaterial3Api
import com.yunget.app.ui.miuix.HorizontalDivider
import com.yunget.app.ui.miuix.Icon
import androidx.compose.material3.MaterialTheme
import com.yunget.app.ui.miuix.Text
import com.yunget.app.ui.miuix.TopAppBarScrollBehavior
import com.yunget.app.ui.miuix.VerticalDivider
import com.yunget.app.ui.miuix.ripple
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.luminance
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.input.nestedscroll.nestedScroll
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.unit.dp
import com.yunget.app.data.backup.AuthBackupManager
import com.yunget.app.data.backup.AuthCrypto
import com.yunget.app.data.backup.MigrationPrepManager
import com.yunget.app.ui.components.MigrationPrepDialog
import com.yunget.app.ui.components.WebDavBackupDialog
import com.yunget.app.data.download.DownloadSaver
import com.yunget.app.data.download.DownloadSource
import com.yunget.app.data.download.DownloadEngineRegistry
import com.yunget.app.data.download.EngineBuildInfo
import com.yunget.app.data.download.ThreadCountAdvice
import com.yunget.app.data.network.HttpClients
import com.yunget.app.data.plugin.PluginRepository
import com.yunget.app.data.prefs.SettingsRepository
import com.yunget.app.ui.theme.ThemeController
import com.yunget.app.ui.theme.LocalUiMetrics
import com.yunget.app.ui.components.SettingsSection
import com.yunget.app.ui.theme.AppUiStyle
import com.yunget.app.ui.theme.LocalAppUiStyle
import com.yunget.app.ui.theme.accentText
import com.yunget.app.ui.theme.motionTween
import com.yunget.app.data.update.UpdateChecker
import com.yunget.app.ui.SnackbarController
import com.yunget.app.util.LogExporter
import com.yunget.app.util.StorageDirs
import com.yunget.app.util.ZhuoyitongEnv
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import com.yunget.app.ui.miuix.AlertDialog
import com.yunget.app.ui.miuix.Button
import com.yunget.app.ui.miuix.OutlinedTextField
import com.yunget.app.ui.miuix.RadioButton
import com.yunget.app.ui.miuix.Switch
import com.yunget.app.ui.miuix.TextButton

/**
 * 「自动 DNS」在设置里的哨兵值。
 *
 * 它不是合法 URL，因此不会与用户自定义输入的 DoH 地址冲突；
 * 存进 SettingsRepository 后由下载管理器翻译成 `DnsMode.Auto`。
 */
private const val AUTO_DOH = "auto://best"



/** 兼容下载器可用的并发上限档位。 */
private val threadOptions = listOf(1, 2, 4, 8, 16, 32, 64, 128, 192, 256)

/** 平板设置页左侧分类：与右侧 5 个 SettingsGroup 一一对应。 */
internal enum class SettingsCategory(
    val zhTitle: String,
    val enTitle: String,
    val groupIndex: Int,
) {
    DownloadsEngine("下载与引擎", "Downloads & Engine", 0),
    ResolverNetwork("解析与网络", "Resolver & Network", 1),
    AppearanceSystem("外观与系统", "Appearance & System", 2),
    BackupUpdates("备份与迁移", "Backup & Migration", 3),
    AboutSupport("关于与支持", "About & Support", 4),
}

internal fun settingsCategoryForGroupIndex(index: Int): SettingsCategory =
    SettingsCategory.entries.firstOrNull { it.groupIndex == index } ?: SettingsCategory.DownloadsEngine

/**
 * 设置页：下载线程数设置 + 主题外观 + 检查更新 + 日志与网盘认证。
 */
@OptIn(ExperimentalMaterial3Api::class, ExperimentalFoundationApi::class)
@Composable
fun SettingsScreen(
    scrollBehavior: TopAppBarScrollBehavior,
    downloadThreads: Int,
    onThreadsChange: (Int) -> Unit,
    onThemeClick: () -> Unit,
    onAboutClick: () -> Unit,
    onSupportClick: () -> Unit,
    backupManager: AuthBackupManager,
    /** 用应用内置下载器下载更新 APK（主链接 + 文件名 + 回退源 + 可选 SHA-256），由 MainScreen 注入 DownloadManager */
    onDownloadUpdateApk: (
        url: String,
        fileName: String,
        fallbackUrl: String,
        altSources: List<DownloadSource>,
        expectedSha256: String?,
    ) -> Unit,
    /**
     * 【开发诊断】连接数扫描。
     *  - [onConnectionDiagnose] 启动一次（约 1 分钟，内部会更新下面两个 provider 的值）
     *  - [diagStatusProvider]  状态行：null=从未运行；"运行中 2/4：…"；"✅ 已完成 …"
     *  - [diagResultProvider]  上次结果全文（进程内保留，切页面不丢）
     * 由 MainScreen 注入 DownloadManager 的状态；只在隐藏开发菜单里调用。
     */
    onConnectionDiagnose: suspend (urlOverride: String?) -> Unit,
    /** 并发任务扫描（1/2/3 任务并行）：回答"多任务能不能叠加速度"。 */
    onConcurrentDiagnose: suspend () -> Unit,
    diagStatusProvider: () -> String?,
    diagResultProvider: () -> String?,
    /**
     * 当前正在用的连接数（取活跃任务里最大的那个）；没有任务在跑时为 null。
     *
     * 为什么要有这个：P15 的核心是"让用户看得见自己这个旋钮的实际效果"。
     * 设定值是 256 而引擎自适应收敛到 32，与设定值 32 实际用 32，
     * 对用户是完全不同的两件事 —— 只显示设定值会让前者以为引擎没生效。
     */
    activeConnectionsProvider: () -> Int? = { null },
    /** 打开实时日志页（日志系统升级）。 */
    onLogViewClick: () -> Unit = {},
    /** 打开公告与社区页（仓库里的 announcements.json + 讨论区入口）。 */
    onAnnouncementClick: () -> Unit = {},
    /** 打开原生常见问题汇总页（可离线搜索 + 跳转答题认证）。 */
    onFaqClick: () -> Unit = {},
    /** 备份或 WebDAV 恢复后回调（刷新外置网盘账号等主屏缓存）。 */
    onAccountsRestored: () -> Unit = {},
    /** 打开本版 BiliPai 风格「更新内容」底部弹窗。 */
    onWhatsNewClick: () -> Unit = {},
    onFullscreenPageChanged: (Boolean) -> Unit = {},
    /** MainScreen 硬件键盘 Esc 请求号：关闭独立全屏子页（插件页自行逐层处理）。 */
    escapeRequest: Int = 0,
    modifier: Modifier = Modifier
) {
    if (com.yunget.app.ui.theme.LocalAppUiStyle.current == com.yunget.app.ui.theme.AppUiStyle.CLASSIC) {
        com.yunget.app.ui.classic.SettingsScreen(
            scrollBehavior = scrollBehavior,
            downloadThreads = downloadThreads,
            onThreadsChange = onThreadsChange,
            onThemeClick = onThemeClick,
            onAboutClick = onAboutClick,
            onSupportClick = onSupportClick,
            backupManager = backupManager,
            onDownloadUpdateApk = onDownloadUpdateApk,
            onConnectionDiagnose = onConnectionDiagnose,
            onConcurrentDiagnose = onConcurrentDiagnose,
            diagStatusProvider = diagStatusProvider,
            diagResultProvider = diagResultProvider,
            activeConnectionsProvider = activeConnectionsProvider,
            onLogViewClick = onLogViewClick,
            onAnnouncementClick = onAnnouncementClick,
            onFaqClick = onFaqClick,
            onAccountsRestored = onAccountsRestored,
            modifier = modifier,
        )
        return
    }

    val ui = LocalUiMetrics.current
    val settingsListState = rememberLazyListState()
    var showThreadsDialog by remember { mutableStateOf(false) }
    var showProviderConcurrencyDialog by remember { mutableStateOf(false) }
    var showLogDialog by remember { mutableStateOf(false) }
    // 检查更新结果（非空时弹更新对话框）
    var updateRelease by remember { mutableStateOf<UpdateChecker.Release?>(null) }
    var checkingUpdate by remember { mutableStateOf(false) }
    var updateCheckInlineStatus by remember { mutableStateOf<String?>(null) }
    // 网盘认证导出弹窗（AES 加密 + 导出范围）
    var showExportAuthDialog by remember { mutableStateOf(false) }
    // 网盘认证导入：加密文件内容（非空时弹解密密码框）
    var pendingImportContent by remember { mutableStateOf<String?>(null) }
    var showImportAuthDialog by remember { mutableStateOf(false) }
    var showWebDavDialog by remember { mutableStateOf(false) }
    // 本地状态：修改后立即刷新 UI，同时同步外部保存值
    var threads by remember { mutableStateOf(downloadThreads) }
    LaunchedEffect(downloadThreads) { threads = downloadThreads }
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    // 下载保存目录（SAF）：本地状态驱动 UI 刷新，同时同步 SharedPreferences
    val settingsRepo = remember { SettingsRepository(context) }
    var providerSafeCapEnabled by remember { mutableStateOf(settingsRepo.providerSafeCapEnabled) }
    var providerThreadOverrides by remember { mutableStateOf(settingsRepo.providerThreadOverrides) }
    // 插件仓库：只用来给下面「插件」一行取已装/启用数量（插件页自己会再拿一份，各管各的）
    val pluginRepo = remember { PluginRepository(context) }
    var downloadDirUri by remember { mutableStateOf(settingsRepo.downloadDirUri) }
    // 隐藏开发调试：忽略 SSL 证书（抓包用，长按「关于拾云」打开菜单）
    var ignoreSsl by remember { mutableStateOf(settingsRepo.ignoreSslCert) }
    var showDevMenu by remember { mutableStateOf(false) }
    // 下载引擎页（两套下载器切换、导入内核、引擎启停与状态）：独立全屏页，返回时同步副标题
    var showDownloadEngine by remember { mutableStateOf(false) }
    // 引擎高级参数：TurboDL 的真实旋钮（12 项）。
    // 此前它们只有代码没有入口 —— 值被硬编码在 buildConfig() 里，
    // 遇到 HTTP/2 塌缩、CDN 反复 503、按连接数封禁都没有自救手段。
    var showEngineAdvanced by remember { mutableStateOf(false) }
    var engineChoice by remember { mutableStateOf(settingsRepo.downloadEngine) }
    // 插件页（JS 脚本导入/启停/详情）：独立全屏页，入口紧挨着「下载引擎」
    var showPlugins by remember { mutableStateOf(false) }
    var handledEscapeRequest by remember { mutableStateOf(escapeRequest) }
    LaunchedEffect(escapeRequest) {
        if (escapeRequest == handledEscapeRequest) return@LaunchedEffect
        handledEscapeRequest = escapeRequest
        when {
            showDownloadEngine -> {
                showDownloadEngine = false
                engineChoice = settingsRepo.downloadEngine
            }
            showEngineAdvanced -> showEngineAdvanced = false
        }
    }
    // GitHub 镜像前缀：更新检查与远程图片（支持页赞赏码等）共用。
    // 存草稿而不是直接读设置，是为了让"编辑中"与"已保存"分离 —— 取消不该已经改掉。
    var mirrorDraft by remember { mutableStateOf(settingsRepo.githubMirrorPrefix.orEmpty()) }
    var showMirrorDialog by remember { mutableStateOf(false) }
    var showGitHubTokenDialog by remember { mutableStateOf(false) }
    var hasGitHubToken by remember { mutableStateOf(com.yunget.app.data.network.GitHubTokenStore.hasToken(context)) }
    // 插件副标题的计数：直接从插件仓库的 Flow 取，装上/卸掉/启停后这一行会自己更新，
    // 不必等用户进插件页再回来。Flow 记住：listInstalled() 每次返回新 Flow，不记会反复重启收集。
    val installedPluginsFlow = remember(pluginRepo) { pluginRepo.listInstalled() }
    val installedPlugins by installedPluginsFlow.collectAsStateWithLifecycle(emptyList())
    val pluginTotal = installedPlugins.size
    val pluginEnabled = installedPlugins.count { it.enabled }
    // 【开发诊断】连接数扫描。
    // 状态与结果**由管理器持有**，这里只做轮询展示 —— 否则用户切页面/退出设置页，
    // remember 里的状态就没了，"跑没跑完"根本无从判断（用户实报的正是这一点）。
    var diagStatus by remember { mutableStateOf<String?>(null) }
    var diagResult by remember { mutableStateOf<String?>(null) }
    var showDiagResultDialog by remember { mutableStateOf(false) }
    /**
     * 手动指定用于诊断的直链（可空）。
     *
     * 为什么需要：诊断要用一条**当前可用**的链接，而任务表存的是取链时刻的签名直链 ——
     * 网盘直链短时有效（夸克约 3 小时），过期后诊断只会报"没有链接可用的任务"。
     * 提供输入框后，用户可在"旧任务全过期"时贴一条新链接继续诊断。
     */
    var diagUrlInput by remember { mutableStateOf("") }
    val diagRunning = diagStatus?.startsWith("运行中") == true
    // 诊断本身由管理器持有；只有查看诊断时才轮询，日常设置页不持续唤醒。
    LaunchedEffect(showDevMenu, showDiagResultDialog) {
        diagStatus = diagStatusProvider()
        diagResult = diagResultProvider()
        if (showDevMenu || showDiagResultDialog) {
            while (true) {
                delay(700)
                diagStatus = diagStatusProvider()
                diagResult = diagResultProvider()
            }
        }
    }
    LaunchedEffect(Unit) { ignoreSsl = settingsRepo.ignoreSslCert }
    // 网络与下载策略（本地状态驱动 UI，同时同步 SharedPreferences）
    var maxConcurrent by remember { mutableStateOf(settingsRepo.maxConcurrentDownloads) }
    var speedLimitBps by remember { mutableStateOf(settingsRepo.downloadSpeedLimit) }
    var retryCount by remember { mutableStateOf(settingsRepo.downloadRetryCount) }
    var autoCategorize by remember { mutableStateOf(settingsRepo.autoCategorizeDownloads) }
    var conflictPolicy by remember { mutableStateOf(settingsRepo.fileConflictPolicy) }
    var autoInstallApk by remember { mutableStateOf(settingsRepo.autoInstallApk) }
    var expandFileRules by remember { mutableStateOf(false) }
    var showBackupMenuDialog by remember { mutableStateOf(false) }
    var showMigrationPrepDialog by remember { mutableStateOf(false) }
    var autoResolveOnPaste by remember { mutableStateOf(settingsRepo.autoResolveOnPaste) }
    var dohUrl by remember { mutableStateOf(settingsRepo.dohUrl) }
    var showConcurrencyDialog by remember { mutableStateOf(false) }
    var showSpeedDialog by remember { mutableStateOf(false) }
    var showRetryDialog by remember { mutableStateOf(false) }
    var showDohDialog by remember { mutableStateOf(false) }
    // 用户体验与系统适配：锁屏保持下载 / 通知栏速度
    var keepLocked by remember { mutableStateOf(settingsRepo.keepDownloadWhenLocked) }
    var showSpeed by remember { mutableStateOf(settingsRepo.notificationShowSpeed) }
    var showBatteryDialog by remember { mutableStateOf(false) }
    // 通知权限（Android 13+）：未授权时点击「通知栏下载进度」先申请，授权后生效
    val notifyPermLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.RequestPermission()
    ) { granted ->
        if (granted) {
            showSpeed = true
            settingsRepo.notificationShowSpeed = true
        }
    }
    val dirLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.OpenDocumentTree()
    ) { uri ->
        if (uri != null) {
            // 持久授权：应用重启后仍可写（API19+；Android 10/11+ 分区存储必需）
            val flags = Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
            runCatching { context.contentResolver.takePersistableUriPermission(uri, flags) }
            settingsRepo.downloadDirUri = uri.toString()
            downloadDirUri = uri.toString()
            SnackbarController.show(tr("下载保存目录已更新", "Download folder updated"))
        }
    }
    // 导入网盘认证文件选择器：选择后先判断是否加密备份，加密则弹密码框
    val importLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.OpenDocument()
    ) { uri ->
        if (uri != null) {
            scope.launch {
                // 【必须切 IO】读的是 DocumentsProvider（可能是网盘/远端），
                // 一次 binder IPC + 整文件读取；scope 是 rememberCoroutineScope() = 主线程。
                // 下面 importJson 本来就切了 IO，只有这里漏了。
                val text = withContext(Dispatchers.IO) {
                    runCatching {
                        context.contentResolver.openInputStream(uri)?.bufferedReader()?.use { it.readText() }
                    }.getOrNull()
                }
                if (text == null) {
                    SnackbarController.show(tr("读取文件失败", "Failed to read file"))
                    return@launch
                }
                if (AuthCrypto.isEncrypted(text)) {
                    // 加密备份：弹解密密码框
                    pendingImportContent = text
                    showImportAuthDialog = true
                } else {
                    // 明文备份：直接导入
                    val count = runCatching {
                        withContext(Dispatchers.IO) { backupManager.importJson(text) }
                    }.getOrElse { e ->
                        SnackbarController.show(tr("导入失败：${e.message}", "Import failed: ${e.message}"))
                        return@launch
                    }
                    onAccountsRestored()
                    SnackbarController.show(tr("已恢复 $count 个平台的认证信息", "Restored credentials for $count providers"))
                }
            }
        }
    }

    // 通知外层 MainScreen 隐藏自身顶栏/底栏，让独立子页占满全屏（否则出现双标题和大空白）
    val fullscreenChild = showDownloadEngine || showEngineAdvanced || showPlugins
    LaunchedEffect(fullscreenChild) { onFullscreenPageChanged(fullscreenChild) }
    DisposableEffect(Unit) { onDispose { onFullscreenPageChanged(false) } }

    // 引擎页是独立全屏页面。这里直接返回，避免设置页列表、弹窗和引擎页同时组合
    // 在同一个页面容器里；部分机型会把后绘制的 Scaffold 裁掉或停在上一页动画中。
    if (showDownloadEngine) {
        DownloadEngineScreen(
            onBack = {
                showDownloadEngine = false
                engineChoice = settingsRepo.downloadEngine
            },
            onOpenAnnouncement = {
                showDownloadEngine = false
                onAnnouncementClick()
            }
        )
        return
    }

    if (showEngineAdvanced) {
        EngineAdvancedScreen(onBack = { showEngineAdvanced = false }, modifier = modifier)
        return
    }

    // 插件页为独立全屏页，必须提前 return 避免被下方的全屏列表盖住/裁掉
    if (showPlugins) {
        PluginsScreen(
            onBack = { showPlugins = false },
            modifier = modifier,
            escapeRequest = escapeRequest,
        )
        return
    }

    val activeConns = activeConnectionsProvider()
    val supports512 = ThreadCountAdvice.supports512(settingsRepo)
    val shownThreads = if (supports512) threads else threads.coerceAtMost(SettingsRepository.COMPAT_DOWNLOAD_THREADS)
    val dirHealth = remember(downloadDirUri) {
        MigrationPrepManager.checkDownloadDirHealth(context, downloadDirUri)
    }
    val currentVersionName = remember { UpdateChecker.currentVersion(context) }
    val twoPane = LocalWindowLayout.current.twoPane
    var settingsCategory by rememberSaveable { mutableStateOf(SettingsCategory.DownloadsEngine) }
    LaunchedEffect(twoPane, settingsCategory) {
        if (twoPane) settingsListState.scrollToItem(0)
    }
    // 列表内容只编写一次：单列显示概览/快捷操作 + 全部分组；Expanded 仅显示左侧选中的分组。
    val settingsList: @Composable (Modifier) -> Unit = { listModifier ->
        LazyColumn(
            state = settingsListState,
            modifier = listModifier,
            contentPadding = PaddingValues(
                start = ui.space(14.dp), end = ui.space(14.dp),
                top = ui.space(8.dp), bottom = ui.space(LocalBottomBarClearance.current),
            ),
            verticalArrangement = Arrangement.spacedBy(ui.space(14.dp))
        ) {
            if (!twoPane) {
            item(key = "download_overview") {
                SettingsOverview(
                    threads = shownThreads,
                    concurrent = maxConcurrent,
                    engineName = if (engineChoice == SettingsRepository.ENGINE_GOPEED) "Gopeed"
                        else DownloadEngineRegistry.find(settingsRepo.downloadEngineId)?.displayName ?: "TurboDL",
                    onEngine = { showDownloadEngine = true },
                )
            }
            item(key = "settings_quick_actions") {
                SettingsQuickActions(
                    onTheme = onThemeClick,
                    onLogs = onLogViewClick,
                )
            }
            }
            if (!twoPane || settingsCategory == SettingsCategory.DownloadsEngine) {
            item(key = "settings_group_0") {
                SettingsGroup(title = tr("下载与引擎", "Downloads & Engine"), description = tr("保存位置、并发限速、引擎参数与自动安装", "Save location, concurrency, speed limits, engine options and auto-install")) {
                    SettingsItem(
                        icon = Icons.Outlined.FolderOpen,
                        title = tr("下载保存目录", "Download folder"),
                        valueText = downloadDirUri?.let { DownloadSaver.safDirDisplay(it) }
                            ?: StorageDirs.defaultDownloadLabel(context),
                        description = if (!dirHealth.first) {
                            dirHealth.second
                        } else {
                            downloadDirUri?.let { tr("已自定义：${DownloadSaver.safDirDisplay(it)}", "Custom: ${DownloadSaver.safDirDisplay(it)}") }
                                ?: if (ZhuoyitongEnv.isZhuoyitong(context)) {
                                    tr(
                                        "卓易通内默认保存到应用专属 Download（免「所有文件访问」）：${StorageDirs.defaultDownloadPath(context)}",
                                        "In Zhuoyitong the default is the app-private Download folder (no all-files access): ${StorageDirs.defaultDownloadPath(context)}"
                                    )
                                } else {
                                    tr("系统默认 Download（点击自定义）", "System default Download (tap to customize)")
                                }
                        },
                        onClick = {
                            runCatching { dirLauncher.launch(null) }
                                .onFailure { e ->
                                    SnackbarController.show(
                                        if (e is ActivityNotFoundException) {
                                            tr("本机没有可用的文件选择器，无法自定义目录", "No file picker available on this device; cannot customize the folder")
                                        } else {
                                            tr("打开目录选择器失败：${e.message ?: e::class.simpleName}", "Failed to open folder picker: ${e.message ?: e::class.simpleName}")
                                        }
                                    )
                                }
                        },
                        trailing = if (downloadDirUri != null) {
                            {
                                TextButton(
                                    onClick = {
                                        downloadDirUri = null
                                        settingsRepo.downloadDirUri = null
                                        SnackbarController.show(tr("已恢复默认下载目录", "Restored default download folder"))
                                    },
                                    modifier = Modifier.padding(start = 8.dp)
                                ) {
                                    Text(
                                        text = if (!dirHealth.first) tr("立即修复", "Fix now") else tr("恢复默认", "Reset"),
                                        style = MaterialTheme.typography.labelMedium,
                                        color = if (!dirHealth.first) MaterialTheme.colorScheme.error else MaterialTheme.colorScheme.primary
                                    )
                                }
                            }
                        } else {
                            null
                        }
                    )
                    SettingsDivider()
                    SettingsItem(
                        icon = Icons.Outlined.Layers,
                        title = tr("同时下载任务数", "Concurrent downloads"),
                        valueText = tr("$maxConcurrent 个任务", "$maxConcurrent tasks"),
                        description = tr("同时下载 $maxConcurrent 个任务（限制后台并发，避免占满带宽）", "Download $maxConcurrent tasks simultaneously (limit background concurrency to avoid saturating bandwidth)"),
                        onClick = { showConcurrencyDialog = true }
                    )
                    SettingsDivider()
                    SettingsItem(
                        icon = Icons.Outlined.Tune,
                        title = tr("最大下载线程数", "Max download threads"),
                        valueText = if (activeConns != null) tr("$shownThreads 条上限 · 当前 $activeConns 条", "$shownThreads connection limit · $activeConns active") else tr("$shownThreads 条连接", "$shownThreads connections"),
                        description = buildString {
                            append(ThreadCountAdvice.describe(shownThreads))
                            if (activeConns != null) {
                                append(tr("\n当前生效：$activeConns 条连接（引擎按实测吞吐自动调整）", "\nActive: $activeConns connections (engine adjusts based on measured throughput)"))
                            }
                        },
                        onClick = { showThreadsDialog = true }
                    )
                    SettingsDivider()
                    SettingsItem(
                        icon = Icons.Outlined.Speed,
                        title = tr("速度限制与失败重试", "Speed limit & retry"),
                        valueText = tr("${speedLimitText(speedLimitBps)} · 重试 ${if (retryCount == 0) "关闭" else "${retryCount}次"}", "${speedLimitText(speedLimitBps)} · Retry ${if (retryCount == 0) "Off" else "${retryCount}x"}"),
                        description = tr("限速：${speedLimitText(speedLimitBps)}（点此调整限速，长按调整重试次数）", "Speed limit: ${speedLimitText(speedLimitBps)} (tap to adjust, long-press to change retry count)"),
                        onClick = { showSpeedDialog = true },
                        onLongClick = { showRetryDialog = true },
                        trailing = {
                            TextButton(onClick = { showRetryDialog = true }) {
                                Text(tr("重试", "Retry"), style = MaterialTheme.typography.labelMedium)
                            }
                        }
                    )
                    SettingsDivider()
                    SettingsItem(
                        icon = Icons.Outlined.Memory,
                        title = tr("下载引擎与高级参数", "Engine & advanced options"),
                        valueText = if (engineChoice == SettingsRepository.ENGINE_GOPEED) {
                            "Gopeed"
                        } else {
                            DownloadEngineRegistry.find(settingsRepo.downloadEngineId)?.displayName ?: "TurboDL"
                        },
                        description = tr("切换下载引擎，或调整 HTTP、分片、连接预热、慢启动与超时", "Switch engine, or adjust HTTP, chunking, connection warm-up, slow start and timeouts"),
                        onClick = { showEngineAdvanced = true },
                        trailing = {
                            TextButton(onClick = { showDownloadEngine = true }) {
                                Text(tr("切换引擎", "Switch engine"), style = MaterialTheme.typography.labelMedium)
                            }
                        }
                    )
                    SettingsDivider()
                    val conflictLabel = when (conflictPolicy) {
                        "skip" -> tr("跳过保留", "Keep existing file")
                        "overwrite" -> tr("直接覆盖", "Overwrite")
                        else -> tr("自动重命名", "Auto rename")
                    }
                    SettingsItem(
                        icon = Icons.Outlined.ContentCopy,
                        title = tr("文件归类、重名与自动安装", "File sorting, conflicts & auto-install"),
                        valueText = if (expandFileRules) tr("收起", "Collapse") else tr("$conflictLabel${if (autoInstallApk) " · 自动装APK" else ""}", "$conflictLabel${if (autoInstallApk) " · Auto-install APK" else ""}"),
                        description = tr("按类型自动归类目录、重名冲突策略与 APK 下载完成自动安装", "Auto-sort folders by type, duplicate conflict policy and auto-install on APK completion"),
                        onClick = { expandFileRules = !expandFileRules }
                    )
                    AnimatedVisibility(
                        visible = expandFileRules,
                        enter = fadeIn(effectsFast()) + expandVertically(spatialDefault()),
                        exit = fadeOut(effectsFast()) + shrinkVertically(spatialFast()),
                    ) {
                        Column(modifier = Modifier.fillMaxWidth()) {
                            SettingsDivider()
                            SettingsItem(
                                checked = autoCategorize,
                                icon = Icons.Outlined.FolderOpen,
                                title = tr("按类型自动分类保存", "Sort downloads by file type"),
                                description = if (autoCategorize) {
                                    tr("已开启：视频 / 音乐 / 压缩包 / 文档 / 安装包 / 图片自动分目录保存", "On: video / music / archive / document / installer / image folders are created automatically")
                                } else {
                                    tr("关闭：所有文件直接保存到当前下载目录", "Off: all files saved directly to the current download folder")
                                },
                                onClick = {
                                    autoCategorize = !autoCategorize
                                    settingsRepo.autoCategorizeDownloads = autoCategorize
                                },
                                trailing = { Switch(checked = autoCategorize, onCheckedChange = null) }
                            )
                            SettingsDivider()
                            SettingsItem(
                                icon = Icons.Outlined.ContentCopy,
                                title = tr("重名文件处理", "Duplicate file handling"),
                                valueText = conflictLabel,
                                description = tr("遇到同名文件时：$conflictLabel（点此切换）", "On duplicate file name: $conflictLabel (tap to toggle)"),
                                onClick = {
                                    val next = when (conflictPolicy) {
                                        "rename" -> "skip"
                                        "skip" -> "overwrite"
                                        else -> "rename"
                                    }
                                    conflictPolicy = next
                                    settingsRepo.fileConflictPolicy = next
                                }
                            )
                            SettingsDivider()
                            SettingsItem(
                                checked = autoInstallApk,
                                icon = Icons.Outlined.SystemUpdate,
                                title = tr("APK 下载完成后自动安装", "Auto-install finished APKs"),
                                description = if (autoInstallApk) {
                                    tr("已开启：下载并保存完 .apk 文件后自动调起系统安装器", "On: system installer opens automatically after an .apk finishes downloading")
                                } else {
                                    tr("关闭：下载完成后需手动点击任务安装（默认）", "Off: tap Install on the task manually after download (default)")
                                },
                                onClick = {
                                    autoInstallApk = !autoInstallApk
                                    settingsRepo.autoInstallApk = autoInstallApk
                                },
                                trailing = { Switch(checked = autoInstallApk, onCheckedChange = null) }
                            )
                        }
                    }
                }
            }
            }
            if (!twoPane || settingsCategory == SettingsCategory.ResolverNetwork) {
            item(key = "settings_group_1") {
                SettingsGroup(title = tr("解析、插件与网络", "Resolver, Plugins & Network"), description = tr("插件扩展、剪贴板识别、镜像加速与 DoH", "Plugins, clipboard detection, mirrors and DoH")) {
                    SettingsItem(
                        icon = Icons.Outlined.Extension,
                        title = tr("插件", "Plugins"),
                        valueText = tr("已安装 $pluginTotal · 启用 $pluginEnabled", "$pluginTotal installed · $pluginEnabled enabled"),
                        description = tr("管理已安装的本地 JS 解析插件", "Manage installed local JS resolver plugins"),
                        onClick = { showPlugins = true }
                    )
                    SettingsDivider()
                    SettingsItem(
                        checked = ThemeController.clipboardSuggestEnabled,
                        icon = Icons.Outlined.ContentPaste,
                        title = tr("自动识别剪贴板", "Detect links in clipboard"),
                        description = if (ThemeController.clipboardSuggestEnabled) {
                            tr("复制分享链接后自动提示解析", "Prompt to resolve after copying a share link")
                        } else {
                            tr("已关闭，应用不再读取剪贴板", "Off; the app no longer reads the clipboard")
                        },
                        onClick = {
                            ThemeController.setClipboardSuggestEnabled(
                                context,
                                !ThemeController.clipboardSuggestEnabled
                            )
                        },
                        trailing = {
                            Switch(checked = ThemeController.clipboardSuggestEnabled, onCheckedChange = null)
                        }
                    )
                    SettingsDivider()
                    SettingsItem(
                        checked = autoResolveOnPaste,
                        icon = Icons.Outlined.ContentPaste,
                        title = tr("粘贴 / 扫码后自动解析", "Resolve after paste or scan"),
                        description = if (autoResolveOnPaste) {
                            tr("点击粘贴或完成扫码后直接开始解析，无需再点解析按钮", "Start resolving right after paste or scan without tapping Resolve")
                        } else {
                            tr("默认仅填入输入框，确认后再手动点击解析", "By default only fills the input; confirm before resolving")
                        },
                        onClick = {
                            autoResolveOnPaste = !autoResolveOnPaste
                            settingsRepo.autoResolveOnPaste = autoResolveOnPaste
                        },
                        trailing = { Switch(checked = autoResolveOnPaste, onCheckedChange = null) }
                    )
                    SettingsDivider()
                    SettingsItem(
                        icon = Icons.Outlined.Dns,
                        title = tr("GitHub 网络镜像", "GitHub mirror"),
                        valueText = if (mirrorDraft.isBlank()) tr("自动 / 直连", "Auto / Direct") else mirrorDraft,
                        description = when {
                            mirrorDraft.isNullOrBlank() -> tr("未设置（直连；国内可按需填写镜像前缀）", "Not set (direct; enter a mirror prefix if needed in China)")
                            else -> tr("已启用：$mirrorDraft", "Enabled: $mirrorDraft")
                        },
                        onClick = { showMirrorDialog = true }
                    )
                    SettingsDivider()
                    SettingsItem(
                        icon = Icons.Outlined.Key,
                        title = tr("GitHub 个人令牌", "GitHub token"),
                        valueText = if (hasGitHubToken) tr("已配置", "Configured") else tr("未配置", "Not configured"),
                        description = if (hasGitHubToken) {
                            tr("API 限额已提升至 5000 次/小时", "API limit raised to 5,000/hour")
                        } else {
                            tr("配置只读 Token 可将 GitHub API 限额从 60 次提升至 5000 次/小时", "Add a read-only token to raise the GitHub API limit from 60 to 5,000/hour")
                        },
                        onClick = { showGitHubTokenDialog = true }
                    )
                    SettingsDivider()
                    SettingsItem(
                        icon = Icons.Outlined.Dns,
                        title = tr("自定义 DNS (DoH)", "Custom DNS (DoH)"),
                        valueText = if (dohUrl.isNullOrBlank()) tr("系统 DNS", "System DNS") else if (dohUrl == AUTO_DOH) tr("自动优选", "Auto select") else dohUrl,
                        description = when {
                            dohUrl == AUTO_DOH -> tr("自动（并发探测最快的公共 DoH）", "Auto (race public DoH servers for the fastest)")
                            dohUrl != null -> tr("已启用：$dohUrl", "Enabled: $dohUrl")
                            else -> tr("使用系统 DNS（点击配置 DNS over HTTPS）", "Use system DNS (tap to configure DNS over HTTPS)")
                        },
                        onClick = { showDohDialog = true }
                    )
                }
            }
            }
            if (!twoPane || settingsCategory == SettingsCategory.AppearanceSystem) {
            item(key = "settings_group_2") {
                SettingsGroup(title = tr("外观与系统", "Appearance & System"), description = tr("主题配色、缩略图、后台保活与通知", "Theme, thumbnails, background downloads and notifications")) {
                    SettingsItem(
                        icon = Icons.Outlined.Palette,
                        title = tr("主题与外观", "Theme & appearance"),
                        description = tr("主题色、动态色彩、对比度与深色模式", "Theme color, dynamic color, contrast and dark mode"),
                        onClick = onThemeClick
                    )
                    SettingsDivider()
                    SettingsDescriptionsToggle()
                    SettingsDivider()
                    SettingsItem(
                        checked = ThemeController.cloudThumbnails,
                        icon = Icons.Outlined.Image,
                        title = tr("列表缩略图", "List thumbnails"),
                        description = if (ThemeController.cloudThumbnails) {
                            tr("图片文件在列表里显示小图（会消耗少量流量）", "Show thumbnails in lists (uses a little data)")
                        } else {
                            tr("已关闭，列表仅显示文件图标", "Off; lists show file icons only")
                        },
                        onClick = {
                            ThemeController.setCloudThumbnails(context, !ThemeController.cloudThumbnails)
                        },
                        trailing = {
                            Switch(checked = ThemeController.cloudThumbnails, onCheckedChange = null)
                        }
                    )
                    SettingsDivider()
                    SettingsItem(
                        checked = keepLocked,
                        icon = Icons.Outlined.Power,
                        title = tr("锁屏后保持下载", "Keep downloading when locked"),
                        description = tr("开启后下载时获取 WakeLock 维持网络，并可加入「忽略电池优化」白名单", "Requests a WakeLock during downloads to keep the network alive, and can join the battery optimization allowlist"),
                        onClick = {
                            keepLocked = !keepLocked
                            settingsRepo.keepDownloadWhenLocked = keepLocked
                            if (keepLocked) {
                                val pm = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
                                if (pm?.isIgnoringBatteryOptimizations(context.packageName) != true) {
                                    showBatteryDialog = true
                                }
                            }
                        },
                        trailing = { Switch(checked = keepLocked, onCheckedChange = null) }
                    )
                    SettingsDivider()
                    SettingsItem(
                        checked = showSpeed,
                        icon = Icons.Outlined.Notifications,
                        title = tr("通知栏下载进度", "Download progress notification"),
                        description = when {
                            Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                                ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) !=
                                PackageManager.PERMISSION_GRANTED ->
                                tr("未授予通知权限，下载通知将不可见（点击申请）", "Notification permission not granted; download notifications will be hidden (tap to request)")
                            showSpeed -> tr("完整通知：进度条 + 下载速度", "Full notification: progress bar + download speed")
                            else -> tr("仅显示通知（隐藏下载速度）", "Show notification only (hide download speed)")
                        },
                        onClick = {
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                                ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) !=
                                PackageManager.PERMISSION_GRANTED
                            ) {
                                notifyPermLauncher.launch(Manifest.permission.POST_NOTIFICATIONS)
                            } else {
                                showSpeed = !showSpeed
                                settingsRepo.notificationShowSpeed = showSpeed
                            }
                        },
                        trailing = { Switch(checked = showSpeed, onCheckedChange = null) }
                    )
                }
            }
            }
            if (!twoPane || settingsCategory == SettingsCategory.BackupUpdates) {
            item(key = "settings_group_3") {
                SettingsGroup(title = tr("备份、迁移与更新", "Backup, Migration & Updates"), description = tr("升级自检、无凭证快照、WebDAV 与低打扰更新控制", "Pre-upgrade checks, credential-free snapshots, WebDAV and quiet updates")) {
                    SettingsItem(
                        icon = Icons.Outlined.VerifiedUser,
                        title = tr("升级自检、快照与更新策略", "Pre-upgrade checks & snapshots"),
                        valueText = if (settingsRepo.pendingMigrationId.isNotBlank()) tr("待核对", "Needs review") else "v${MigrationPrepManager.SCHEMA_VERSION}",
                        description = tr("历史任务核对、目录修复、单任务重新关联、无凭证本地快照、提醒频率与跳过版本", "Task history check, folder repair, per-task relink, credential-free local snapshot, reminder frequency and skipped versions"),
                        onClick = { showMigrationPrepDialog = true }
                    )
                    SettingsDivider()
                    SettingsItem(
                        icon = Icons.Outlined.Backup,
                        title = tr("网盘认证备份与 WebDAV 同步", "Credential backup & WebDAV sync"),
                        description = tr("口令加密导出/导入网盘登录态，或通过 WebDAV（含坚果云）跨设备同步", "Encrypted export/import of drive sign-in states with a passphrase, or cross-device sync over WebDAV (incl. Nutstore)"),
                        onClick = { showBackupMenuDialog = true }
                    )
                    SettingsDivider()
                    SettingsItem(
                        icon = Icons.Outlined.SystemUpdate,
                        title = tr("检查更新", "Check for updates"),
                        valueText = if (checkingUpdate) tr("检查中…", "Checking…") else "v$currentVersionName",
                        description = updateCheckInlineStatus ?: tr("优先从官网边缘源检查新版本，失败回退 GitHub", "Check for new versions from official edge mirror first, fall back to GitHub"),
                        onClick = {
                            if (checkingUpdate) {
                                SnackbarController.show(tr("正在检查更新，请稍候…", "Checking for updates, please wait…"))
                                return@SettingsItem
                            }
                            scope.launch {
                                checkingUpdate = true
                                updateCheckInlineStatus = tr("正在连接更新源…", "Connecting to update source…")
                                SnackbarController.show(tr("正在检查更新…", "Checking for updates…"))
                                try {
                                    val release = runCatching {
                                        UpdateChecker.fetchLatestRelease(
                                            includePrerelease = ThemeController.acceptPrereleaseUpdate,
                                            context = context,
                                        )
                                    }.getOrNull()
                                    val current = UpdateChecker.currentVersion(context)
                                    if (release == null) {
                                        updateCheckInlineStatus = tr("检查失败，请检查网络或代理后重试", "Check failed; check network or proxy")
                                        SnackbarController.show(tr("检查更新失败，请检查网络", "Update check failed; check your network"))
                                    } else if (UpdateChecker.compareVersions(release.tagName, current) > 0) {
                                        updateCheckInlineStatus = tr("发现新版本 ${release.tagName}", "New version ${release.tagName} available")
                                        updateRelease = release
                                    } else {
                                        updateCheckInlineStatus = tr("当前 v$current 已是最新版本", "v$current is up to date")
                                        SnackbarController.show(tr("已是最新版本", "Already up to date"))
                                    }
                                } finally {
                                    checkingUpdate = false
                                }
                            }
                        }
                    )
                    SettingsDivider()
                    SettingsItem(
                        icon = Icons.Outlined.Analytics,
                        title = tr("匿名使用统计（已停用）", "Anonymous analytics (disabled)"),
                        description = tr("仅记录功能结果和匿名安装标识，绝不包含链接、文件名、账号或 Cookie", "Only feature results and anonymous install ID; never links, file names, accounts or cookies"),
                        onClick = {
                            ThemeController.setAnonymousAnalyticsEnabled(
                                context,
                                !ThemeController.anonymousAnalyticsEnabled,
                            )
                        },
                        checked = ThemeController.anonymousAnalyticsEnabled,
                        trailing = {
                            Switch(
                                checked = ThemeController.anonymousAnalyticsEnabled,
                                onCheckedChange = null,
                            )
                        },
                    )
                }
            }
            }
            if (!twoPane || settingsCategory == SettingsCategory.AboutSupport) {
            item(key = "settings_group_4") {
                SettingsGroup(title = tr("关于拾云", "About Shiyun"), description = tr("更新内容、赞助与求星标、项目致谢", "What is new, support the project and acknowledgements")) {
                    SettingsItem(
                        icon = Icons.Outlined.Campaign,
                        title = tr("本版更新内容", "What's new in this version"),
                        valueText = "v$currentVersionName",
                        description = tr("查看 v$currentVersionName 更新亮点、项目声明与修复清单", "View v$currentVersionName highlights, project statement and fix list"),
                        onClick = onWhatsNewClick
                    )
                    SettingsDivider()
                    SettingsItem(
                        icon = Icons.Outlined.VolunteerActivism,
                        title = tr("支持开发与求星标", "Support development & star"),
                        description = tr("微信 / 支付宝扫码赞赏，或前往 GitHub 为拾云与 TurboDL 点亮 Star", "Tip via WeChat / Alipay QR code, or star Shiyun and TurboDL on GitHub"),
                        onClick = onSupportClick
                    )
                    SettingsDivider()
                    SettingsItem(
                        icon = Icons.Outlined.Public,
                        title = tr("拾云官网", "Official website"),
                        valueText = com.yunget.app.util.AppLinks.WEBSITE_DISPLAY,
                        description = tr("查看三端下载、功能说明与官方公告", "Downloads for all platforms, features and announcements"),
                        onClick = { com.yunget.app.util.AppLinks.openWebsite(context) }
                    )
                    SettingsDivider()
                    SettingsItem(
                        icon = Icons.Outlined.HelpOutline,
                        title = tr("常见问题与使用说明", "FAQ & guides"),
                        description = tr("平台限制说明与常见问题解答", "Platform limits and answers to common questions"),
                        onClick = onFaqClick,
                    )
                    SettingsDivider()
                    SettingsItem(
                        icon = Icons.AutoMirrored.Outlined.ReceiptLong,
                        title = tr("实时日志与脱敏诊断导出", "Live logs & redacted diagnostics export"),
                        description = tr("查看实时运行日志，或预览脱敏后导出崩溃诊断记录", "View live logs, or preview and export a redacted crash diagnostics report"),
                        onClick = onLogViewClick,
                        trailing = {
                            TextButton(onClick = { showLogDialog = true }) {
                                Text(tr("导出", "Export"), style = MaterialTheme.typography.labelMedium)
                            }
                        }
                    )
                    SettingsDivider()
                    SettingsItem(
                        icon = Icons.Outlined.Info,
                        title = tr("关于拾云与开源致谢", "About Shiyun & open-source credits"),
                        valueText = "TurboDL ${EngineBuildInfo.TURBO_DL_VERSION}",
                        description = tr("由维护者与 DeepSeek、ChatGPT、Gemini 协作打磨（长按打开调试菜单）", "Crafted by the maintainer with DeepSeek, ChatGPT and Gemini (long-press to open debug menu)"),
                        onClick = onAboutClick,
                        onLongClick = { showDevMenu = true }
                    )
                }
            }
            }
        }
    }

    if (twoPane) {
        val hingeSpec = twoPaneHingeSpec(
            layout = LocalWindowLayout.current,
            preferredLeftWidth = 220.dp,
            minLeftWidth = 200.dp,
            maxLeftWidth = 340.dp,
        )
        Row(
            modifier = modifier.fillMaxSize().padding(horizontal = 12.dp, vertical = 8.dp),
            horizontalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            SettingsCategoryPane(
                selected = settingsCategory,
                onSelect = { settingsCategory = it },
                modifier = Modifier.width(hingeSpec.leftWidth).fillMaxHeight(),
            )
            if (hingeSpec.addSpacer) {
                Spacer(Modifier.width(hingeSpec.spacerBeforeDivider))
            }
            VerticalDivider(
                modifier = Modifier.fillMaxHeight(),
                color = MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.55f),
            )
            Box(
                modifier = Modifier.weight(1f).fillMaxHeight().nestedScroll(scrollBehavior.nestedScrollConnection),
                contentAlignment = Alignment.TopCenter,
            ) {
                settingsList(Modifier.widthIn(max = LocalPageContentMaxWidth).fillMaxSize())
            }
        }
    } else {
        Box(
            modifier = modifier.fillMaxSize().nestedScroll(scrollBehavior.nestedScrollConnection),
            contentAlignment = Alignment.TopCenter,
        ) {
            settingsList(Modifier.widthIn(max = 720.dp).fillMaxSize())
        }
    }

    if (showBackupMenuDialog) {
        AlertDialog(
            onDismissRequest = { showBackupMenuDialog = false },
            title = { Text(tr("网盘认证备份与同步", "Drive credential backup & sync")) },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text(
                        tr("导出与 WebDAV 同步均采用口令加密；若只需要迁移设置与任务清单（不含登录凭证），请使用「升级自检与本地快照」。", "Export and WebDAV sync are passphrase-encrypted; to migrate only settings and task lists (without credentials), use Upgrade check & local snapshot."),
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                    )
                    TextButton(
                        onClick = {
                            showBackupMenuDialog = false
                            showExportAuthDialog = true
                        },
                        modifier = Modifier.fillMaxWidth(),
                    ) { Text(tr("导出加密网盘认证文件", "Export encrypted drive credential file")) }
                    TextButton(
                        onClick = {
                            showBackupMenuDialog = false
                            importLauncher.launch(arrayOf("application/json", "application/octet-stream", "*/*"))
                        },
                        modifier = Modifier.fillMaxWidth(),
                    ) { Text(tr("导入本地网盘认证文件", "Import local drive credential file")) }
                    TextButton(
                        onClick = {
                            showBackupMenuDialog = false
                            showWebDavDialog = true
                        },
                        modifier = Modifier.fillMaxWidth(),
                    ) { Text(tr("WebDAV 加密云同步（支持坚果云）", "WebDAV encrypted cloud sync (supports Nutstore)")) }
                }
            },
            confirmButton = {
                TextButton(onClick = { showBackupMenuDialog = false }) { Text(tr("关闭", "Close")) }
            },
        )
    }

    if (showMigrationPrepDialog) {
        MigrationPrepDialog(
            onDismiss = { showMigrationPrepDialog = false },
            onRepairDownloadDir = {
                runCatching { dirLauncher.launch(null) }
                    .onFailure { SnackbarController.show(tr("无法打开目录选择器", "Cannot open folder picker")) }
            },
        )
    }

    // 导出日志方式选择弹窗（2.8.14 新增脱敏诊断预览，导出前先确认不含隐私信息）
    if (showLogDialog) {
        val sanitizedPreview = remember { LogExporter.buildSanitizedPreview(context) }
        AlertDialog(
            onDismissRequest = { showLogDialog = false },
            title = { Text(tr("诊断预览与日志导出", "Diagnostics preview & log export")) },
            text = {
                Column(Modifier.verticalScroll(rememberScrollState())) {
                    Text(
                        text = tr("导出前脱敏预览（已移除分享链接、文件名、凭证与账号信息）：", "Redacted preview before export (share links, file names, credentials and accounts removed):"),
                        style = MaterialTheme.typography.labelLarge,
                        color = MaterialTheme.colorScheme.primary
                    )
                    Spacer(modifier = Modifier.height(6.dp))
                    Surface(
                        color = MaterialTheme.colorScheme.surfaceContainerHighest,
                        shape = RoundedCornerShape(12.dp),
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Text(
                            text = sanitizedPreview,
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                            modifier = Modifier.padding(10.dp),
                            maxLines = 12,
                        )
                    }
                    Spacer(modifier = Modifier.height(8.dp))
                    TextButton(
                        onClick = {
                            val cm = context.getSystemService(Context.CLIPBOARD_SERVICE) as android.content.ClipboardManager
                            cm.setPrimaryClip(android.content.ClipData.newPlainText("yunget-diag", sanitizedPreview))
                            SnackbarController.show(tr("已复制脱敏诊断预览", "Redacted diagnostics preview copied"))
                        },
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Text(tr("复制脱敏诊断预览", "Copy redacted diagnostics preview"))
                    }
                    TextButton(
                        onClick = {
                            showLogDialog = false
                            scope.launch {
                                val file = withContext(Dispatchers.IO) { LogExporter.export(context) }
                                if (file != null && LogExporter.share(context, file)) {
                                    SnackbarController.show(tr("日志已分享", "Logs shared"))
                                } else {
                                    SnackbarController.show(tr("导出日志失败", "Failed to export logs"))
                                }
                            }
                        },
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Text(tr("分享日志（发送到其他应用）", "Share logs (send to another app)"))
                    }
                    TextButton(
                        onClick = {
                            showLogDialog = false
                            scope.launch {
                                val ok = withContext(Dispatchers.IO) {
                                    LogExporter.saveToDownloads(context)
                                }
                                SnackbarController.show(if (ok) tr("已保存到下载目录", "Saved to download folder") else tr("保存失败", "Save failed"))
                            }
                        },
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Text(tr("保存到下载目录", "Save to download folder"))
                    }
                    TextButton(
                        onClick = {
                            showLogDialog = false
                            scope.launch {
                                val ok = withContext(Dispatchers.IO) {
                                    LogExporter.clearLogcat()
                                }
                                SnackbarController.show(if (ok) tr("日志缓存已清空", "Log buffer cleared") else tr("清空失败", "Clear failed"))
                            }
                        },
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Text(tr("清空日志缓存（logcat -c）", "Clear log buffer (logcat -c)"))
                    }
                }
            },
            confirmButton = {
                TextButton(onClick = { showLogDialog = false }) { Text(tr("取消", "Cancel")) }
            }
        )
    }

    // 隐藏开发调试菜单（长按「关于拾云」打开）：忽略 SSL 证书（抓包调试用）
    if (showDevMenu) {
        AlertDialog(
            onDismissRequest = { showDevMenu = false },
            title = { Text(tr("开发调试", "Developer debug")) },
            text = {
                Column(Modifier.verticalScroll(rememberScrollState())) {
                    val toggleIgnoreSsl = {
                        ignoreSsl = !ignoreSsl
                        settingsRepo.ignoreSslCert = ignoreSsl
                        HttpClients.ignoreSsl = ignoreSsl
                        SnackbarController.show(
                            if (ignoreSsl) tr("已忽略 SSL 证书校验（抓包模式）", "SSL verification disabled (capture mode)") else tr("已恢复 SSL 证书校验", "SSL certificate verification restored")
                        )
                    }
                    val rowShape = MaterialTheme.shapes.medium
                    val rowInteraction = remember { MutableInteractionSource() }
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clip(rowShape)
                            .combinedClickable(
                                interactionSource = rowInteraction,
                                indication = ripple(bounded = true),
                                onClick = toggleIgnoreSsl
                            ),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Column(modifier = Modifier.weight(1f)) {
                            Text(
                                text = tr("忽略 SSL 证书", "Ignore SSL certificates"),
                                style = MaterialTheme.typography.titleMedium,
                                fontWeight = FontWeight.Medium
                            )
                            Text(
                                text = if (ignoreSsl) tr("已开启：所有网络请求不校验证书（抓包用）", "On: all network requests skip certificate verification (for packet capture)") else tr("已关闭：正常校验证书", "Off: certificates verified normally"),
                                style = MaterialTheme.typography.bodyMedium,
                                color = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                        }
                        Switch(checked = ignoreSsl, onCheckedChange = { toggleIgnoreSsl() })
                    }
                    Spacer(modifier = Modifier.height(12.dp))
                    Text(
                        text = tr("开启后所有 API 与下载请求将忽略 SSL 证书校验，便于配合抓包调试。请勿在日常使用中开启，存在中间人攻击风险。", "When enabled, all API and download requests ignore SSL certificate verification for packet capture debugging. Do not enable for daily use; this exposes you to man-in-the-middle attacks."),
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    Spacer(modifier = Modifier.height(16.dp))
                    Button(
                        onClick = {
                            showDevMenu = false
                            // 调试用途：直接弹出更新弹窗（不判断是否已是最新版），预览弹窗 UI
                            scope.launch {
                                val release = runCatching {
                                    UpdateChecker.fetchLatestRelease(
                                        includePrerelease = ThemeController.acceptPrereleaseUpdate,
                                        context = context,
                                    )
                                }.getOrNull()
                                updateRelease = release ?: UpdateChecker.Release(
                                    tagName = tr("v${UpdateChecker.currentVersion(context)}（预览）", "v${UpdateChecker.currentVersion(context)} (preview)"),
                                    body = tr("这是调试预览弹窗，用于查看更新弹窗 UI（含镜像站下载按钮）。", "This is a debug preview dialog showing the update dialog UI (including the mirror download button)."),
                                    assets = emptyList(),
                                    publishedAt = ""
                                )
                            }
                        },
                        modifier = Modifier.fillMaxWidth()
                    ) { Text(tr("显示检查更新弹窗", "Show update check dialog")) }

                    Spacer(modifier = Modifier.height(12.dp))
                    // 直链输入框（可空）：留空则自动从最近任务里挑一条可用的。
                    // 任务存的是取链时刻的签名直链，网盘直链短时有效（如夸克约 3 小时）；
                    // 全部过期时诊断只会报"没有链接可用的任务" —— 此时可在此粘贴一条新直链。
                    OutlinedTextField(
                        value = diagUrlInput,
                        onValueChange = { diagUrlInput = it.trim() },
                        modifier = Modifier.fillMaxWidth(),
                        label = { Text(tr("诊断用直链（留空则用最近任务）", "Diagnostic direct link (leave empty to use recent task)")) },
                        placeholder = { Text(tr("粘贴一条当前有效的下载直链", "Paste a currently valid download link")) },
                        singleLine = true,
                        textStyle = MaterialTheme.typography.bodyMedium
                    )
                    Spacer(modifier = Modifier.height(8.dp))
                    Button(
                        onClick = {
                            showDevMenu = false
                            if (!diagRunning) {
                                // 状态由管理器更新，界面轮询显示；跑完会自动出现"查看结果"按钮。
                                //
                                // 【不再静默吞掉异常】原先写的是 `runCatching { ... }`，
                                // 于是任何异常（如曾出现的 NetworkOnMainThreadException）
                                // 都被无声丢弃 —— 用户只看到"什么都没发生"，无从判断原因。
                                // 这里至少把失败原因弹给用户。
                                scope.launch {
                                    runCatching { onConnectionDiagnose(diagUrlInput.takeIf { it.isNotBlank() }) }
                                        .onFailure { e ->
                                            SnackbarController.show(
                                                tr("诊断启动失败：${e.message ?: e::class.simpleName}", "Diagnostics failed to start: ${e.message ?: e::class.simpleName}")
                                            )
                                        }
                                }
                                SnackbarController.show(tr("连接数诊断已开始（约 1 分钟），跑完会提示", "Connection diagnostics started (about 1 minute); will notify when done"))
                            }
                        },
                        enabled = !diagRunning,
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Text(
                            if (diagRunning) tr("连接数诊断运行中…（约 1 分钟）", "Connection diagnostics running… (about 1 minute)")
                            else if (diagUrlInput.isNotBlank()) tr("连接数诊断（用上方直链）", "Connection diagnostics (use link above)")
                            else tr("连接数诊断（用最近任务）", "Connection diagnostics (use recent task)")
                        )
                    }
                    // 进度/完成状态：必须一直可见，用户才能知道"跑完了没有"。
                    diagStatus?.let { st ->
                        Spacer(modifier = Modifier.height(6.dp))
                        Text(
                            text = st,
                            style = MaterialTheme.typography.bodyMedium,
                            color = if (st.startsWith("❌")) MaterialTheme.colorScheme.error
                            else MaterialTheme.colorScheme.primary
                        )
                    }
                    Spacer(modifier = Modifier.height(6.dp))
                    Button(
                        onClick = {
                            showDevMenu = false
                            if (!diagRunning) {
                                scope.launch {
                                    runCatching { onConcurrentDiagnose() }
                                        .onFailure { e ->
                                            SnackbarController.show(
                                                tr("诊断启动失败：${e.message ?: e::class.simpleName}", "Diagnostics failed to start: ${e.message ?: e::class.simpleName}")
                                            )
                                        }
                                }
                                SnackbarController.show(tr("并发任务诊断已开始（约 1 分钟），跑完会提示", "Concurrent task diagnostics started (about 1 minute); will notify when done"))
                            }
                        },
                        enabled = !diagRunning,
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Text(if (diagRunning) tr("运行中…", "Running…") else tr("并发任务诊断（1/2/3 任务并行）", "Concurrent task diagnostics (1/2/3 parallel tasks)"))
                    }
                    Spacer(modifier = Modifier.height(6.dp))
                    Text(
                        text = tr("并发任务诊断看「多开任务能不能叠加速度」。", "Concurrent task diagnostics check whether running multiple tasks adds up speed.") +
                            tr("注意：本扫描固定每任务连接数，任务数增加时**总连接数也在增加**；", "Note: this scan keeps connections per task fixed; as tasks increase, **total connections increase**;") +
                            tr("判读会同时对照两者——增益与连接数同步＝提速来自连接；", "The verdict compares both — speed up with connections = speedup from connections;") +
                            tr("连接数涨而吞吐不动＝限速按 IP/账户（换来源才有用）。", "Connections rise but throughput stays flat = per-IP/account throttling (change source to help)."),
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    Spacer(modifier = Modifier.height(6.dp))
                    Button(
                        onClick = { showDevMenu = false; showDiagResultDialog = true },
                        enabled = diagResult != null,
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Text(if (diagResult == null) tr("查看上次诊断结果（暂无）", "View last diagnostics result (none)") else tr("查看/分享上次诊断结果", "View/share last diagnostics result"))
                    }
                    Spacer(modifier = Modifier.height(6.dp))
                    Text(
                        text = tr("只改连接数、每档只跑 15 秒即取消，不会下完整个文件。", "Changes only connection count, cancels after 15 seconds per step; never downloads the whole file.") +
                            tr("结果用于判断服务器是「每连接限速」还是「按 IP 聚合限速」还是「对并发有惩罚」。", "The result tells whether the server throttles per connection, aggregates by IP, or penalizes concurrency.") +
                            tr("结果会同时落到文件与日志里。", "Results are also written to a file and logs."),
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
            },
            confirmButton = {
                TextButton(onClick = { showDevMenu = false }) { Text(tr("关闭", "Close")) }
            }
        )
    }

    // 连接数诊断结果：可选择复制、可直接分享（发给别人/发给自己都行）
    if (showDiagResultDialog) {
        val text = diagResult ?: tr("(暂无结果)", "(No results yet)")
        AlertDialog(
            onDismissRequest = { showDiagResultDialog = false },
            title = { Text(tr("连接数诊断结果", "Connection diagnostics result")) },
            text = {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .heightIn(max = 420.dp)
                        .verticalScroll(rememberScrollState())
                ) {
                    Text(
                        text = text,
                        style = MaterialTheme.typography.bodyMedium,
                        modifier = Modifier.fillMaxWidth()
                    )
                }
            },
            confirmButton = {
                Row {
                    TextButton(onClick = {
                        val cm = context.getSystemService(android.content.Context.CLIPBOARD_SERVICE)
                            as android.content.ClipboardManager
                        cm.setPrimaryClip(android.content.ClipData.newPlainText(tr("连接数诊断", "Connection diagnostics"), text))
                        SnackbarController.show(tr("已复制诊断结果", "Diagnostics result copied"))
                    }) { Text(tr("复制", "Copy")) }
                    TextButton(onClick = {
                        val send = android.content.Intent(android.content.Intent.ACTION_SEND).apply {
                            type = "text/plain"
                            putExtra(android.content.Intent.EXTRA_SUBJECT, tr("拾云 · 连接数诊断结果", "Shiyun · Connection diagnostics result"))
                            putExtra(android.content.Intent.EXTRA_TEXT, text)
                        }
                        runCatching {
                            context.startActivity(
                                android.content.Intent.createChooser(send, tr("分享诊断结果", "Share diagnostics result"))
                            )
                        }
                    }) { Text(tr("分享", "Share")) }
                    TextButton(onClick = { showDiagResultDialog = false }) { Text(tr("关闭", "Close")) }
                }
            }
        )
    }

    // 检查更新结果弹窗（发现新版本时展示，下载走系统浏览器）
    updateRelease?.let { release ->
        UpdateDialog(
            currentVersion = UpdateChecker.currentVersion(context),
            release = release,
            onDownload = {
                updateRelease = null
                val apk = UpdateChecker.selectApk(release, Build.SUPPORTED_ABIS.toList())
                if (apk != null) {
                    val deltaAvailable = UpdateChecker.selectDeltaPatch(release, apk, UpdateChecker.currentVersion(context)) != null
                    val plan = UpdateChecker.buildDownloadPlan(release, apk, preferGhProxy = false)
                    if (deltaAvailable) {
                        com.yunget.app.data.update.DeltaUpdateCoordinator.start(
                            context = context,
                            release = release,
                            targetApk = apk,
                            preferGhProxy = false,
                            onFallbackFullApk = { reason ->
                                SnackbarController.show(tr("增量更新未命中（$reason），已自动回退下载完整安装包", "Incremental update missed ($reason); fall back to full package download"))
                                onDownloadUpdateApk(plan.primaryUrl, apk.name, plan.fallbackUrl, plan.altSources, plan.expectedSha256)
                            },
                        )
                    } else {
                        onDownloadUpdateApk(plan.primaryUrl, apk.name, plan.fallbackUrl, plan.altSources, plan.expectedSha256)
                        SnackbarController.show(tr("已加入下载 ${apk.name}", "Added to downloads: ${apk.name}"))
                    }
                } else {
                    val hasAnyApk = release.assets.any { it.name.endsWith(".apk", ignoreCase = true) }
                    SnackbarController.show(if (hasAnyApk) tr("当前设备架构暂无匹配 APK", "No matching APK for this device architecture") else tr("未找到 APK 下载链接", "No APK download link found"))
                }
            },
            onDownloadMirror = {
                updateRelease = null
                val apk = UpdateChecker.selectApk(release, Build.SUPPORTED_ABIS.toList())
                if (apk != null) {
                    val deltaAvailable = UpdateChecker.selectDeltaPatch(release, apk, UpdateChecker.currentVersion(context)) != null
                    val plan = UpdateChecker.buildDownloadPlan(release, apk, preferGhProxy = true)
                    if (deltaAvailable) {
                        com.yunget.app.data.update.DeltaUpdateCoordinator.start(
                            context = context,
                            release = release,
                            targetApk = apk,
                            preferGhProxy = true,
                            onFallbackFullApk = { reason ->
                                SnackbarController.show(tr("增量更新未命中（$reason），已自动回退镜像站下载完整安装包", "Incremental update missed ($reason); fall back to mirror full package download"))
                                onDownloadUpdateApk(plan.primaryUrl, apk.name, plan.fallbackUrl, plan.altSources, plan.expectedSha256)
                            },
                        )
                    } else {
                        onDownloadUpdateApk(plan.primaryUrl, apk.name, plan.fallbackUrl, plan.altSources, plan.expectedSha256)
                        SnackbarController.show(tr("已通过镜像站加入下载 ${apk.name}", "Added via mirror: ${apk.name}"))
                    }
                } else {
                    val hasAnyApk = release.assets.any { it.name.endsWith(".apk", ignoreCase = true) }
                    SnackbarController.show(if (hasAnyApk) tr("当前设备架构暂无匹配 APK", "No matching APK for this device architecture") else tr("未找到 APK 下载链接", "No APK download link found"))
                }
            },
            onLater = { updateRelease = null },
            onIgnore = {
                context.getSharedPreferences("yunget_prefs", android.content.Context.MODE_PRIVATE)
                    .edit()
                    .putString("ignored_version", release.tagName)
                    .apply()
                updateRelease = null
            }
        )
    }

    // 线程数选择弹窗
    if (showThreadsDialog) {
        val threadColumns = if (LocalDensity.current.fontScale > 1.2f) 1 else 2
        AlertDialog(
            onDismissRequest = { showThreadsDialog = false },
            title = { Text(tr("下载线程数", "Download threads")) },
            text = {
                Column(Modifier.verticalScroll(rememberScrollState())) {
                    Text(
                        text = ThreadCountAdvice.dialogNote(shownThreads, supports512),
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    Spacer(modifier = Modifier.height(8.dp))
                    // 两列网格：10 个选项 5 行一屏可见，无需滑动就知道有哪些档位；
                    // 仍保留限高 + 滚动，横屏/矮屏时兜底
                    Column(
                        modifier = Modifier
                            .fillMaxWidth()
                            .heightIn(max = 320.dp)
                            .verticalScroll(rememberScrollState())
                    ) {
                        val options = if (supports512) {
                            threadOptions + SettingsRepository.MAX_DOWNLOAD_THREADS
                        } else threadOptions
                        options.chunked(threadColumns).forEach { rowValues ->
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                rowValues.forEach { value ->
                                    RadioThreadRow(
                                        value = value,
                                        threads = shownThreads,
                                        onSelect = { v ->
                                            threads = v
                                            onThreadsChange(v)
                                            showThreadsDialog = false
                                        },
                                        modifier = Modifier.weight(1f)
                                    )
                                }
                                // 奇数个时补空占位，保持两列对齐
                                if (threadColumns == 2 && rowValues.size == 1) Spacer(modifier = Modifier.weight(1f))
                            }
                        }
                    }
                }
            },
            confirmButton = {
                TextButton(onClick = {
                    showThreadsDialog = false
                    providerSafeCapEnabled = settingsRepo.providerSafeCapEnabled
                    providerThreadOverrides = settingsRepo.providerThreadOverrides
                    showProviderConcurrencyDialog = true
                }) { Text(tr("分网盘快捷调节", "Per-drive quick adjustment")) }
            },
            dismissButton = {
                TextButton(onClick = { showThreadsDialog = false }) { Text(tr("关闭", "Close")) }
            }
        )
    }

    if (showProviderConcurrencyDialog) {
        com.yunget.app.ui.components.ProviderConcurrencyQuickDialog(
            globalConnections = shownThreads,
            maxAllowedConnections = if (supports512) SettingsRepository.MAX_DOWNLOAD_THREADS else SettingsRepository.COMPAT_DOWNLOAD_THREADS,
            safeCapEnabled = providerSafeCapEnabled,
            overrides = providerThreadOverrides,
            onSafeCapEnabledChange = { enabled ->
                providerSafeCapEnabled = enabled
                settingsRepo.providerSafeCapEnabled = enabled
            },
            onOverrideChange = { key, value ->
                val next = providerThreadOverrides.toMutableMap()
                if (value == null) next.remove(key) else next[key] = value
                providerThreadOverrides = next
                settingsRepo.providerThreadOverrides = next
            },
            onResetAll = {
                providerSafeCapEnabled = true
                providerThreadOverrides = emptyMap()
                settingsRepo.providerSafeCapEnabled = true
                settingsRepo.providerThreadOverrides = emptyMap()
                SnackbarController.show(tr("已恢复全部分网盘默认安全并发", "All per-drive safe concurrency limits restored"))
            },
            onDismiss = { showProviderConcurrencyDialog = false },
        )
    }

    // 导出网盘认证弹窗（AES 加密密码 + 导出范围）
    if (showWebDavDialog) {
        val bookmarkDao = remember(context) { com.yunget.app.data.db.AppDatabase.get(context).bookmarkDao() }
        WebDavBackupDialog(
            onDismiss = { showWebDavDialog = false },
            exportSnapshot = {
                com.yunget.app.data.backup.AndroidWebDavSync.exportSnapshot(backupManager, settingsRepo, bookmarkDao)
            },
            restoreSnapshot = { snapshot ->
                val restored = com.yunget.app.data.backup.AndroidWebDavSync.restoreSnapshot(
                    snapshot, backupManager, settingsRepo, bookmarkDao
                )
                withContext(Dispatchers.Main) {
                    threads = settingsRepo.downloadThreads
                    onThreadsChange(settingsRepo.downloadThreads)
                    providerSafeCapEnabled = settingsRepo.providerSafeCapEnabled
                    providerThreadOverrides = settingsRepo.providerThreadOverrides
                    downloadDirUri = settingsRepo.downloadDirUri
                    ignoreSsl = settingsRepo.ignoreSslCert
                    engineChoice = settingsRepo.downloadEngine
                    mirrorDraft = settingsRepo.githubMirrorPrefix.orEmpty()
                    com.yunget.app.ui.components.RemoteImageLoader.mirrorPrefix = settingsRepo.githubMirrorPrefix
                    maxConcurrent = settingsRepo.maxConcurrentDownloads
                    speedLimitBps = settingsRepo.downloadSpeedLimit
                    retryCount = settingsRepo.downloadRetryCount
                    autoCategorize = settingsRepo.autoCategorizeDownloads
                    conflictPolicy = settingsRepo.fileConflictPolicy
                    autoResolveOnPaste = settingsRepo.autoResolveOnPaste
                    dohUrl = settingsRepo.dohUrl
                    keepLocked = settingsRepo.keepDownloadWhenLocked
                    showSpeed = settingsRepo.notificationShowSpeed
                    onAccountsRestored()
                }
                restored
            },
            initialUrl = settingsRepo.webdavUrl,
            initialUser = settingsRepo.webdavUser,
            onRememberEndpoint = { u, usr ->
                settingsRepo.webdavUrl = u
                settingsRepo.webdavUser = usr
            },
        )
    }

    if (showExportAuthDialog) {
        ExportAuthDialog(
            onDismiss = { showExportAuthDialog = false },
            onConfirm = { password, onlyLoggedIn ->
                showExportAuthDialog = false
                scope.launch {
                    val content = runCatching {
                        withContext(Dispatchers.IO) { backupManager.export(password, onlyLoggedIn) }
                    }.getOrNull()
                    if (content == null) {
                        SnackbarController.show(tr("导出失败", "Export failed"))
                        return@launch
                    }
                    val encrypted = true
                    val saved = withContext(Dispatchers.IO) {
                        backupManager.saveToDownloads(context, content, encrypted)
                    }
                    SnackbarController.show(
                        if (saved) {
                            if (encrypted) tr("已加密导出到下载目录", "Exported encrypted to download folder") else tr("已导出到下载目录", "Exported to download folder")
                        } else {
                            tr("导出失败", "Export failed")
                        }
                    )
                }
            }
        )
    }

    // 导入加密备份弹窗（解密密码）
    if (showImportAuthDialog) {
        ImportAuthDialog(
            onDismiss = {
                showImportAuthDialog = false
                pendingImportContent = null
            },
            onConfirm = { password ->
                showImportAuthDialog = false
                val content = pendingImportContent
                pendingImportContent = null
                if (content != null) {
                    scope.launch {
                        val count = try {
                            withContext(Dispatchers.IO) { backupManager.import(content, password) }
                        } catch (e: javax.crypto.AEADBadTagException) {
                            SnackbarController.show(tr("密码错误，解密失败", "Wrong password; decryption failed"))
                            return@launch
                        } catch (e: Exception) {
                            SnackbarController.show(tr("导入失败：${e.message}", "Import failed: ${e.message}"))
                            return@launch
                        }
                        onAccountsRestored()
                        SnackbarController.show(tr("已恢复 $count 个平台的认证信息", "Restored credentials for $count providers"))
                    }
                }
            }
        )
    }

    // 最大同时下载任务数

    if (showConcurrencyDialog) {
        val options = listOf(1, 2, 3, 5, 8)
        AlertDialog(
            onDismissRequest = { showConcurrencyDialog = false },
            title = { Text(tr("最大同时下载任务数", "Max concurrent downloads")) },
            text = {
                Column(Modifier.verticalScroll(rememberScrollState())) {
                    options.forEach { v ->
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            RadioButton(
                                selected = maxConcurrent == v,
                                onClick = {
                                    maxConcurrent = v
                                    settingsRepo.maxConcurrentDownloads = v
                                    showConcurrencyDialog = false
                                }
                            )
                            Spacer(modifier = Modifier.width(8.dp))
                            Text(tr("同时下载 $v 个任务", "Download $v tasks simultaneously"), style = MaterialTheme.typography.bodyMedium)
                        }
                    }
                }
            },
            confirmButton = {
                TextButton(onClick = { showConcurrencyDialog = false }) { Text(tr("取消", "Cancel")) }
            }
        )
    }

    // 下载速度限制：预设档位 + 自定义（KB/s）
    if (showSpeedDialog) {
        val presets = listOf(0L, 1L * 1024 * 1024, 2L * 1024 * 1024, 5L * 1024 * 1024, 10L * 1024 * 1024)
        // 弹窗内临时选择（不立即写设置）：null=未操作，-1=自定义，其余=预设值
        var tempSelected by remember { mutableStateOf<Long?>(null) }
        // 自定义输入：打开时若当前是自定义档位，带出原值（重新打开保留）
        var customKb by remember {
            mutableStateOf(
                if (speedLimitBps > 0 && speedLimitBps !in presets) (speedLimitBps / 1024).toString() else ""
            )
        }
        val effective = tempSelected ?: speedLimitBps
        // 自定义选中态：显式识别「-1=自定义」哨兵；未操作时按当前值是否为自定义档位判断
        val isCustom = when {
            tempSelected == -1L -> true
            tempSelected == null -> speedLimitBps > 0 && speedLimitBps !in presets
            else -> false
        }
        AlertDialog(
            onDismissRequest = { showSpeedDialog = false },
            title = { Text(tr("下载速度限制", "Download speed limit")) },
            text = {
                Column(Modifier.verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                    presets.forEach { v ->
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            RadioButton(
                                selected = !isCustom && effective == v,
                                onClick = { tempSelected = v }
                            )
                            Spacer(modifier = Modifier.width(8.dp))
                            Text(
                                text = if (v == 0L) tr("不限速", "Unlimited") else speedLimitText(v),
                                style = MaterialTheme.typography.bodyMedium
                            )
                        }
                    }
                    // 自定义档位：点击单选即可选中（进入自定义模式）
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        RadioButton(
                            selected = isCustom,
                            onClick = {
                                tempSelected = -1L
                                // 当前已是自定义值时带出原值，便于修改
                                if (speedLimitBps > 0 && speedLimitBps !in presets && customKb.isBlank()) {
                                    customKb = (speedLimitBps / 1024).toString()
                                }
                            }
                        )
                        Spacer(modifier = Modifier.width(8.dp))
                        OutlinedTextField(
                            value = customKb,
                            onValueChange = {
                                customKb = it.filter(Char::isDigit).take(6)
                                // 输入即视为选择自定义
                                tempSelected = -1L
                            },
                            modifier = Modifier.weight(1f),
                            label = { Text(tr("自定义 KB/s", "Custom KB/s")) },
                            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number),
                            singleLine = true
                        )
                    }
                }
            },
            confirmButton = {
                TextButton(
                    onClick = {
                        // 以当前选中项为准：选自定义则应用输入；选预设则应用预设值
                        if (isCustom) {
                            val kb = customKb.toLongOrNull()?.coerceAtLeast(1L)
                            if (kb != null) {
                                speedLimitBps = kb * 1024
                                settingsRepo.downloadSpeedLimit = kb * 1024
                            }
                            // 自定义输入为空：保持原值
                        } else if (tempSelected != null) {
                            val v = tempSelected ?: speedLimitBps
                            speedLimitBps = v
                            settingsRepo.downloadSpeedLimit = v
                        }
                        // 未做任何选择：保持当前值
                        showSpeedDialog = false
                    }
                ) { Text(tr("确定", "OK")) }
            },
            dismissButton = {
                TextButton(onClick = { showSpeedDialog = false }) { Text(tr("取消", "Cancel")) }
            }
        )
    }

    // 失败自动重试次数
    if (showRetryDialog) {
        val options = listOf(0, 1, 2, 3, 5, 8, 10)
        AlertDialog(
            onDismissRequest = { showRetryDialog = false },
            title = { Text(tr("失败自动重试", "Auto-retry on failure")) },
            text = {
                Column(Modifier.verticalScroll(rememberScrollState())) {
                    options.forEach { v ->
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            RadioButton(
                                selected = retryCount == v,
                                onClick = {
                                    retryCount = v
                                    settingsRepo.downloadRetryCount = v
                                    showRetryDialog = false
                                }
                            )
                            Spacer(modifier = Modifier.width(8.dp))
                            Text(
                                text = if (v == 0) tr("不自动重试", "Do not auto-retry") else tr("失败后自动重试 $v 次", "Auto-retry $v times on failure"),
                                style = MaterialTheme.typography.bodyMedium
                            )
                        }
                    }
                }
            },
            confirmButton = {
                TextButton(onClick = { showRetryDialog = false }) { Text(tr("取消", "Cancel")) }
            }
        )
    }

    // 自定义 DNS over HTTPS：预设公共 DoH + 自定义 URL
    // 「自动」用哨兵值表示（不是合法 URL，故不会与自定义输入冲突）。
    // 存进 settings 后由下载管理器翻译成 DnsMode.Auto。

    if (showDohDialog) {
        val presets = listOf(
            "" to tr("不使用（系统 DNS）", "None (system DNS)"),
            AUTO_DOH to tr("自动（推荐：并发探测最快的公共 DoH）", "Auto (recommended: race public DoH)"),
            "https://dns.alidns.com/dns-query" to tr("阿里 DoH（国内快）", "Ali DoH (fast in China)"),
            "https://doh.pub/dns-query" to tr("腾讯 DoH（国内快）", "Tencent DoH (fast in China)"),
            "https://dns.google/dns-query" to tr("Google DoH（境外）", "Google DoH (outside China)"),
            "https://cloudflare-dns.com/dns-query" to tr("Cloudflare DoH（境外）", "Cloudflare DoH (outside China)"),
        )
        // -1 = 自定义档位哨兵；null = 未操作
        var tempPick by remember { mutableStateOf<Int?>(null) }
        var dohError by remember { mutableStateOf<String?>(null) }
        var customUrl by remember {
            mutableStateOf(
                if (dohUrl != null && presets.none { it.first == dohUrl }) dohUrl.orEmpty() else ""
            )
        }
        val isCustom = when {
            tempPick == -1 -> true
            tempPick == null -> dohUrl != null && presets.none { it.first == dohUrl }
            else -> false
        }
        AlertDialog(
            onDismissRequest = { showDohDialog = false },
            title = { Text(tr("自定义 DNS (DoH)", "Custom DNS (DoH)")) },
            text = {
                Column(Modifier.verticalScroll(rememberScrollState())) {
                    Text(
                        text = tr("下载请求改用加密 DNS 解析域名，可绕过本地 DNS 污染、提升解析速度。仅影响下载引擎，不影响其他应用。", "Use encrypted DNS for download host resolution to bypass local DNS poisoning and speed up resolution. Affects only the download engine, not other apps."),
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    Spacer(modifier = Modifier.height(8.dp))
                    presets.forEach { (url, label) ->
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            RadioButton(
                                selected = when {
                                    tempPick != null -> tempPick == presets.indexOfFirst { it.first == url }
                                    else -> (dohUrl ?: "") == url && !isCustom
                                },
                                onClick = {
                                    dohError = null
                                    tempPick = presets.indexOfFirst { it.first == url }
                                }
                            )
                            Spacer(modifier = Modifier.width(8.dp))
                            Text(label, style = MaterialTheme.typography.bodyMedium)
                        }
                    }
                    // 选中「自动」时才显示各端点延迟：让用户直观看到"自动"到底选了谁、有多快
                    val autoSelected = (tempPick?.let { presets.getOrNull(it)?.first } ?: dohUrl) == AUTO_DOH
                    if (autoSelected) {
                        DohLatencyPanel()
                    }
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        RadioButton(
                            selected = isCustom,
                            onClick = {
                                dohError = null
                                tempPick = -1
                            }
                        )
                        Spacer(modifier = Modifier.width(8.dp))
                        OutlinedTextField(
                            value = customUrl,
                            onValueChange = {
                                dohError = null
                                customUrl = it.trim()
                                tempPick = -1
                            },
                            modifier = Modifier.weight(1f),
                            label = { Text(tr("自定义 DoH URL", "Custom DoH URL")) },
                            placeholder = { Text("https://…/dns-query") },
                            isError = dohError != null,
                            singleLine = true
                        )
                    }
                    dohError?.let { msg ->
                        Spacer(modifier = Modifier.height(6.dp))
                        Text(
                            text = msg,
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.error
                        )
                    }
                }
            },
            confirmButton = {
                TextButton(
                    onClick = {
                        val pick = tempPick
                        when {
                            // 选中某个预设
                            pick != null && pick >= 0 -> {
                                dohUrl = presets[pick].first.ifBlank { null }
                                settingsRepo.dohUrl = dohUrl
                                showDohDialog = false
                            }
                            // 自定义（含已处于自定义态时点确定）
                            pick == -1 || (pick == null && isCustom) -> {
                                val trimmed = customUrl.trim()
                                if (!trimmed.startsWith("https://", ignoreCase = true) || trimmed.length <= "https://".length) {
                                    val msg = tr("自定义 DoH 地址必须以 https:// 开头", "Custom DoH address must start with https://")
                                    dohError = msg
                                    SnackbarController.show(msg)
                                } else {
                                    dohUrl = trimmed
                                    settingsRepo.dohUrl = trimmed
                                    showDohDialog = false
                                }
                            }
                            // 未操作：保持现值
                            else -> showDohDialog = false
                        }
                    }
                ) { Text(tr("确定", "OK")) }
            },
            dismissButton = {
                TextButton(onClick = { showDohDialog = false }) { Text(tr("取消", "Cancel")) }
            }
        )
    }

    // 锁屏保持下载：引导加入「忽略电池优化」白名单
    if (showBatteryDialog) {
        AlertDialog(
            onDismissRequest = { showBatteryDialog = false },
            title = { Text(tr("保持后台下载", "Keep downloading in background")) },
            text = {
                Text(
                    text = tr("为确保锁屏后下载不中断，建议将拾云加入「忽略电池优化」白名单。是否前往系统设置？", "To keep downloads running when the screen is locked, add Shiyun to the battery optimization allowlist. Open system settings?"),
                    style = MaterialTheme.typography.bodyMedium
                )
            },
            confirmButton = {
                TextButton(
                    onClick = {
                        showBatteryDialog = false
                        runCatching {
                            context.startActivity(
                                Intent(
                                    Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                                    Uri.parse("package:${context.packageName}")
                                )
                            )
                        }
                    }
                ) { Text(tr("前往设置", "Open settings")) }
            },
            dismissButton = {
                TextButton(onClick = { showBatteryDialog = false }) { Text(tr("暂不", "Not now")) }
            }
        )
    }

    if (showGitHubTokenDialog) {
        com.yunget.app.ui.components.GitHubTokenDialog(
            onDismiss = { showGitHubTokenDialog = false },
            onChanged = { hasGitHubToken = com.yunget.app.data.network.GitHubTokenStore.hasToken(context) },
        )
    }

    // GitHub 镜像前缀编辑：作用于更新检查与远程图片（支持页赞赏码、README 图片）。
    if (showMirrorDialog) {
        GitHubMirrorDialog(
            initial = mirrorDraft,
            onDismiss = { showMirrorDialog = false },
            onSave = { value ->
                // 镜像前缀必须是 http/https。
                // 这里**只校验不猜**：非法就退回原值并告知，不做静默修正。
                val trimmed = value.trim()
                if (trimmed.isNotEmpty()) {
                    val scheme = trimmed.substringBefore(':', "").lowercase()
                    if (scheme != "http" && scheme != "https") {
                        SnackbarController.show(tr("镜像前缀必须是 http/https 地址", "Mirror prefix must be an http/https address"))
                        return@GitHubMirrorDialog
                    }
                }
                val normalized = trimmed.ifEmpty { null }
                settingsRepo.githubMirrorPrefix = normalized
                com.yunget.app.ui.components.RemoteImageLoader.mirrorPrefix = normalized
                mirrorDraft = trimmed
                showMirrorDialog = false
                SnackbarController.show(
                    if (trimmed.isEmpty()) tr("已取消镜像（直连）", "Mirror cleared (direct)") else tr("镜像已设为：$trimmed", "Mirror set to: $trimmed")
                )
            },
        )
    }
}

/**
 * GitHub 镜像前缀编辑弹窗。
 *
 * 文案要说清两件容易误解的事：
 *  1. 它作用于**所有** GitHub 系地址（插件源、更新检查、图片），不只是插件；
 *  2. 换镜像**不影响校验** —— 插件照验 SHA-256 与签名（否则用户会以为这是个能绕验签的开关）。
 */
@Composable
private fun GitHubMirrorDialog(
    initial: String,
    onDismiss: () -> Unit,
    onSave: (String) -> Unit,
) {
    var draft by remember(initial) { mutableStateOf(initial) }
    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text(tr("GitHub 网络镜像", "GitHub mirror")) },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Text(
                    text = tr("国内直连 raw.githubusercontent.com 经常取不到内容。填一个镜像前缀后，", "Direct access to raw.githubusercontent.com often fails in China. After setting a mirror prefix,") +
                        tr("插件源、插件图片与应用更新会先走镜像、失败再回退直连。", "plugin sources, plugin images and app updates try the mirror first, then fall back to direct."),
                    style = MaterialTheme.typography.bodyMedium,
                )
                OutlinedTextField(
                    value = draft,
                    onValueChange = { draft = it },
                    label = { Text(tr("镜像前缀（留空 = 直连）", "Mirror prefix (empty = direct)")) },
                    placeholder = { Text("https://gh.example.com/") },
                    singleLine = true,
                    modifier = Modifier.fillMaxWidth(),
                )
                Text(
                    text = tr("镜像只负责分发：取回的内容照验 SHA-256 与签名，换镜像不会让没验签的插件装得上。", "The mirror only distributes content: fetched content is still verified by SHA-256 and signature, so a mirror cannot install an unverified plugin.") +
                        tr("它只对 GitHub 系地址生效，其它图床不受影响。", "It only applies to GitHub addresses; other image hosts are unaffected."),
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
            }
        },
        confirmButton = {
            TextButton(onClick = { onSave(draft) }) { Text(tr("保存", "Save")) }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) { Text(tr("取消", "Cancel")) }
        },
    )
}

/** 导出网盘认证弹窗：AES 加密密码 + 导出范围（仅已登录 / 全部绑定） */
@Composable
private fun ExportAuthDialog(
    onDismiss: () -> Unit,
    onConfirm: (password: String, onlyLoggedIn: Boolean) -> Unit
) {
    var password by remember { mutableStateOf("") }
    var onlyLoggedIn by remember { mutableStateOf(true) }
    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text(tr("导出网盘认证", "Export drive credentials")) },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
                Text(
                    text = tr("设置至少 8 位密码对认证文件进行 AES 加密。密码请务必牢记，丢失无法找回。", "Set a password of at least 8 characters to AES-encrypt the credential file. Remember it; if lost it cannot be recovered."),
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
                OutlinedTextField(
                    value = password,
                    onValueChange = { password = it },
                    modifier = Modifier.fillMaxWidth(),
                    label = { Text(tr("加密密码（至少 8 位）", "Encryption password (at least 8 characters)")) },
                    visualTransformation = PasswordVisualTransformation(),
                    keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Password),
                    singleLine = true
                )
                Text(
                    text = tr("导出范围", "Export scope"),
                    style = MaterialTheme.typography.labelMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    RadioButton(
                        selected = onlyLoggedIn,
                        onClick = { onlyLoggedIn = true }
                    )
                    Spacer(modifier = Modifier.width(8.dp))
                    Text(tr("仅导出当前已登录的网盘", "Only export currently signed-in drives"), style = MaterialTheme.typography.bodyMedium)
                }
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    RadioButton(
                        selected = !onlyLoggedIn,
                        onClick = { onlyLoggedIn = false }
                    )
                    Spacer(modifier = Modifier.width(8.dp))
                    Text(tr("导出全部绑定的网盘", "Export all linked drives"), style = MaterialTheme.typography.bodyMedium)
                }
            }
        },
        confirmButton = {
            Button(
                onClick = { onConfirm(password, onlyLoggedIn) },
                enabled = password.length >= 8
            ) { Text(tr("导出", "Export")) }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) { Text(tr("取消", "Cancel")) }
        }
    )
}

/** 导入加密备份弹窗：输入解密密码 */
@Composable
private fun ImportAuthDialog(
    onDismiss: () -> Unit,
    onConfirm: (password: String) -> Unit
) {
    var password by remember { mutableStateOf("") }
    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text(tr("导入网盘认证", "Import drive credentials")) },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
                Text(
                    text = tr("该备份文件已加密，请输入导出时设置的密码进行解密。", "This backup is encrypted. Enter the password set during export to decrypt it."),
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
                OutlinedTextField(
                    value = password,
                    onValueChange = { password = it },
                    modifier = Modifier.fillMaxWidth(),
                    label = { Text(tr("解密密码", "Decryption password")) },
                    visualTransformation = PasswordVisualTransformation(),
                    keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Password),
                    singleLine = true
                )
            }
        },
        confirmButton = {
            Button(
                onClick = { onConfirm(password) },
                enabled = password.isNotBlank()
            ) { Text(tr("解密并导入", "Decrypt & import")) }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) { Text(tr("取消", "Cancel")) }
        }
    )
}

@Composable
private fun SettingsOverview(threads: Int, concurrent: Int, engineName: String, onEngine: () -> Unit) {
    val ui = LocalUiMetrics.current
    Surface(
        onClick = onEngine,
        modifier = Modifier.fillMaxWidth(),
        shape = MaterialTheme.shapes.large,
        color = MaterialTheme.colorScheme.primaryContainer,
        contentColor = MaterialTheme.colorScheme.onPrimaryContainer,
    ) {
        Row(
            modifier = Modifier.fillMaxWidth().padding(horizontal = ui.space(13.dp), vertical = ui.space(11.dp)),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            Surface(
                modifier = Modifier.size(34.dp),
                shape = RoundedCornerShape(10.dp),
                color = MaterialTheme.colorScheme.surface,
            ) {
                Box(contentAlignment = Alignment.Center) {
                    Icon(
                        Icons.Outlined.Memory,
                        contentDescription = null,
                        modifier = Modifier.size(19.dp),
                        tint = MaterialTheme.colorScheme.primary,
                    )
                }
            }
            Column(modifier = Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                Text(
                    engineName,
                    style = MaterialTheme.typography.titleMedium,
                    fontWeight = FontWeight.SemiBold,
                )
                Text(tr("并发 $concurrent 项 · 每项 $threads 连接", "$concurrent concurrent · $threads connections each"),
                    style = MaterialTheme.typography.bodySmall)
            }
            Icon(Icons.Outlined.ChevronRight, contentDescription = null)
        }
    }
}

@Composable
private fun SettingsQuickActions(
    onTheme: () -> Unit,
    onLogs: () -> Unit,
) {
    Row(
        modifier = Modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.spacedBy(8.dp),
    ) {
        SettingsQuickAction(Icons.Outlined.Palette, tr("主题外观", "Theme & Appearance"), onTheme, Modifier.weight(1f))
        SettingsQuickAction(Icons.AutoMirrored.Outlined.ReceiptLong, tr("实时日志", "Live Logs"), onLogs, Modifier.weight(1f))
    }
}

@Composable
private fun SettingsQuickAction(
    icon: ImageVector,
    label: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val interactionSource = remember { MutableInteractionSource() }
    val pressed by interactionSource.collectIsPressedAsState()
    val scale by animateFloatAsState(
        targetValue = if (pressed) 0.96f else 1f,
        animationSpec = spatialFast(),
        label = "quickActionScale",
    )
    Surface(
        onClick = onClick,
        interactionSource = interactionSource,
        modifier = modifier
            .heightIn(min = 62.dp)
            .graphicsLayer {
                scaleX = scale
                scaleY = scale
            },
        shape = RoundedCornerShape(14.dp),
        color = MaterialTheme.colorScheme.surfaceContainerLow,
    ) {
        Column(
            modifier = Modifier.fillMaxWidth().padding(horizontal = 8.dp, vertical = 10.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(4.dp),
        ) {
            Icon(icon, contentDescription = null, modifier = Modifier.size(21.dp), tint = MaterialTheme.colorScheme.primary)
            Text(
                label,
                style = MaterialTheme.typography.labelMedium,
                color = MaterialTheme.colorScheme.onSurface,
                maxLines = 1,
            )
        }
    }
}

@Composable
private fun SettingsGroup(
    title: String,
    description: String,
    content: @Composable ColumnScope.() -> Unit,
) {
    SettingsSection(
        title,
        description.takeIf { com.yunget.app.ui.theme.LocalShowSettingDescriptions.current },
        LocalUiMetrics.current.space(8.dp),
        content,
    )
}

@Composable
private fun SettingsDivider() {
    HorizontalDivider(
        Modifier.padding(start = 50.dp, end = 16.dp),
        color = MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.35f),
    )
}

/** 生产设置行：常规尺寸使用 Material ListItem，大字下把说明和附加操作移到完整宽度。 */
@OptIn(ExperimentalFoundationApi::class)
@Composable
private fun SettingsItem(
    icon: ImageVector,
    title: String,
    description: String,
    onClick: () -> Unit,
    onLongClick: (() -> Unit)? = null,
    trailing: @Composable (() -> Unit)? = null,
    checked: Boolean? = null,
    valueText: String? = null,
) {
    val ui = LocalUiMetrics.current
    val supporting = com.yunget.app.ui.theme.settingSupportingText(
        description, valueText, com.yunget.app.ui.theme.LocalShowSettingDescriptions.current,
    )
    val interactionSource = remember { MutableInteractionSource() }
    val pressed by interactionSource.collectIsPressedAsState()
    val pressedBackground by animateColorAsState(
        targetValue = if (pressed) {
            MaterialTheme.colorScheme.primary.copy(alpha = 0.055f)
        } else {
            Color.Transparent
        },
        animationSpec = motionTween(120),
        label = "settingsRowPress",
    )
    BoxWithConstraints(Modifier.fillMaxWidth()) {
    val showDescriptions = com.yunget.app.ui.theme.LocalShowSettingDescriptions.current
    val inlineValue = !showDescriptions && !valueText.isNullOrBlank() && valueText.length <= 24 &&
        trailing == null && maxWidth >= 340.dp &&
        LocalDensity.current.fontScale * ui.fontScale <= 1.15f
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(12.dp))
            .background(pressedBackground)
            .semantics {
                if (checked != null) {
                    toggleableState = ToggleableState(checked)
                    stateDescription = if (checked) tr("已开启", "Enabled") else tr("已关闭", "Disabled")
                }
            }
            .combinedClickable(
                interactionSource = interactionSource,
                indication = ripple(),
                role = if (checked == null) Role.Button else Role.Switch,
                onClick = onClick,
                onLongClick = onLongClick,
            )
            .heightIn(min = if (supporting == null || inlineValue) 56.dp else 68.dp)
            .padding(horizontal = 16.dp, vertical = ui.space(10.dp)),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Icon(icon, contentDescription = null, modifier = Modifier.size(22.dp),
            tint = MaterialTheme.colorScheme.onSurfaceVariant)
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(3.dp)) {
            Text(title, style = MaterialTheme.typography.titleMedium)
            if (supporting != null && !inlineValue) {
                Text(
                    supporting, style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    maxLines = 2, overflow = androidx.compose.ui.text.style.TextOverflow.Ellipsis,
                )
            }
            if (showDescriptions && !valueText.isNullOrBlank() && valueText != supporting) {
                Text(valueText, style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.accentText, maxLines = 2,
                    overflow = androidx.compose.ui.text.style.TextOverflow.Ellipsis)
            }
        }
        if (inlineValue) Text(valueText.orEmpty(), Modifier.widthIn(max = 124.dp),
            style = MaterialTheme.typography.bodyMedium,
            color = MaterialTheme.colorScheme.onSurfaceVariant, maxLines = 1,
            overflow = androidx.compose.ui.text.style.TextOverflow.Ellipsis)
        if (trailing != null) trailing()
        else Icon(
            Icons.Outlined.ChevronRight,
            null,
            Modifier.size(20.dp),
            tint = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.72f),
        )
    }
    }
}

@Composable
private fun RadioThreadRow(value: Int, threads: Int, onSelect: (Int) -> Unit, modifier: Modifier = Modifier) {
    Row(
        modifier = modifier
            .heightIn(min = 48.dp)
            .clip(RoundedCornerShape(16.dp))
            .selectable(selected = threads == value, role = Role.RadioButton, onClick = { onSelect(value) })
            .padding(horizontal = 8.dp, vertical = 8.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(8.dp)
    ) {
        RadioButton(selected = threads == value, onClick = null, modifier = Modifier.size(24.dp))
        Text(tr("$value 线程", "$value threads"), style = MaterialTheme.typography.bodyLarge)
    }
}

/** 平板设置页左栏：分类导航（对应右侧 5 个设置分组）。 */
@Composable
private fun SettingsCategoryPane(
    selected: SettingsCategory,
    onSelect: (SettingsCategory) -> Unit,
    modifier: Modifier = Modifier,
) {
    val dark = MaterialTheme.colorScheme.background.luminance() < 0.5f
    val paneColor = if (dark) MaterialTheme.colorScheme.surfaceContainerLow else MaterialTheme.colorScheme.surfaceContainerLowest
    val dividerColor = MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.55f)
    Surface(
        modifier = modifier,
        shape = RoundedCornerShape(20.dp),
        color = paneColor,
        border = BorderStroke(1.dp, dividerColor),
    ) {
        LazyColumn(
            modifier = Modifier.fillMaxSize(),
            contentPadding = PaddingValues(
                start = 12.dp, end = 12.dp, top = 12.dp,
                bottom = LocalBottomBarClearance.current,
            ),
            verticalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            SettingsCategory.entries.forEach { category ->
                item(key = "settings_category_${category.name}") {
                    val isSelected = category == selected
                    Surface(
                        onClick = { onSelect(category) },
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(14.dp),
                        color = if (isSelected) {
                            MaterialTheme.colorScheme.primaryContainer.copy(alpha = 0.55f)
                        } else {
                            MaterialTheme.colorScheme.surfaceContainerLow
                        },
                        border = BorderStroke(
                            if (isSelected) 2.dp else 1.dp,
                            if (isSelected) MaterialTheme.colorScheme.primary else dividerColor,
                        ),
                    ) {
                        Row(
                            modifier = Modifier.fillMaxWidth().padding(horizontal = 12.dp, vertical = 14.dp),
                            verticalAlignment = Alignment.CenterVertically,
                        ) {
                            Text(
                                text = tr(category.zhTitle, category.enTitle),
                                style = MaterialTheme.typography.bodyMedium,
                                fontWeight = if (isSelected) FontWeight.SemiBold else FontWeight.Medium,
                                color = if (isSelected) {
                                    MaterialTheme.colorScheme.onPrimaryContainer
                                } else {
                                    MaterialTheme.colorScheme.onSurface
                                },
                            )
                        }
                    }
                }
            }
        }
    }
}

/** Screenshot Preview 使用真实生产分组与行，不实例化 Repository 或启动网络请求。 */
@Composable
internal fun SettingsPreviewContent() {
    val ui = LocalUiMetrics.current
    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        contentPadding = PaddingValues(ui.space(14.dp)),
        verticalArrangement = Arrangement.spacedBy(ui.space(14.dp))
    ) {
        item { SettingsOverview(threads = 32, concurrent = 3, engineName = "TurboDL", onEngine = {}) }
        item {
            SettingsQuickActions(
                onTheme = {},
                onLogs = {},
            )
        }
        item {
            SettingsGroup(tr("下载与引擎", "Downloads & Engine"), tr("保存位置、并发限速、引擎参数与自动安装", "Save location, concurrency, speed limits, engine options and auto-install")) {
                SettingsItem(Icons.Outlined.FolderOpen, tr("下载保存目录", "Download folder"), tr("系统默认 Download（点击自定义）", "System default Download (tap to customize)"), {}, valueText = "Download")
                SettingsDivider()
                SettingsItem(Icons.Outlined.Layers, tr("并发与速度限制", "Concurrency & speed limits"), tr("3 并发 · 32 线程 · 不限速 · 自动重试 3 次", "3 concurrent · 32 threads · Unlimited · Auto-retry 3 times"), {}, valueText = tr("3 并发 · 32 线程", "3 concurrent · 32 threads"))
                SettingsDivider()
                SettingsItem(Icons.Outlined.Memory, tr("TurboDL 下载引擎与高级参数", "TurboDL engine & advanced options"), tr("自适应分片、慢启动、连接预热与分网盘安全并发", "Adaptive chunking, slow start, connection warm-up and per-drive safe concurrency"), {}, valueText = "TurboDL")
                SettingsDivider()
                SettingsItem(Icons.Outlined.SystemUpdate, tr("APK 下载完成自动唤起安装", "Auto-install after APK download"), tr("仅在应用位于前台且校验通过时触发系统安装器", "Only opens the system installer when the app is in the foreground and verification passes"), {},
                    checked = true, trailing = { Switch(checked = true, onCheckedChange = null) })
            }
        }
        item {
            SettingsGroup(tr("解析与网络", "Resolver & network"), tr("插件扩展、剪贴板识别、镜像与域名解析", "Plugin extensions, clipboard detection, mirrors and DNS")) {
                SettingsItem(Icons.Outlined.Extension, tr("插件", "Plugins"), tr("已安装 3 · 已启用 3，支持自定义解析脚本", "3 installed · 3 enabled, supports custom resolver scripts"), {}, valueText = tr("已启用 3", "3 enabled"))
                SettingsDivider()
                SettingsItem(Icons.Outlined.ContentPaste, tr("自动识别剪贴板", "Detect links in clipboard"), tr("复制分享链接后自动提示解析", "Prompt to resolve after copying a share link"), {},
                    checked = true, trailing = { Switch(checked = true, onCheckedChange = null) })
                SettingsDivider()
                SettingsItem(Icons.Outlined.Dns, tr("GitHub 网络镜像与自定义 DNS", "GitHub mirror & custom DNS"), tr("自动镜像加速 · 系统默认 DoH", "Auto mirror acceleration · System default DoH"), {}, valueText = tr("自动 / 直连", "Auto / Direct"))
            }
        }
        item {
            SettingsGroup(tr("外观与后台", "Appearance & background"), tr("主题配色、缩略图、锁屏保活与进度通知", "Theme colors, thumbnails, lock-screen keep-alive and progress notifications")) {
                SettingsItem(Icons.Outlined.Palette, tr("主题、配色与列表显示", "Theme, colors & list display"), tr("动态色彩、深浅色、缩略图与紧凑度设置", "Dynamic color, light/dark, thumbnails and compactness"), {})
                SettingsDivider()
                SettingsItem(
                    icon = Icons.Outlined.Power, title = tr("锁屏后保持下载", "Keep downloading when locked"),
                    description = tr("维持网络连接，并可加入忽略电池优化名单", "Keeps the network connection alive and can join the battery optimization allowlist"), onClick = {},
                    checked = true, trailing = { Switch(checked = true, onCheckedChange = null) }
                )
                SettingsDivider()
                SettingsItem(
                    icon = Icons.Outlined.Notifications, title = tr("通知栏下载进度", "Download progress notification"),
                    description = tr("实时显示进度条与当前传输速率", "Shows live progress bar and current transfer speed"), onClick = {},
                    checked = true, trailing = { Switch(checked = true, onCheckedChange = null) }
                )
            }
        }
        item {
            SettingsGroup(tr("备份、迁移与更新", "Backup, Migration & Updates"), tr("大版本升级准备、WebDAV 加密同步与低打扰更新", "Major upgrade prep, WebDAV encrypted sync and quiet updates")) {
                SettingsItem(Icons.Outlined.Backup, tr("升级自检与本地快照", "Upgrade check & local snapshot"), tr("历史核对、目录修复、不含凭证的快照导出与回退", "History check, folder repair, credential-free snapshot export and rollback"), {})
                SettingsDivider()
                SettingsItem(Icons.Outlined.Restore, tr("网盘认证与 WebDAV 加密备份", "Drive credentials & WebDAV encrypted backup"), tr("使用口令加密备份与跨设备恢复登录态", "Passphrase-encrypted backup and cross-device sign-in restore"), {})
                SettingsDivider()
                SettingsItem(Icons.Outlined.SystemUpdate, tr("检查更新与低打扰提醒", "Update check & quiet reminders"), tr("支持提醒频率、时段、跳过本版与测试版退出指引", "Reminder frequency, time window, skip this version and beta exit guidance"), {})
            }
        }
        item {
            SettingsGroup(tr("关于拾云", "About Shiyun"), tr("更新内容、赞助与求星标、AI 协作致谢", "What's new, support & star, AI collaboration credits")) {
                SettingsItem(Icons.Outlined.Campaign, tr("本版更新内容", "What's new in this version"), tr("查看本版更新亮点、项目声明与修复清单", "View this version's highlights, project statement and fix list"), {})
                SettingsDivider()
                SettingsItem(Icons.Outlined.VolunteerActivism, tr("支持开发与求星标", "Support development & star"), tr("微信 / 支付宝扫码赞赏，或前往 GitHub 点亮 Star", "Tip via WeChat / Alipay QR code, or star on GitHub"), {})
                SettingsDivider()
                SettingsItem(Icons.Outlined.Info, tr("关于拾云与 AI 协作致谢", "About Shiyun & AI collaboration credits"), tr("由维护者与 DeepSeek、ChatGPT、Gemini 协作打磨", "Crafted by the maintainer with DeepSeek, ChatGPT and Gemini"), {})
            }
        }
    }
}

/** 平板设置双栏截图预览：复用生产分类栏 + 假设置分组，不访问存储。 */
@Composable
internal fun SettingsTwoPanePreviewContent() {
    var category by rememberSaveable { mutableStateOf(SettingsCategory.DownloadsEngine) }
    val ui = LocalUiMetrics.current
    Row(
        modifier = Modifier.fillMaxSize().padding(horizontal = 12.dp, vertical = 8.dp),
        horizontalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        SettingsCategoryPane(
            selected = category,
            onSelect = { category = it },
            modifier = Modifier.width(220.dp).fillMaxHeight(),
        )
        VerticalDivider(
            modifier = Modifier.fillMaxHeight(),
            color = MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.55f),
        )
        Box(
            modifier = Modifier.weight(1f).fillMaxHeight(),
            contentAlignment = Alignment.TopCenter,
        ) {
            LazyColumn(
                modifier = Modifier.widthIn(max = LocalPageContentMaxWidth).fillMaxSize(),
                contentPadding = PaddingValues(ui.space(14.dp)),
                verticalArrangement = Arrangement.spacedBy(ui.space(14.dp)),
            ) {
                item(key = "preview_category_group") {
                    SettingsGroup(
                        tr(category.zhTitle, category.enTitle),
                        tr(
                            "平板双栏预览：左侧分类切换右侧设置分组（生产环境使用真实设置项）。",
                            "Tablet two-pane preview: categories switch the settings group on the right (real settings items in production).",
                        ),
                    ) {
                        SettingsItem(
                            Icons.Outlined.Tune,
                            tr("示例设置项", "Sample setting"),
                            tr("右侧内容按分类切换并限制最大宽度 860dp", "Right content switches by category and is capped at 860dp"),
                            {},
                        )
                        SettingsDivider()
                        SettingsItem(
                            Icons.Outlined.Layers,
                            tr("示例开关", "Sample switch"),
                            tr("预览数据，不读写设置存储", "Preview data; no settings storage is read or written"),
                            {},
                            checked = true,
                            trailing = { Switch(checked = true, onCheckedChange = null) },
                        )
                    }
                }
            }
        }
    }
}

/** 速度限制展示文案：0=不限速；>=1MB/s 显示 MB/s，否则 KB/s */
private fun speedLimitText(bps: Long): String {
    if (bps <= 0) return tr("不限速", "Unlimited")
    return if (bps >= 1024 * 1024) {
        val mb = bps / (1024.0 * 1024.0)
        if (mb >= 10) String.format("%.0f MB/s", mb) else String.format("%.1f MB/s", mb)
    } else {
        "${bps / 1024} KB/s"
    }
}


/**
 * 各公共 DoH 端点的实时延迟面板。
 *
 * 【为什么要有】用户此前只能二选一（系统 DNS / 手填一个 DoH），看不到"哪个快"。
 * 开了自动模式后也想知道它到底选了谁。这里把每个端点的解析延迟画出来，
 * 并把最快的那条标为已选中 —— 一眼能看出当前网络下哪个 DoH 可用。
 *
 * 【只测一次】进入面板时探测一次（并发，最多约 4 秒），不做定时轮询：
 * 这是"看一眼"的信息，持续探测只会白耗流量与电量。
 */
@Composable
private fun DohLatencyPanel() {
    var results by remember { mutableStateOf<List<Pair<String, Long>>?>(null) }
    var probing by remember { mutableStateOf(false) }
    LaunchedEffect(Unit) {
        if (results == null && !probing) {
            probing = true
            results = runCatching {
                // 【必须切 IO】probeDohLatency 是**同步阻塞** API：内部把候选端点丢进线程池后，
                // 用 futures[i].get(remaining) 阻塞调用线程，总期限 4 秒（网络 socket 在池线程上，
                // 所以不抛 NetworkOnMainThreadException，但会直接冻住 UI）。
                // LaunchedEffect 跑在主线程，必须自己切走。
                withContext(Dispatchers.IO) { TurboHttpClients.probeDohLatency() }
            }.getOrDefault(emptyList())
            probing = false
        }
    }
    val list = results
    Spacer(modifier = Modifier.height(4.dp))
    Text(
        text = if (probing) tr("正在测速…", "Testing speed…") else tr("各 DoH 端点延迟（越短越好）", "DoH endpoint latency (lower is better)"),
        style = MaterialTheme.typography.labelMedium,
        color = MaterialTheme.colorScheme.onSurfaceVariant
    )
    if (list != null) {
        val best = list.filter { it.second >= 0 }.minByOrNull { it.second }
        list.forEach { (url, ms) ->
            val label = url.removePrefix("https://").substringBefore('/')
            val isBest = best != null && url == best.first
            Row(
                modifier = Modifier.fillMaxWidth().padding(vertical = 1.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = if (isBest) "✔ " else "   ",
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.primary
                )
                Text(
                    text = label,
                    style = MaterialTheme.typography.bodyMedium,
                    modifier = Modifier.weight(1f)
                )
                Text(
                    text = if (ms < 0) tr("不可用", "Unavailable") else "${ms}ms",
                    style = MaterialTheme.typography.bodyMedium,
                    color = when {
                        ms < 0 -> MaterialTheme.colorScheme.error
                        isBest -> MaterialTheme.colorScheme.primary
                        else -> MaterialTheme.colorScheme.onSurfaceVariant
                    }
                )
            }
        }
    }
}
