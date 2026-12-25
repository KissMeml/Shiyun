package com.yunget.app.ui

import androidx.lifecycle.compose.collectAsStateWithLifecycle

import com.yunget.app.ui.i18n.tr

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.scaleOut
import androidx.compose.animation.slideInHorizontally
import androidx.compose.animation.slideOutHorizontally
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlin.math.roundToInt
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.windowsizeclass.ExperimentalMaterial3WindowSizeClassApi
import androidx.compose.material3.windowsizeclass.WindowSizeClass
import androidx.compose.material3.windowsizeclass.WindowWidthSizeClass
import com.yunget.app.ui.miuix.Icon
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Bookmarks
import androidx.compose.material.icons.outlined.Notifications
import androidx.compose.material.icons.outlined.Tune
import com.yunget.app.ui.miuix.LargeTopAppBar
import com.yunget.app.ui.miuix.TopAppBar
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.displayCutout
import androidx.compose.foundation.layout.systemBars
import androidx.compose.foundation.layout.union
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.size
import androidx.compose.material3.MaterialTheme
import com.yunget.app.ui.miuix.Scaffold
import com.yunget.app.ui.miuix.SnackbarHost
import com.yunget.app.ui.miuix.Text
import com.yunget.app.ui.miuix.TopAppBarDefaults
import com.yunget.app.ui.miuix.rememberTopAppBarState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.saveable.rememberSaveableStateHolder
import androidx.compose.runtime.snapshotFlow
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.text.font.FontWeight
import androidx.lifecycle.viewmodel.compose.viewModel
import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import androidx.activity.compose.BackHandler
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.outlined.Backup
import androidx.compose.material.icons.outlined.Close
import androidx.compose.material.icons.outlined.Download
import androidx.compose.material.icons.outlined.Refresh
import androidx.compose.material.icons.outlined.Security
import androidx.compose.material.icons.outlined.SystemUpdate
import com.yunget.app.ui.miuix.Button
import com.yunget.app.ui.miuix.FilledTonalButton
import com.yunget.app.ui.miuix.OutlinedButton
import com.yunget.app.ui.miuix.OutlinedTextField
import com.yunget.app.ui.miuix.RadioButton
import com.yunget.app.ui.miuix.Surface
import androidx.compose.runtime.DisposableEffect
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.text.style.TextAlign
import androidx.core.content.ContextCompat
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.lifecycle.repeatOnLifecycle
import com.yunget.app.data.backup.AndroidWebDavSync
import com.yunget.app.data.security.CredentialStore
import com.yunget.app.data.update.VersionPolicyClient
import com.yunget.app.data.update.VersionPolicyStatus
import com.yunget.app.data.update.VersionPolicyVerdict
import com.yunget.app.ui.components.WebDavBackupDialog
import com.yunget.app.ui.theme.spatialDefault
import com.yunget.app.ui.theme.spatialFast
import com.yunget.app.ui.theme.effectsDefault
import com.yunget.app.ui.theme.effectsFast
import com.yunget.app.ui.theme.AppUiStyle
import com.yunget.app.ui.theme.LocalAppUiStyle
import com.yunget.app.data.db.AppDatabase
import com.yunget.app.data.db.DownloadTaskEntity
import com.yunget.app.data.download.DownloadManager
import com.yunget.app.data.download.DownloadSource
import com.yunget.app.data.download.DownloadSubmissionContext
import com.yunget.app.data.backup.AuthBackupManager
import com.yunget.app.data.network.BaiduApi
import com.yunget.app.data.network.C139Api
import com.yunget.app.data.network.GuangYaApi
import com.yunget.app.data.network.ILanzouApi
import com.yunget.app.data.network.LanzouApi
import com.yunget.app.data.network.Pan115Api
import com.yunget.app.data.network.Pan123Api
import com.yunget.app.data.network.QuarkApi
import com.yunget.app.data.network.UCApi
import com.yunget.app.data.network.XunleiApi
import com.yunget.app.data.prefs.SettingsRepository
import com.yunget.app.data.update.UpdateChecker
import com.yunget.app.data.repository.BaiduAccountRepository
import com.yunget.app.data.repository.BaiduResolveRepository
import com.yunget.app.data.repository.C139AccountRepository
import com.yunget.app.data.repository.C139ResolveRepository
import com.yunget.app.data.repository.GuangYaAccountRepository
import com.yunget.app.data.repository.GuangYaResolveRepository
import com.yunget.app.data.repository.ILanzouAccountRepository
import com.yunget.app.data.repository.ILanzouResolveRepository
import com.yunget.app.data.repository.LanzouAccountRepository
import com.yunget.app.data.repository.LanzouResolveRepository
import com.yunget.app.data.repository.Pan115AccountRepository
import com.yunget.app.data.repository.Pan115ResolveRepository
import com.yunget.app.data.repository.Pan123AccountRepository
import com.yunget.app.data.repository.Pan123ResolveRepository
import com.yunget.app.data.repository.QuarkAccountRepository
import com.yunget.app.data.repository.QuarkResolveRepository
import com.yunget.app.data.repository.UCAccountRepository
import com.yunget.app.data.repository.UCResolveRepository
import com.yunget.app.data.repository.XunleiAccountRepository
import com.yunget.app.data.repository.XunleiResolveRepository
import com.yunget.app.ui.login.BaiduLoginScreen
import com.yunget.app.ui.login.C139LoginScreen
import com.yunget.app.ui.login.GuangYaLoginScreen
import com.yunget.app.ui.login.ILanzouLoginScreen
import com.yunget.app.ui.login.LanzouLoginScreen
import com.yunget.app.ui.login.Pan115LoginScreen
import com.yunget.app.ui.login.Pan123LoginScreen
import com.yunget.app.ui.login.QuarkLoginScreen
import com.yunget.app.ui.login.UCLoginScreen
import com.yunget.app.ui.login.XunleiLoginScreen
import com.yunget.app.ui.login.XunleiVerifyWebViewScreen
import com.yunget.app.ui.navigation.MainTab
import com.yunget.app.ui.navigation.MainShortcut
import top.yukonga.miuix.kmp.blur.Backdrop
import top.yukonga.miuix.kmp.blur.LayerBackdrop
import top.yukonga.miuix.kmp.blur.layerBackdrop
import top.yukonga.miuix.kmp.blur.rememberLayerBackdrop
import top.yukonga.miuix.kmp.theme.MiuixTheme
import com.yunget.app.ui.navigation.AppWindowLayout
import com.yunget.app.ui.navigation.LocalBottomBarClearance
import com.yunget.app.ui.navigation.LocalWindowLayout
import com.yunget.app.ui.navigation.ShiyunLiquidBottomBar
import com.yunget.app.ui.navigation.SharedBottomBar
import com.yunget.app.ui.navigation.SharedNavigationRail
import com.yunget.app.ui.navigation.WindowHinge
import com.yunget.app.ui.navigation.WindowWidthClass
import com.yunget.app.ui.navigation.appWindowLayout
import com.yunget.app.ui.navigation.relativeToContent
import com.yunget.app.ui.theme.motionTween
import com.yunget.app.ui.screens.AboutScreen
import com.yunget.app.ui.screens.AnalyticsDisclosureDialog
import com.yunget.app.ui.screens.DownloadScreen
import com.yunget.app.ui.screens.DriveScreen
import com.yunget.app.ui.screens.OnboardingScreen
import com.yunget.app.ui.screens.ResolveScreen
import com.yunget.app.ui.screens.LogViewerScreen
import com.yunget.app.ui.screens.DownloadEngineScreen
import com.yunget.app.ui.screens.PluginsScreen
import com.yunget.app.ui.screens.SettingsScreen
import com.yunget.app.ui.screens.SupportScreen
import com.yunget.app.ui.screens.ThemeScreen
import com.yunget.app.ui.screens.UpdateDialog
import com.yunget.app.ui.viewmodel.BaiduAccountViewModel
import com.yunget.app.ui.viewmodel.BaiduCloudViewModel
import com.yunget.app.ui.viewmodel.C139AccountViewModel
import com.yunget.app.ui.viewmodel.C139CloudViewModel
import com.yunget.app.ui.viewmodel.DownloadManagerViewModel
import com.yunget.app.ui.viewmodel.DownloadViewModel
import com.yunget.app.ui.viewmodel.DriveQuotaViewModel
import com.yunget.app.ui.viewmodel.GuangYaAccountViewModel
import com.yunget.app.ui.viewmodel.GuangYaCloudViewModel
import com.yunget.app.ui.viewmodel.ILanzouAccountViewModel
import com.yunget.app.ui.viewmodel.ILanzouCloudViewModel
import com.yunget.app.ui.viewmodel.LanzouAccountViewModel
import com.yunget.app.ui.viewmodel.LanzouCloudViewModel
import com.yunget.app.ui.viewmodel.Pan115AccountViewModel
import com.yunget.app.ui.viewmodel.Pan115CloudViewModel
import com.yunget.app.ui.viewmodel.Pan123AccountViewModel
import com.yunget.app.ui.viewmodel.Pan123CloudViewModel
import com.yunget.app.ui.viewmodel.QuarkAccountViewModel
import com.yunget.app.ui.viewmodel.QuarkCloudViewModel
import com.yunget.app.ui.screens.BookmarkScreen
import com.yunget.app.ui.viewmodel.BookmarkViewModel
import com.yunget.app.ui.viewmodel.ResolveViewModel
import com.yunget.app.ui.viewmodel.ResolveUiState
import com.yunget.app.ui.viewmodel.UCCoudViewModel
import com.yunget.app.ui.viewmodel.UCAccountViewModel
import com.yunget.app.ui.viewmodel.XunleiAccountViewModel
import com.yunget.app.ui.viewmodel.XunleiCloudViewModel
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.emptyFlow
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import com.yunget.app.data.network.HttpClients
import com.yunget.app.ui.miuix.AlertDialog
import com.yunget.app.ui.miuix.IconButton
import com.yunget.app.ui.miuix.TextButton

/**
 * 主页框架：
 * - 顶部可折叠大标题（LargeTopAppBar），切换 Tab 时标题文字随 Tab 变化，折叠状态不受影响；
 * - 导航 Tab（解析 / 网盘 / 下载 / 设置）：竖屏为底部导航栏（NavigationBar），横屏切换为侧边导航栏（NavigationRail）；
 * - 通过 SaveableStateHolder 保存各页面状态，切换 Tab 再切回来不会重置；
 * - 夸克登录页全屏覆盖展示。
 */
@OptIn(ExperimentalMaterial3Api::class, ExperimentalMaterial3WindowSizeClassApi::class)
@Composable
fun MainScreen(
    /**
     * 从深链接 / 系统分享 / 选中文本解析传进来的待解析内容。
     *
     * 由 MainActivity 持有并在 onCreate/onNewIntent 时赋值；这里只在**值变化时**消费一次，
     * 消费完立即回调置 null —— 否则每次重组都会重新解析，用户会被反复弹回解析页。
     */
    incomingLink: String? = null,
    onIncomingLinkConsumed: () -> Unit = {},
    /**
     * AndroidX 窗口尺寸断点（MainActivity 用 calculateWindowSizeClass 提供）。
     * 为空时退回 LocalConfiguration 的窗口宽高，保证 Preview / 测试宿主也能工作。
     */
    windowSizeClass: WindowSizeClass? = null,
    /** 硬件键盘快捷键事件（MainActivity.dispatchKeyEvent 转发）。 */
    shortcutEvents: Flow<MainShortcut> = emptyFlow(),
    /** 折叠屏铰链（MainActivity 用 WindowInfoTracker 提供；无折叠特性时为 None）。 */
    windowHinge: WindowHinge = WindowHinge.None,
) {
    var currentTab by rememberSaveable { mutableStateOf(MainTab.Resolve) }
    var activeDownloadTabRequest by rememberSaveable { mutableStateOf(0) }
    var downloadSelectionMode by rememberSaveable { mutableStateOf(false) }
    // 硬件 Esc 转发给当前页面的请求号：页面记住首值，只响应进入页面后的新请求。
    var downloadEscapeRequest by rememberSaveable { mutableStateOf(0) }
    var driveEscapeRequest by rememberSaveable { mutableStateOf(0) }
    var settingsEscapeRequest by rememberSaveable { mutableStateOf(0) }
    fun openActiveDownloads() {
        activeDownloadTabRequest++
        currentTab = MainTab.Download
    }
    var showQuarkLogin by rememberSaveable { mutableStateOf(false) }
    var showUCLogin by rememberSaveable { mutableStateOf(false) }
    var showXunleiLogin by rememberSaveable { mutableStateOf(false) }
    var showXunleiVerify by rememberSaveable { mutableStateOf(false) }
    var xunleiVerifyUrl by rememberSaveable { mutableStateOf("") }
    var xunleiVerifyDeviceId by rememberSaveable { mutableStateOf("") }
    var showBaiduLogin by rememberSaveable { mutableStateOf(false) }
    var showC139Login by rememberSaveable { mutableStateOf(false) }
    var showPan123Login by rememberSaveable { mutableStateOf(false) }
    var showPan115Login by rememberSaveable { mutableStateOf(false) }
    var showGuangYaLogin by rememberSaveable { mutableStateOf(false) }
    var showILanzouLogin by rememberSaveable { mutableStateOf(false) }
    var showLanzouLogin by rememberSaveable { mutableStateOf(false) }
    var loginAddNew by rememberSaveable { mutableStateOf(false) }
    LaunchedEffect(currentTab) {
        if (currentTab != MainTab.Download) downloadSelectionMode = false
    }
    var showAbout by rememberSaveable { mutableStateOf(false) }
    var showFaq by rememberSaveable { mutableStateOf(false) }
    var showSupport by rememberSaveable { mutableStateOf(false) }
    var showTheme by rememberSaveable { mutableStateOf(false) }
    var showWhatsNew by rememberSaveable { mutableStateOf(false) }
    var settingsFullscreen by remember { mutableStateOf(false) }
    var showMigrationPrep by rememberSaveable { mutableStateOf(false) }
    /** 网盘链接收藏（解析页标题栏入口，独立覆盖层）。 */
    var showBookmarks by rememberSaveable { mutableStateOf(false) }
    val saveableStateHolder = rememberSaveableStateHolder()

    val context = LocalContext.current
    val haptic = LocalHapticFeedback.current
    val scope = rememberCoroutineScope()
    // 平板 / 折叠屏 / 自由窗口：统一由共享的窗口布局描述决定 Rail 与双栏。
    val configuration = LocalConfiguration.current
    val windowLayout = remember(
        windowSizeClass,
        configuration.screenWidthDp,
        configuration.screenHeightDp,
        windowHinge,
    ) {
        val widthClassOverride = when (windowSizeClass?.widthSizeClass) {
            WindowWidthSizeClass.Compact -> WindowWidthClass.Compact
            WindowWidthSizeClass.Medium -> WindowWidthClass.Medium
            WindowWidthSizeClass.Expanded -> WindowWidthClass.Expanded
            else -> null
        }
        appWindowLayout(
            widthDp = configuration.screenWidthDp,
            heightDp = configuration.screenHeightDp,
            widthClassOverride = widthClassOverride,
            hinge = windowHinge,
        )
    }
    val liquidBottomBackdrop = rememberLayerBackdrop(backgroundColor = MiuixTheme.colorScheme.surface)
    // 首次启动引导页（context 声明后检测）
    var showOnboarding by remember { mutableStateOf(false) }
    LaunchedEffect(Unit) {
        val prefs = context.getSharedPreferences("yunget_prefs", android.content.Context.MODE_PRIVATE)
        showOnboarding = !prefs.getBoolean("onboarding_shown", false)
    }

    // 更新检测：优先请求官网镜像，失败回退 GitHub Release（按设置决定是否包含预发布版）
    var showUpdateDialog by remember { mutableStateOf(false) }
    var pendingRelease by remember { mutableStateOf<UpdateChecker.Release?>(null) }
    var policyVerdict by remember { mutableStateOf(VersionPolicyVerdict()) }
    var lastPolicyCheckAtMs by remember { mutableStateOf(0L) }
    var policyChecking by remember { mutableStateOf(false) }
    var warnDismissedInSession by remember { mutableStateOf(false) }
    var checkingSecurityUpgrade by remember { mutableStateOf(false) }
    var showPolicyBackupMenu by remember { mutableStateOf(false) }
    var showPolicyWebDavDialog by remember { mutableStateOf(false) }
    var showPolicyLocalExportDialog by remember { mutableStateOf(false) }

    fun refreshVersionPolicy(force: Boolean = false, showResultToast: Boolean = false) {
        val now = System.currentTimeMillis()
        val ttlMs = policyVerdict.ttlSeconds * 1000L
        if (!force && lastPolicyCheckAtMs > 0L && now - lastPolicyCheckAtMs < ttlMs) return
        if (policyChecking) return
        scope.launch {
            policyChecking = true
            val next = VersionPolicyClient.fetch(context)
            val prevStatus = policyVerdict.status
            policyVerdict = next
            lastPolicyCheckAtMs = System.currentTimeMillis()
            if (next.status != prevStatus) {
                warnDismissedInSession = false
            }
            policyChecking = false
            if (showResultToast) {
                SnackbarController.show(
                    if (!next.status.isHardBlocked && next.status != VersionPolicyStatus.RESTRICT) {
                        tr("已刷新状态，当前版本可正常使用", "Status refreshed; this version is usable")
                    } else {
                        tr("已刷新安全修复更新状态", "Security update status refreshed")
                    },
                )
            }
        }
    }

    LaunchedEffect(Unit) {
        refreshVersionPolicy(force = true)
    }

    // 用 Channel 触发自动更新检查：Lifecycle 的 ON_RESUME 与首帧只投递信号，
    // 不会因为 key 变化取消正在进行的网络请求（此前非 key 状态导致刚发出的请求被取消，弹窗永远不出现）。
    val autoUpdateCheckChannel = remember { kotlinx.coroutines.channels.Channel<Unit>(kotlinx.coroutines.channels.Channel.CONFLATED) }
    var lastAutoUpdateAttemptAt by remember { mutableStateOf(0L) }
    var lastPromptedUpdateTag by remember { mutableStateOf("") }

    val lifecycleOwner = LocalLifecycleOwner.current
    DisposableEffect(lifecycleOwner) {
        val observer = LifecycleEventObserver { _, event ->
            if (event == Lifecycle.Event.ON_RESUME) {
                refreshVersionPolicy(force = false)
                autoUpdateCheckChannel.trySend(Unit)
            }
        }
        lifecycleOwner.lifecycle.addObserver(observer)
        onDispose { lifecycleOwner.lifecycle.removeObserver(observer) }
    }

    // 打开应用（含从后台回到前台）自动检测更新；发现新版本直接弹窗提示。
    LaunchedEffect(Unit) {
        autoUpdateCheckChannel.trySend(Unit)
        for (unused in autoUpdateCheckChannel) {
            val repo = SettingsRepository(context)
            val now = System.currentTimeMillis()
            if (lastAutoUpdateAttemptAt > 0L && now - lastAutoUpdateAttemptAt < 60_000L) {
                continue
            }
            lastAutoUpdateAttemptAt = now
            // 除“仅手动检查”外，每次打开应用都按启动检查处理（兼容旧版本存下的 daily/weekly 配置）。
            val effectiveFrequency = if (repo.updateCheckFrequency == "manual") "manual" else "startup"
            if (!com.yunget.app.data.backup.MigrationPrepManager.shouldAutoCheckUpdate(
                    frequency = effectiveFrequency,
                    remindWindow = repo.updateRemindWindow,
                    lastCheckAtMs = repo.lastUpdateCheckAtMs,
                    nowMs = now,
                )
            ) {
                continue
            }
            repo.lastUpdateCheckAtMs = now
            val includePrerelease = repo.acceptPrereleaseUpdate
            val release = UpdateChecker.fetchLatestRelease(
                includePrerelease = includePrerelease,
                context = context,
            ) ?: continue
            val current = UpdateChecker.currentVersion(context)
            val ignored = repo.skippedUpdateVersion
            if (UpdateChecker.compareVersions(release.tagName, current) > 0 &&
                !com.yunget.app.data.backup.MigrationPrepManager.isVersionSkipped(release.tagName, ignored)
            ) {
                pendingRelease = release
                val normalizedTag = release.tagName.trim().removePrefix("v").removePrefix("V").lowercase()
                if (lastPromptedUpdateTag != normalizedTag) {
                    lastPromptedUpdateTag = normalizedTag
                    showUpdateDialog = true
                }
            }
        }
    }
    val api = remember { QuarkApi() }
    val ucApi = remember { UCApi() }
    val xunleiApi = remember { XunleiApi() }
    val baiduApi = remember { BaiduApi() }
    val c139Api = remember { C139Api() }
    val pan123Api = remember { Pan123Api() }
    val pan115Api = remember { Pan115Api() }
    val guangyaApi = remember { GuangYaApi() }
    val ilanzouApi = remember { ILanzouApi() }
    val lanzouApi = remember { LanzouApi() }
    val db = remember { AppDatabase.get(context) }
    val settings = remember { SettingsRepository(context) }
    // 本机密钥失效提示：改锁屏密码/指纹、系统升级等会让 Android Keystore 里的密钥永久作废，
    // 此时加密保存的网盘凭证解不开了。数据层已把失效的那条清掉，这里负责**告诉用户
    // 为什么突然要重新登录**（不然就是「账号莫名其妙没了」）。
    //
    // 位置必须在 AppDatabase.get() **之后**：注册「密钥被重建」监听、以及第一次读账号
    // 都发生在建库那一步，之前读标记只会读到旧值，导致本次启动不弹、要等下次启动才弹。
    // 标记写在 SharedPreferences 里，所以进程被杀后重启仍会补弹，直到用户点「知道了」。
    var credentialLostNotice by remember { mutableStateOf(CredentialStore.hasKeyLostNotice(context)) }
    // 启动时同步「忽略 SSL 证书」开关（设置页隐藏菜单持久化，全局客户端即时生效）
    LaunchedEffect(Unit) { HttpClients.ignoreSsl = settings.ignoreSslCert }
    // 把用户配置的 GitHub 镜像前缀交给远程图片加载器。
    //
    // 此前这个全局变量**没有任何地方赋值**，于是 README 图片与插件支持条目里的图片
    // 全部直连 raw.githubusercontent.com —— 国内基本加载不出来（支持页的赞赏码就是
    // 第一个暴露出来的例子）。这里按设置注入：图片与插件源、更新检查走同一套镜像规则
    // （仅对 GitHub 域生效、失败自动回退直连，见 RemoteImageLoader.load）。
    val githubMirror = settings.githubMirrorPrefix.orEmpty()
    LaunchedEffect(githubMirror) {
        com.yunget.app.ui.components.RemoteImageLoader.mirrorPrefix = githubMirror
    }
    val repository = remember {
        QuarkAccountRepository(db.quarkAccountDao(), api)
    }
    val ucRepository = remember {
        UCAccountRepository(db.ucAccountDao(), ucApi)
    }
    val xunleiRepository = remember {
        XunleiAccountRepository(db.xunleiAccountDao(), xunleiApi)
    }
    val baiduRepository = remember {
        BaiduAccountRepository(db.baiduAccountDao(), baiduApi)
    }
    val c139Repository = remember {
        C139AccountRepository(db.c139AccountDao())
    }
    val pan123Repository = remember {
        Pan123AccountRepository(db.pan123AccountDao(), pan123Api)
    }
    val pan115Repository = remember {
        Pan115AccountRepository(db.pan115AccountDao(), pan115Api)
    }
    val guangyaRepository = remember {
        GuangYaAccountRepository(db.guangYaAccountDao(), guangyaApi)
    }
    // 光鸭业务 API（个人盘 / 分享）必须带 did 设备头：从仓库缓存的 deviceId 同步注入
    guangyaApi.deviceIdProvider = { guangyaRepository.cachedDeviceId() }
    val ilanzouRepository = remember {
        ILanzouAccountRepository(db.iLanzouAccountDao(), ilanzouApi)
    }
    val lanzouRepository = remember {
        LanzouAccountRepository(db.lanzouAccountDao(), lanzouApi)
    }
    // 网盘认证备份：打包/恢复各平台凭证
    val backupManager = remember {
        AuthBackupManager(
            db.quarkAccountDao(),
            db.ucAccountDao(),
            db.xunleiAccountDao(),
            db.baiduAccountDao(),
            db.c139AccountDao(),
            db.pan123AccountDao(),
            db.pan115AccountDao(),
            db.guangYaAccountDao(),
            db.iLanzouAccountDao(),
            db.lanzouAccountDao()
        )
    }
    // 下载管理器：交给 ViewModel 持有，生命周期与 Activity 真正结束对齐。
    //
    // 【为什么不用 `remember {}`】`remember` 无 key，Activity 重建（旋转屏幕/改主题/改图标）
    // 就会新建一个管理器；而 7 个业务 ViewModel 在构造时强引用管理器、且配置变更时被保留
    // → 旧 ViewModel 指着旧管理器、界面用着新管理器，**两套引擎同时活着**，
    // 且旧实例的 OkHttp 线程池/连接池与事件协程永不释放（原先全项目无 shutdown 调用）。
    // 放进 ViewModel：配置变更时保留（不重建、不误关），Activity 真正结束时 onCleared 释放。
    //
    // 设置项生效时机（两条不同路径，别混淆）：
    //  - 下载业务调参（线程数/并发/限速/重试/预热/慢启动）→ 每次 `start()` 走
    //    `refreshConfigIfChanged()` 热更新，**下一个任务**即生效；
    //  - 传输层设置（忽略SSL / DoH / 代理 / 超时）→ 引擎侧 TransportClientHolder
    //    按传输层签名惰性重建 OkHttpClient，同样**下一个任务**生效（原先必须重启进程）。
    val managerViewModel: DownloadManagerViewModel = viewModel(
        factory = DownloadManagerViewModel.Factory(settings, db.downloadTaskDao(), context.applicationContext)
    )
    val downloadManager = managerViewModel.manager
    // 订阅实时统计：设置页要显示"当前生效连接数"（P15），
    // 直接读 StateFlow.value 不会触发重组，数值变了界面不刷新。
    // 实时日志页（日志系统升级）
    var showLogViewer by remember { mutableStateOf(false) }
    // Android 9- 写公共 Download 需要 WRITE_EXTERNAL_STORAGE 运行时授权：
    // 下载完成保存前由 DownloadManager.storagePermissionProvider 触发动态申请，授权后自动继续保存
    var pendingStoragePermission by remember { mutableStateOf<CompletableDeferred<Boolean>?>(null) }
    val storagePermissionLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.RequestPermission()
    ) { granted ->
        pendingStoragePermission?.complete(granted)
        pendingStoragePermission = null
    }
    downloadManager.storagePermissionProvider = {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            true // Android 10+ MediaStore 无需存储权限
        } else if (ContextCompat.checkSelfPermission(context, Manifest.permission.WRITE_EXTERNAL_STORAGE) == PackageManager.PERMISSION_GRANTED) {
            true
        } else {
            val deferred = CompletableDeferred<Boolean>()
            pendingStoragePermission = deferred
            withContext(Dispatchers.Main) {
                storagePermissionLauncher.launch(Manifest.permission.WRITE_EXTERNAL_STORAGE)
            }
            deferred.await()
        }
    }
    // 进程启动时把上次被杀遗留的“下载中/等待中”任务标为已暂停，
    // 避免状态永远卡在“下载中”；分片目录由 stableKey 保留，用户点击恢复即从断点继续。
    LaunchedEffect(Unit) { downloadManager.recoverInterruptedTasks() }
    val viewModel: QuarkAccountViewModel = viewModel(
        factory = QuarkAccountViewModel.Factory(repository)
    )
    val ucViewModel: UCAccountViewModel = viewModel(
        factory = UCAccountViewModel.Factory(ucRepository)
    )
    val xunleiViewModel: XunleiAccountViewModel = viewModel(
        factory = XunleiAccountViewModel.Factory(xunleiRepository)
    )
    val baiduViewModel: BaiduAccountViewModel = viewModel(
        factory = BaiduAccountViewModel.Factory(baiduRepository)
    )
    val c139ViewModel: C139AccountViewModel = viewModel(
        factory = C139AccountViewModel.Factory(c139Repository)
    )
    val pan123ViewModel: Pan123AccountViewModel = viewModel(
        factory = Pan123AccountViewModel.Factory(pan123Repository)
    )
    val pan115ViewModel: Pan115AccountViewModel = viewModel(
        factory = Pan115AccountViewModel.Factory(pan115Repository)
    )
    val guangyaViewModel: GuangYaAccountViewModel = viewModel(
        factory = GuangYaAccountViewModel.Factory(guangyaRepository)
    )
    val ilanzouViewModel: ILanzouAccountViewModel = viewModel(
        factory = ILanzouAccountViewModel.Factory(ilanzouRepository)
    )
    val lanzouViewModel: LanzouAccountViewModel = viewModel(
        factory = LanzouAccountViewModel.Factory(lanzouRepository)
    )
    // 夸克云盘浏览：作为网盘 Tab 内容展示（非全屏），cookie 从数据库读取（避免 StateFlow 初始值为空的竞态）；
    // 下载前经 getFreshCookie 惰性刷新 __puus（修复 AlistGo/alist#830 下载 412）
    val quarkCloudViewModel: QuarkCloudViewModel = viewModel(
        factory = QuarkCloudViewModel.Factory(
            api,
            { repository.getFreshCookie() },
            downloadManager,
            loginState = repository.observeAccount().map { it != null }
        )
    )
    // UC 网盘云盘浏览：点击已登录的 UC 卡片打开（cookie 从数据库读取）；
    // 取链前经 getFreshCookie 惰性刷新 __puus（与夸克同源，修复取链/直链过期失败）
    val ucCloudViewModel: UCCoudViewModel = viewModel(
        factory = UCCoudViewModel.Factory(
            ucApi,
            { ucRepository.getFreshCookie() },
            downloadManager,
            loginState = ucRepository.observeAccount().map { it != null }
        )
    )
    xunleiApi.refreshTokenProvider = { deviceId, token -> xunleiRepository.refreshSession(token, deviceId) }
    xunleiApi.webCaptchaRefresher = { deviceId, action ->
        val account = xunleiRepository.getAccount()
        if (account != null && (account.authType == com.yunget.app.data.network.XunleiWebCredential.AUTH_TYPE || account.authType.isBlank())) {
            xunleiApi.cacheUserId(account.accessToken)
            val effectiveDeviceId = deviceId.ifBlank {
                account.deviceId.ifBlank { XunleiApi.newDeviceId() }
            }
            when (val init = xunleiApi.initWebCaptcha(effectiveDeviceId, action)) {
                is com.yunget.app.data.network.WebCaptchaInit.Ok -> init.captcha
                else -> null
            }
        } else {
            null
        }
    }
    // 迅雷云盘浏览：点击已登录的迅雷卡片打开（access_token/设备指纹/captcha 从数据库读取）
    val xunleiCloudViewModel: XunleiCloudViewModel = viewModel(
        factory = XunleiCloudViewModel.Factory(
            xunleiApi,
            { xunleiRepository.getAccount()?.accessToken },
            { xunleiRepository.getAccount()?.deviceId },
            { xunleiRepository.getAccount()?.captchaToken },
            downloadManager,
            loginState = xunleiRepository.observeAccount().map { it != null }
        )
    )
    // 百度网盘云盘浏览：点击已登录的百度卡片打开（cookie 从数据库读取）
    val baiduCloudViewModel: BaiduCloudViewModel = viewModel(
        factory = BaiduCloudViewModel.Factory(
            baiduApi,
            baiduRepository::getAccount,
            downloadManager,
        )
    )
    // 139 网盘云盘浏览：点击已登录的 139 卡片打开（cookie 从数据库读取）
    val c139CloudViewModel: C139CloudViewModel = viewModel(
        factory = C139CloudViewModel.Factory(
            c139Api,
            { c139Repository.getAccount()?.cookie },
            downloadManager,
            loginState = c139Repository.observeAccount().map { it != null }
        )
    )
    // 123 云盘浏览：点击已登录的 123 卡片打开（token 从数据库读取）
    val pan123CloudViewModel: Pan123CloudViewModel = viewModel(
        factory = Pan123CloudViewModel.Factory(
            pan123Api,
            { pan123Repository.getAccount()?.accessToken },
            downloadManager,
            loginState = pan123Repository.observeAccount().map { it != null }
        )
    )
    // 115 网盘浏览：点击已登录的 115 卡片打开（Cookie 从数据库读取）
    val pan115CloudViewModel: Pan115CloudViewModel = viewModel(
        factory = Pan115CloudViewModel.Factory(
            pan115Api,
            { pan115Repository.getAccount()?.cookie },
            downloadManager,
            loginState = pan115Repository.observeAccount().map { it != null }
        )
    )
    // 光鸭云盘浏览：点击已登录的光鸭卡片打开（access token / 设备标识从数据库读取）
    val guangyaCloudViewModel: GuangYaCloudViewModel = viewModel(
        factory = GuangYaCloudViewModel.Factory(
            guangyaApi,
            guangyaRepository,
            downloadManager,
            loginState = guangyaRepository.observeAccount().map { it != null }
        )
    )
    // 蓝奏云优享版浏览：点击已登录的蓝奏优享卡片打开（appToken + uuid 从数据库读取）
    val ilanzouCloudViewModel: ILanzouCloudViewModel = viewModel(
        factory = ILanzouCloudViewModel.Factory(
            ilanzouApi,
            ilanzouRepository,
            downloadManager,
            loginState = ilanzouRepository.observeAccount().map { it != null }
        )
    )
    // 蓝奏云浏览：点击已登录的蓝奏云卡片打开（Cookie 从数据库读取）
    val lanzouCloudViewModel: LanzouCloudViewModel = viewModel(
        factory = LanzouCloudViewModel.Factory(
            lanzouApi,
            lanzouRepository,
            downloadManager,
            loginState = lanzouRepository.observeAccount().map { it != null }
        )
    )
    // 网盘空间详情：网盘页顶部「空间总览」展示 6 平台容量使用
    val driveQuotaViewModel: DriveQuotaViewModel = viewModel(
        factory = DriveQuotaViewModel.Factory(
            api, { repository.getAccount()?.cookie },
            ucApi, { ucRepository.getAccount()?.cookie },
            xunleiApi,
            { xunleiRepository.getAccount()?.accessToken },
            { xunleiRepository.getAccount()?.deviceId },
            { xunleiRepository.getAccount()?.captchaToken },
            baiduApi, { baiduRepository.getAccount()?.cookie },
            c139Api, { c139Repository.getAccount()?.cookie },
            pan123Api, { pan123Repository.getAccount()?.accessToken }
        )
    )
    val xunleiResolveRepository = remember {
        XunleiResolveRepository(
            api = xunleiApi,
            accountProvider = { xunleiRepository.getAccount()?.accessToken },
            deviceIdProvider = { xunleiRepository.getAccount()?.deviceId },
            captchaProvider = { xunleiRepository.getAccount()?.captchaToken },
            refreshProvider = { token -> xunleiRepository.refreshSession(token) },
        )
    }
    val baiduResolveRepository = remember {
        BaiduResolveRepository(baiduApi)
    }
    val c139ResolveRepository = remember {
        C139ResolveRepository(c139Api)
    }
    val pan123ResolveRepository = remember {
        Pan123ResolveRepository(
            api = pan123Api,
            tokenProvider = { pan123Repository.getAccount()?.accessToken }
        )
    }
    val pan115ResolveRepository = remember {
        Pan115ResolveRepository(pan115Api)
    }
    val guangyaResolveRepository = remember {
        GuangYaResolveRepository(
            api = guangyaApi,
            // 转存取链需要有效 access：用 ensureAccessToken（临近过期会先刷新）
            tokenProvider = { guangyaRepository.ensureAccessToken() }
        )
    }
    val ilanzouResolveRepository = remember {
        ILanzouResolveRepository(ilanzouApi) {
            ilanzouRepository.getAccount()?.let {
                com.yunget.app.data.repository.ILanzouCredentials(
                    appToken = it.appToken,
                    uuid = it.uuid,
                    userId = it.userId
                )
            }
        }
    }
    val lanzouResolveRepository = remember {
        LanzouResolveRepository(lanzouApi)
    }
    /** 网盘链接收藏：只依赖 bookmarkDao（无凭证内容，无需加密装饰器）。 */
    val bookmarkViewModel: BookmarkViewModel = viewModel(
        factory = BookmarkViewModel.Factory(db.bookmarkDao())
    )
    val resolveViewModel: ResolveViewModel = viewModel(
        factory = ResolveViewModel.Factory(
            context,
            repository,
            QuarkResolveRepository(api),
            ucRepository,
            UCResolveRepository(ucApi),
            xunleiRepository,
            xunleiResolveRepository,
            baiduRepository,
            baiduResolveRepository,
            c139Repository,
            c139ResolveRepository,
            pan123Repository,
            pan123ResolveRepository,
            pan115Repository,
            pan115ResolveRepository,
            guangyaRepository,
            guangyaResolveRepository,
            ilanzouRepository,
            ilanzouResolveRepository,
            lanzouRepository,
            lanzouResolveRepository,
            downloadManager,
            bookmarkDao = db.bookmarkDao(),
        )
    )
    val downloadViewModel: DownloadViewModel = viewModel(
        factory = DownloadViewModel.Factory(downloadManager)
    )

    /**
     * 消费深链接 / 系统分享 / 选中文本解析。
     *
     * 三条去向：
     *  - 磁力链接 → 下载页（只有下载引擎能处理，解析链路会判为"无法识别"）；
     *  - 其它文本 → 解析页，交给 startResolve 自己判断是网盘、视频平台还是直链。
     *
     * key 用 [incomingLink] 本身：同一个链接再次分享时值不变，但那时用户
     * 已经消费过（回调置 null），所以这里不会漏掉"又分享了一次同样的链接"。
     */
    LaunchedEffect(incomingLink, policyVerdict.status) {
        if (policyVerdict.status.isHardBlocked) return@LaunchedEffect
        val text = incomingLink?.trim()
        if (text.isNullOrBlank()) return@LaunchedEffect
        if (com.yunget.app.data.download.MagnetLink.isMagnet(text)) {
            // 磁力由支持 BT 的引擎处理；内置兼容和旧 TurboDL 不认识 BT。
            openActiveDownloads()
            val settings = com.yunget.app.data.prefs.SettingsRepository(context)
            val nativeProvider = com.yunget.app.data.download.DownloadEngineRegistry
                .find(settings.downloadEngineId)
                ?.takeIf { it.id == com.yunget.app.data.download.NativePreviewRouting.ENGINE_ID }
                ?.takeIf { it.isAvailable() }
                ?.capabilities?.bitTorrent == true
            val gopeedProvider = settings.downloadEngine ==
                com.yunget.app.data.prefs.SettingsRepository.ENGINE_GOPEED &&
                com.yunget.app.data.gopeed.GopeedEngine.isInstalled(context)
            if (nativeProvider || gopeedProvider) {
                downloadViewModel.enqueue(text, "")
            } else {
                com.yunget.app.ui.SnackbarController.show(
                    tr("当前引擎不支持 BT，请先在「下载引擎」里切换到支持 BT 的引擎", "Current engine does not support BT. Switch to a BT-capable engine in Download engine first"),
                )
            }
        } else {
            currentTab = MainTab.Resolve
            resolveViewModel.startResolve(text, null)
        }
        onIncomingLinkConsumed()
    }
    val quarkAccount by viewModel.quarkAccount.collectAsStateWithLifecycle()
    val quarkAccounts by viewModel.allAccounts.collectAsStateWithLifecycle()
    val ucAccounts by ucViewModel.allAccounts.collectAsStateWithLifecycle()
    val xunleiAccounts by xunleiViewModel.allAccounts.collectAsStateWithLifecycle()
    val baiduAccounts by baiduViewModel.allAccounts.collectAsStateWithLifecycle()
    val c139Accounts by c139ViewModel.allAccounts.collectAsStateWithLifecycle()
    val pan123Accounts by pan123ViewModel.allAccounts.collectAsStateWithLifecycle()
    val pan115Accounts by pan115ViewModel.allAccounts.collectAsStateWithLifecycle()
    val guangyaAccounts by guangyaViewModel.allAccounts.collectAsStateWithLifecycle()
    val ilanzouAccounts by ilanzouViewModel.allAccounts.collectAsStateWithLifecycle()
    val lanzouAccounts by lanzouViewModel.allAccounts.collectAsStateWithLifecycle()
    var showAccountManager by rememberSaveable { mutableStateOf(false) }
    var externalLoginPlatform by rememberSaveable { mutableStateOf<String?>(null) }
    var externalLoginAddNew by rememberSaveable { mutableStateOf(false) }
    var externalBrowsePlatform by rememberSaveable { mutableStateOf<String?>(null) }
    var externalBrowseUrl by rememberSaveable { mutableStateOf<String?>(null) }
    var externalAccountRefresh by remember { mutableStateOf(0) }
    val externalAccountStore = remember(context) {
        com.yunget.app.data.account.ExternalAccountStore(context)
    }
    val externalPlatformIds = remember {
        listOf("feijipan", "ctfile", "aliyun", "tianyi", "weiyun", "wopan", "pikpak")
    }
    val externalAccountsByPlatform = remember(externalAccountRefresh, externalAccountStore) {
        externalPlatformIds.associateWith { externalAccountStore.loadAll(it) }
    }
    val ucAccount by ucViewModel.ucAccount.collectAsStateWithLifecycle()
    val xunleiAccount by xunleiViewModel.xunleiAccount.collectAsStateWithLifecycle()
    val baiduAccount by baiduViewModel.baiduAccount.collectAsStateWithLifecycle()
    val c139Account by c139ViewModel.c139Account.collectAsStateWithLifecycle()
    val pan123Account by pan123ViewModel.pan123Account.collectAsStateWithLifecycle()
    val pan115Account by pan115ViewModel.pan115Account.collectAsStateWithLifecycle()
    val guangyaAccount by guangyaViewModel.guangyaAccount.collectAsStateWithLifecycle()
    val ilanzouAccount by ilanzouViewModel.ilanzouAccount.collectAsStateWithLifecycle()
    val lanzouAccount by lanzouViewModel.lanzouAccount.collectAsStateWithLifecycle()

    // 首次下载引导：锁屏保持下载默认开启，但新用户未加入「忽略电池优化」白名单 →引导一次
    var showAnnouncement by rememberSaveable { mutableStateOf(false) }
    var showBatteryGuide by remember { mutableStateOf(false) }
    var batteryGuideShown by remember { mutableStateOf(false) }
    // Shiyun removed upstream analytics entirely; never show the analytics consent dialog.
    var showAnalyticsDisclosure by rememberSaveable { mutableStateOf(false) }
    var showProviderConcurrencyNotice by rememberSaveable {
        mutableStateOf(settings.providerConcurrencyNoticeAckVersion < com.yunget.app.data.download.ProviderDownloadPolicy.CONCURRENCY_NOTICE_VERSION)
    }
    var showProviderConcurrencyDialog by rememberSaveable { mutableStateOf(false) }
    var providerSafeCapEnabled by remember { mutableStateOf(settings.providerSafeCapEnabled) }
    var providerThreadOverrides by remember { mutableStateOf(settings.providerThreadOverrides) }

    // 解析页发起下载后，自动切换到「下载」Tab 的正在下载列表
    LaunchedEffect(resolveViewModel.downloadStarted) {
        if (resolveViewModel.downloadStarted) {
            openActiveDownloads()
            resolveViewModel.consumeDownloadStarted()
        }
    }

    // 首次下载任务启动：锁屏保持下载默认开启但未豁免电池优化 →引导一次。
    // 监听任务状态而非 downloadStarted，覆盖解析页/网盘页/手动添加等所有下载入口。
    LaunchedEffect(lifecycleOwner) {
        lifecycleOwner.lifecycle.repeatOnLifecycle(Lifecycle.State.STARTED) {
            downloadViewModel.tasks.collect { tasks ->
            if (!batteryGuideShown && tasks.any {
                    it.status == DownloadTaskEntity.STATUS_DOWNLOADING ||
                        it.status == DownloadTaskEntity.STATUS_PENDING
                }
            ) {
                batteryGuideShown = true
                val pm = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
                if (settings.keepDownloadWhenLocked &&
                    pm?.isIgnoringBatteryOptimizations(context.packageName) != true
                ) {
                    showBatteryGuide = true
                }
            }
            }
        }
    }

    // 首次启动引导页：全屏覆盖（优先级最高）
    if (showOnboarding) {
        OnboardingScreen(
            onFinish = {
                context.getSharedPreferences("yunget_prefs", android.content.Context.MODE_PRIVATE)
                    .edit()
                    .putBoolean("onboarding_shown", true)
                    .apply()
                showOnboarding = false
            }
        )
        return
    }

    val previewRequest by com.yunget.app.ui.preview.PreviewLauncher.request.collectAsStateWithLifecycle()

    // 硬件键盘快捷键：Ctrl+1..4 切主 Tab；Esc 关闭最上层可安全关闭的覆盖层/解析详情。
    // 文本编辑中的按键已在 MainActivity 过滤，这里只消费非编辑态事件。
    fun dismissLoginOverlays() {
        loginAddNew = false
        showQuarkLogin = false
        showUCLogin = false
        showXunleiLogin = false
        showXunleiVerify = false
        showBaiduLogin = false
        showC139Login = false
        showPan123Login = false
        showPan115Login = false
        showGuangYaLogin = false
        showILanzouLogin = false
        showLanzouLogin = false
    }
    fun closeMainOverlays() {
        showAbout = false
        showFaq = false
        showSupport = false
        showTheme = false
        showWhatsNew = false
        showMigrationPrep = false
        showBookmarks = false
        showAccountManager = false
        showAnnouncement = false
        showLogViewer = false
        externalBrowsePlatform = null
        externalBrowseUrl = null
    }
    LaunchedEffect(shortcutEvents) {
        shortcutEvents.collect { shortcut ->
            when (shortcut) {
                MainShortcut.TabResolve,
                MainShortcut.TabDrive,
                MainShortcut.TabDownload,
                MainShortcut.TabSettings -> {
                    if (previewRequest != null) return@collect
                    dismissLoginOverlays()
                    closeMainOverlays()
                    currentTab = when (shortcut) {
                        MainShortcut.TabResolve -> MainTab.Resolve
                        MainShortcut.TabDrive -> MainTab.Drive
                        MainShortcut.TabDownload -> MainTab.Download
                        else -> MainTab.Settings
                    }
                }
                MainShortcut.Escape -> {
                    when {
                        previewRequest != null -> com.yunget.app.ui.preview.PreviewLauncher.dismiss()
                        showQuarkLogin -> { loginAddNew = false; showQuarkLogin = false }
                        showUCLogin -> { loginAddNew = false; showUCLogin = false }
                        showXunleiLogin -> { loginAddNew = false; showXunleiLogin = false }
                        showXunleiVerify -> { showXunleiVerify = false; showXunleiLogin = true }
                        showBaiduLogin -> { loginAddNew = false; showBaiduLogin = false }
                        showC139Login -> { loginAddNew = false; showC139Login = false }
                        showPan123Login -> { loginAddNew = false; showPan123Login = false }
                        showPan115Login -> { loginAddNew = false; showPan115Login = false }
                        showGuangYaLogin -> { loginAddNew = false; showGuangYaLogin = false }
                        showILanzouLogin -> { loginAddNew = false; showILanzouLogin = false }
                        showLanzouLogin -> { loginAddNew = false; showLanzouLogin = false }
                        showBookmarks -> showBookmarks = false
                        showTheme -> showTheme = false
                        showSupport -> showSupport = false
                        showAnnouncement -> showAnnouncement = false
                        externalBrowsePlatform != null -> {
                            externalBrowsePlatform = null
                            externalBrowseUrl = null
                        }
                        showAccountManager -> showAccountManager = false
                        showLogViewer -> showLogViewer = false
                        showFaq -> showFaq = false
                        showAbout -> showAbout = false
                        showWhatsNew -> showWhatsNew = false
                        showMigrationPrep -> showMigrationPrep = false
                        currentTab == MainTab.Resolve && resolveViewModel.uiState is ResolveUiState.Detail -> resolveViewModel.backToInput()
                        currentTab == MainTab.Resolve && resolveViewModel.uiState is ResolveUiState.Video -> resolveViewModel.backToInput()
                        currentTab == MainTab.Resolve && resolveViewModel.uiState is ResolveUiState.OpenWeb -> resolveViewModel.backToInput()
                        currentTab == MainTab.Download -> downloadEscapeRequest++
                        currentTab == MainTab.Drive -> driveEscapeRequest++
                        currentTab == MainTab.Settings && settingsFullscreen -> settingsEscapeRequest++
                    }
                }
            }
        }
    }

    previewRequest?.let { request ->
        com.yunget.app.ui.preview.MediaPreviewScreen(
            request = request,
            onClose = { com.yunget.app.ui.preview.PreviewLauncher.dismiss() }
        )
        return
    }

    // 夸克登录页：全屏覆盖
    if (showQuarkLogin) {
        QuarkLoginScreen(
            viewModel = viewModel,
            onBack = {
                loginAddNew = false
                showQuarkLogin = false
            },
            onSaved = {
                loginAddNew = false
                showQuarkLogin = false
            },
            addNew = loginAddNew,
        )
        return
    }

    // UC 登录页：全屏覆盖
    if (showUCLogin) {
        UCLoginScreen(
            viewModel = ucViewModel,
            onBack = {
                loginAddNew = false
                showUCLogin = false
            },
            onSaved = {
                loginAddNew = false
                showUCLogin = false
            },
            addNew = loginAddNew,
        )
        return
    }

    // 迅雷登录页：全屏覆盖（账号+密码，可能触发短信验证）
    if (showXunleiLogin) {
        XunleiLoginScreen(
            viewModel = xunleiViewModel,
            onBack = {
                loginAddNew = false
                showXunleiLogin = false
            },
            onSaved = {
                loginAddNew = false
                showXunleiLogin = false
            },
            onVerify = { url, deviceId ->
                // 应用内验证：登录页让位，切到验证 WebView 全屏承载（不再跳外部浏览器）
                xunleiVerifyUrl = url
                xunleiVerifyDeviceId = deviceId
                showXunleiLogin = false
                showXunleiVerify = true
            },
            addNew = loginAddNew,
        )
        return
    }

    // 迅雷验证页（应用内 WebView 承载验证面板）：全屏覆盖（兜底承载，核心验证仍走自有短信流）
    if (showXunleiVerify) {
        XunleiVerifyWebViewScreen(
            verifyUrl = xunleiVerifyUrl,
            deviceId = xunleiVerifyDeviceId,
            onResult = { success, _ ->
                showXunleiVerify = false
                showXunleiLogin = true // 回到登录页
                if (success) {
                    // 设备已验证受信任：自动重试密码登录（应直接成功并自动关闭登录页）
                    SnackbarController.show(tr("验证完成，正在自动登录…", "Verification complete; signing in automatically…"))
                    xunleiViewModel.retryLoginAfterVerify()
                } else {
                    SnackbarController.show(tr("验证未完成，请重试", "Verification incomplete; try again"))
                }
            },
            onBack = {
                showXunleiVerify = false
                showXunleiLogin = true // 返回登录页短信步骤
            }
        )
        return
    }

    // 百度登录页：全屏覆盖（WebView 登录提取 Cookie）
    if (showBaiduLogin) {
        BaiduLoginScreen(
            viewModel = baiduViewModel,
            onBack = {
                loginAddNew = false
                showBaiduLogin = false
            },
            onSaved = {
                loginAddNew = false
                showBaiduLogin = false
            },
            addNew = loginAddNew,
        )
        return
    }

    // 139 登录页：全屏覆盖（WebView 登录提取 Cookie）
    if (showC139Login) {
        C139LoginScreen(
            viewModel = c139ViewModel,
            onBack = {
                loginAddNew = false
                showC139Login = false
            },
            onSaved = {
                loginAddNew = false
                showC139Login = false
            },
            addNew = loginAddNew,
        )
        return
    }

    // 123 登录页：全屏覆盖（账号+密码表单登录换 JWT）
    if (showPan123Login) {
        Pan123LoginScreen(
            viewModel = pan123ViewModel,
            onBack = {
                loginAddNew = false
                showPan123Login = false
            },
            onSaved = {
                loginAddNew = false
                showPan123Login = false
            },
            addNew = loginAddNew,
        )
        return
    }

    // 115 登录页：全屏覆盖（WebView 登录提取 Cookie）
    if (showPan115Login) {
        Pan115LoginScreen(
            viewModel = pan115ViewModel,
            onBack = {
                loginAddNew = false
                showPan115Login = false
            },
            onSaved = {
                loginAddNew = false
                showPan115Login = false
            },
            addNew = loginAddNew,
        )
        return
    }

    // 光鸭登录页：全屏覆盖（账号密码 / 短信验证码登录）
    if (showGuangYaLogin) {
        GuangYaLoginScreen(
            viewModel = guangyaViewModel,
            onBack = {
                loginAddNew = false
                showGuangYaLogin = false
            },
            onSaved = {
                loginAddNew = false
                showGuangYaLogin = false
            },
            addNew = loginAddNew,
        )
        return
    }

    // 蓝奏云优享版登录页：全屏覆盖（账号+密码表单登录换 appToken）
    if (showILanzouLogin) {
        ILanzouLoginScreen(
            viewModel = ilanzouViewModel,
            onBack = {
                loginAddNew = false
                showILanzouLogin = false
            },
            onSaved = {
                loginAddNew = false
                showILanzouLogin = false
            },
            addNew = loginAddNew,
        )
        return
    }

    // 蓝奏云登录页：全屏覆盖（账号+密码登录提取 Cookie）
    if (showLanzouLogin) {
        LanzouLoginScreen(
            viewModel = lanzouViewModel,
            onBack = {
                loginAddNew = false
                showLanzouLogin = false
            },
            onSaved = {
                loginAddNew = false
                showLanzouLogin = false
            },
            addNew = loginAddNew,
        )
        return
    }

    // 折叠标题状态提升到本层：跨页面共享，页面切换时折叠/展开状态保持不变
    // 用 exitUntilCollapsed（默认实现，含松手吸附）：滚动时标题先收起再滚内容；
    // 向上滚动回顶部过程中标题保持收起，只有列表到达最顶部后继续下拉（overscroll）才重新展开
    val topAppBarState = rememberTopAppBarState()
    val scrollBehavior = TopAppBarDefaults.exitUntilCollapsedScrollBehavior(topAppBarState)
    // The modern UI uses MiuiX's SmallTopAppBar, which does not drive the Material3
    // exit-until-collapsed state. Without zeroing its limits the leftover nested-scroll
    // connection consumes every vertical drag, making all tab pages unable to scroll.
    val appUiStyle = LocalAppUiStyle.current
    LaunchedEffect(scrollBehavior, appUiStyle) {
        if (appUiStyle != AppUiStyle.CLASSIC) {
            scrollBehavior.state.heightOffsetLimit = 0f
        }
    }

    // 全局 Snackbar 宿主（Material3，替换原 Toast 提示）
    val snackbarHostState = rememberGlobalSnackbarHostState()

    fun openExternalDownloadPage(url: String) {
        val safeUrl = url.ifBlank { VersionPolicyClient.DEFAULT_DOWNLOAD_URL }
        runCatching {
            context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(safeUrl)))
        }.onFailure {
            SnackbarController.show(tr("无法打开浏览器，请访问：$safeUrl", "Cannot open browser; visit: $safeUrl"))
        }
    }

    fun triggerSecurityUpgrade() {
        if (checkingSecurityUpgrade) return
        scope.launch {
            checkingSecurityUpgrade = true
            val release = runCatching {
                UpdateChecker.fetchLatestRelease(
                    includePrerelease = settings.acceptPrereleaseUpdate,
                    context = context,
                )
            }.getOrNull()
            checkingSecurityUpgrade = false
            val current = UpdateChecker.currentVersion(context)
            if (release != null && UpdateChecker.compareVersions(release.tagName, current) > 0) {
                pendingRelease = release
                showUpdateDialog = true
            } else {
                openExternalDownloadPage(policyVerdict.effectiveDownloadUrl())
            }
        }
    }

    // 停服/阻断级安全更新：全屏不可绕过阻断主入口，但保留升级、备份导出（WebDAV / 本地加密）与重新检查状态
    if (policyVerdict.status.isHardBlocked) {
        VersionPolicyBlockingScreen(
            verdict = policyVerdict,
            checkingUpgrade = checkingSecurityUpgrade,
            rechecking = policyChecking,
            snackbarHostState = snackbarHostState,
            onUpgrade = ::triggerSecurityUpgrade,
            onOpenDownloadPage = { openExternalDownloadPage(policyVerdict.effectiveDownloadUrl()) },
            onBackupExport = { showPolicyBackupMenu = true },
            onRecheck = { refreshVersionPolicy(force = true, showResultToast = true) },
        )
    } else {
    // 主框架与全屏覆盖层（关于页）放在同一 Box：覆盖层带过渡动画
    // 外层也下发窗口断点，保证全屏覆盖层（如网盘浏览器）的底部留白与 Rail 模式一致。
    CompositionLocalProvider(
        LocalWindowLayout provides windowLayout,
        LocalBottomBarClearance provides windowLayout.bottomBarClearance,
    ) {
    Box(modifier = Modifier.fillMaxSize()) {
    // 顶部可折叠大标题（竖屏 / 横屏共用）
    val topBarContent: @Composable () -> Unit = {
        MainAppBar(
            currentTab, scrollBehavior,
            onBookmarks = { showBookmarks = true },
            onProviderConcurrency = {
                providerSafeCapEnabled = settings.providerSafeCapEnabled
                providerThreadOverrides = settings.providerThreadOverrides
                showProviderConcurrencyDialog = true
            },
        )
    }
    // Tab 内容区（竖屏 / 横屏共用）：每个页面独立保存状态；切换 Tab 直接替换内容，
    // 不再播放横向翻页/弹簧动画，避免快速切换时出现拖尾与掉帧。
    val tabContent: @Composable () -> Unit = {
        val tab = currentTab
        saveableStateHolder.SaveableStateProvider(tab) {
                when (tab) {
                    MainTab.Resolve -> ResolveScreen(
                        scrollBehavior,
                        resolveViewModel,
                        quarkCloudViewModel,
                        xunleiCloudViewModel,
                        baiduCloudViewModel,
                        c139CloudViewModel,
                        ucCloudViewModel,
                        pan123CloudViewModel,
                        pan115CloudViewModel,
                        guangyaCloudViewModel,
                        ilanzouCloudViewModel,
                        lanzouCloudViewModel,
                        bookmarkViewModel = bookmarkViewModel,
                        onOpenBookmarks = { showBookmarks = true },
                        onOpenExternalWeb = { platform, url ->
                            externalBrowseUrl = url
                            externalBrowsePlatform = platform
                        },
                    )
                    MainTab.Drive -> DriveScreen(
                        scrollBehavior = scrollBehavior,
                        quarkAccount = quarkAccount,
                        ucAccount = ucAccount,
                        xunleiAccount = xunleiAccount,
                        baiduAccount = baiduAccount,
                        c139Account = c139Account,
                        pan123Account = pan123Account,
                        pan115Account = pan115Account,
                        guangyaAccount = guangyaAccount,
                        ilanzouAccount = ilanzouAccount,
                        lanzouAccount = lanzouAccount,
                        quarkCloudViewModel = quarkCloudViewModel,
                        ucCloudViewModel = ucCloudViewModel,
                        xunleiCloudViewModel = xunleiCloudViewModel,
                        baiduCloudViewModel = baiduCloudViewModel,
                        c139CloudViewModel = c139CloudViewModel,
                        pan123CloudViewModel = pan123CloudViewModel,
                        pan115CloudViewModel = pan115CloudViewModel,
                        guangyaCloudViewModel = guangyaCloudViewModel,
                        ilanzouCloudViewModel = ilanzouCloudViewModel,
                        lanzouCloudViewModel = lanzouCloudViewModel,
                        driveQuotaViewModel = driveQuotaViewModel,
                        onQuarkLogin = {
                            loginAddNew = false
                            viewModel.changeLoginMode(false)
                            showQuarkLogin = true
                        },
                        onQuarkLogout = { viewModel.logout() },
                        onQuarkUpdateRemark = { r -> quarkAccount?.let { viewModel.updateRemark(it.id, r) } },
                        quarkAllAccounts = quarkAccounts.map {
                            com.yunget.app.ui.items.MultiAccountRow(
                                id = it.id,
                                remark = it.remark,
                                nickname = it.nickname,
                                isPrimary = it.isPrimary,
                            )
                        },
                        onQuarkSelectPrimary = { viewModel.setPrimary(it) },
                        onQuarkDeleteAccount = { viewModel.removeAccount(it) },
                        onManageAccounts = { showAccountManager = true },
                        onDownloadStarted = { openActiveDownloads() },
                        onUCLogin = { loginAddNew = false; showUCLogin = true },
                        onUCLogout = { ucViewModel.logout() },
                        onXunleiLogin = {
                            loginAddNew = false
                            xunleiViewModel.resetLoginFlow()
                            showXunleiLogin = true
                        },
                        onXunleiLogout = { xunleiViewModel.logout() },
                        onBaiduLogin = { loginAddNew = false; showBaiduLogin = true },
                        onBaiduLogout = { baiduViewModel.logout() },
                        onC139Login = { loginAddNew = false; showC139Login = true },
                        onC139Logout = { c139ViewModel.logout() },
                        onPan123Login = { loginAddNew = false; showPan123Login = true },
                        onPan123Logout = { pan123ViewModel.logout() },
                        onPan115Login = { loginAddNew = false; showPan115Login = true },
                        onPan115Logout = { pan115ViewModel.logout() },
                        onGuangYaLogin = { loginAddNew = false; showGuangYaLogin = true },
                        onGuangYaLogout = { guangyaViewModel.logout() },
                        onILanzouLogin = { loginAddNew = false; showILanzouLogin = true },
                        onILanzouLogout = { ilanzouViewModel.logout() },
                        onLanzouLogin = { loginAddNew = false; showLanzouLogin = true },
                        onLanzouLogout = { lanzouViewModel.logout() },
                        externalAccountLabels = buildMap {
                            externalAccountsByPlatform.forEach { (id, accounts) ->
                                val primary = accounts.firstOrNull { it.isPrimary } ?: accounts.firstOrNull()
                                if (primary != null) {
                                    val label = if (accounts.size > 1) {
                                        tr("${primary.displayLabel} · 共 ${accounts.size} 个账号", "${primary.displayLabel} · ${accounts.size} accounts")
                                    } else {
                                        primary.displayLabel
                                    }
                                    put(id, label)
                                }
                            }
                        },
                        onOpenExternalDrive = { platform ->
                            externalBrowseUrl = null
                            externalBrowsePlatform = platform
                        },
                        onLoginExternalDrive = { platform ->
                            externalBrowseUrl = null
                            externalLoginAddNew = false
                            externalLoginPlatform = platform
                        },
                        platformAccounts = mapOf(
                            "quark" to quarkAccounts.map { com.yunget.app.ui.items.MultiAccountRow(it.id, it.remark, it.nickname, it.isPrimary) },
                            "uc" to ucAccounts.map { com.yunget.app.ui.items.MultiAccountRow(it.id, it.remark, it.nickname, it.isPrimary) },
                            "xunlei" to xunleiAccounts.map { com.yunget.app.ui.items.MultiAccountRow(it.id, it.remark, it.nickname, it.isPrimary) },
                            "baidu" to baiduAccounts.map { com.yunget.app.ui.items.MultiAccountRow(it.id, it.remark, it.nickname, it.isPrimary) },
                            "c139" to c139Accounts.map { com.yunget.app.ui.items.MultiAccountRow(it.id, it.remark, it.nickname, it.isPrimary) },
                            "pan123" to pan123Accounts.map { com.yunget.app.ui.items.MultiAccountRow(it.id, it.remark, it.nickname, it.isPrimary) },
                            "pan115" to pan115Accounts.map { com.yunget.app.ui.items.MultiAccountRow(it.id, it.remark, it.nickname, it.isPrimary) },
                            "guangya" to guangyaAccounts.map { com.yunget.app.ui.items.MultiAccountRow(it.id, it.remark, it.nickname, it.isPrimary) },
                            "ilanzou" to ilanzouAccounts.map { com.yunget.app.ui.items.MultiAccountRow(it.id, it.remark, it.nickname, it.isPrimary) },
                            "lanzou" to lanzouAccounts.map { com.yunget.app.ui.items.MultiAccountRow(it.id, it.remark, it.nickname, it.isPrimary) },
                        ),
                        onSelectPlatformPrimary = { platform, id ->
                            when (platform) {
                                "quark" -> viewModel.setPrimary(id)
                                "uc" -> ucViewModel.setPrimary(id)
                                "xunlei" -> xunleiViewModel.setPrimary(id)
                                "baidu" -> baiduViewModel.setPrimary(id)
                                "c139" -> c139ViewModel.setPrimary(id)
                                "pan123" -> pan123ViewModel.setPrimary(id)
                                "pan115" -> pan115ViewModel.setPrimary(id)
                                "guangya" -> guangyaViewModel.setPrimary(id)
                                "ilanzou" -> ilanzouViewModel.setPrimary(id)
                                "lanzou" -> lanzouViewModel.setPrimary(id)
                            }
                        },
                        onAddPlatformAccount = { platform ->
                            loginAddNew = true
                            when (platform) {
                                "quark" -> {
                                    viewModel.changeLoginMode(true)
                                    showQuarkLogin = true
                                }
                                "uc" -> showUCLogin = true
                                "xunlei" -> {
                                    xunleiViewModel.resetLoginFlow()
                                    showXunleiLogin = true
                                }
                                "baidu" -> showBaiduLogin = true
                                "c139" -> showC139Login = true
                                "pan123" -> showPan123Login = true
                                "pan115" -> showPan115Login = true
                                "guangya" -> showGuangYaLogin = true
                                "ilanzou" -> showILanzouLogin = true
                                "lanzou" -> showLanzouLogin = true
                            }
                        },
                        escapeRequest = driveEscapeRequest,
                    )
                    MainTab.Download -> DownloadScreen(
                        scrollBehavior,
                        downloadViewModel,
                        activeTabRequest = activeDownloadTabRequest,
                        onSelectionModeChanged = { downloadSelectionMode = it },
                        escapeRequest = downloadEscapeRequest,
                    )
                    MainTab.Settings -> {
                        val liveStats by downloadManager.stats.collectAsStateWithLifecycle()
                        SettingsScreen(
                        scrollBehavior = scrollBehavior,
                        downloadThreads = settings.downloadThreads,
                        onThreadsChange = { settings.downloadThreads = it },
                        onThemeClick = { showTheme = true },
                        onAboutClick = { showAbout = true },
                        onFaqClick = { showFaq = true },
                        onSupportClick = { showSupport = true },
                        onWhatsNewClick = { showWhatsNew = true },
                        onLogViewClick = { showLogViewer = true },
                        onAnnouncementClick = { showAnnouncement = true },
                        onFullscreenPageChanged = { settingsFullscreen = it },
                        escapeRequest = settingsEscapeRequest,
                        onAccountsRestored = { externalAccountRefresh++ },
                        backupManager = backupManager,
                        onConnectionDiagnose = { urlOverride -> downloadManager.diagnoseConnections(urlOverride = urlOverride) },
                        onConcurrentDiagnose = { downloadManager.diagnoseConcurrentTasks() },
                        diagStatusProvider = { downloadManager.diagnoseStatus },
                        diagResultProvider = { downloadManager.diagnoseLastResult },
                        // 当前生效连接数（P15）：取活跃任务里最大的那个。
                        // 为什么是"最大"而不是"求和"：这个数字是用来回答"我这个旋钮
                        // 实际开到多少"的，单任务的连接数才是那个答案；
                        // 多个任务并存时取最大，能显示引擎给某个任务放到的最高档。
                        activeConnectionsProvider = {
                            liveStats.values.maxOfOrNull { it.chunkCount }
                        },
                        onDownloadUpdateApk = { url, name, fallbackUrl, altSources, expectedSha256 ->
                            scope.launch {
                                downloadManager.enqueue(
                                    url = url,
                                    fileName = name,
                                    platform = "update",
                                    fallbackUrl = fallbackUrl,
                                    altSources = altSources,
                                    submission = DownloadSubmissionContext(expectedSha256 = expectedSha256),
                                )
                                openActiveDownloads()
                            }
                        }
                    )
                    }
                }
        }
    }
    val policyBannerContent: @Composable () -> Unit = {
        val showBanner = policyVerdict.status == VersionPolicyStatus.RESTRICT ||
            (policyVerdict.status == VersionPolicyStatus.WARN && !warnDismissedInSession)
        if (showBanner) {
            VersionPolicyTopBanner(
                verdict = policyVerdict,
                persistent = policyVerdict.status == VersionPolicyStatus.RESTRICT,
                checkingUpgrade = checkingSecurityUpgrade,
                onUpgrade = ::triggerSecurityUpgrade,
                onDismiss = { warnDismissedInSession = true },
            )
        }
    }

    MainAppShell(
        layout = windowLayout,
        currentTab = currentTab,
        onTabSelected = { tab ->
            if (tab != currentTab) haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
            currentTab = tab
        },
        settingsFullscreen = settingsFullscreen,
        hideBottomBar = currentTab == MainTab.Download && downloadSelectionMode,
        snackbarHostState = snackbarHostState,
        liquidBottomBackdrop = liquidBottomBackdrop,
        topBar = topBarContent,
        policyBanner = policyBannerContent,
        content = tabContent,
    )

    // 关于拾云：M3 Expressive 弹簧过渡 + Android 预测性返回
    AnimatedVisibility(
        visible = showAbout,
        enter = fadeIn(effectsDefault()) + scaleIn(spatialFast(), initialScale = 0.96f),
        exit = fadeOut(effectsFast()) + scaleOut(spatialFast(), targetScale = 0.97f),
        modifier = Modifier.fillMaxSize()
    ) {
        com.yunget.app.ui.components.PredictiveBackContainer(
            enabled = showAbout,
            onBack = { showAbout = false },
        ) {
            AboutScreen(
                onBack = { showAbout = false },
                onFaqClick = {
                    showAbout = false
                    showFaq = true
                },
                onWhatsNewClick = {
                    showWhatsNew = true
                },
                onSupportClick = {
                    showAbout = false
                    showSupport = true
                },
                onPreviewOnboarding = {
                    // 仅在内存切换预览态，不改写持久化 onboarding_shown 标记
                    showAbout = false
                    showOnboarding = true
                }
            )
        }
    }

    // 常见问题汇总（离线原生可搜索 + 预测性返回）
    AnimatedVisibility(
        visible = showFaq,
        enter = fadeIn(effectsDefault()) + scaleIn(spatialFast(), initialScale = 0.96f),
        exit = fadeOut(effectsFast()) + scaleOut(spatialFast(), targetScale = 0.97f),
        modifier = Modifier.fillMaxSize()
    ) {
        com.yunget.app.ui.components.PredictiveBackContainer(
            enabled = showFaq,
            onBack = { showFaq = false },
        ) {
            com.yunget.app.ui.screens.FaqScreen(
                onBack = { showFaq = false },
                quizPassed = settings.faqQuizPassed,
            )
        }
    }

    // 实时日志：叠加覆盖层 + 预测性返回
    AnimatedVisibility(
        visible = showLogViewer,
        enter = fadeIn(effectsDefault()) + scaleIn(spatialFast(), initialScale = 0.96f),
        exit = fadeOut(effectsFast()) + scaleOut(spatialFast(), targetScale = 0.97f),
        modifier = Modifier.fillMaxSize()
    ) {
        com.yunget.app.ui.components.PredictiveBackContainer(
            enabled = showLogViewer,
            onBack = { showLogViewer = false },
        ) {
            LogViewerScreen(onBack = { showLogViewer = false })
        }
    }

    // 账号管理（全平台多账号）：M3 Expressive 弹簧过渡 + 预测性返回
    AnimatedVisibility(
        visible = showAccountManager,
        enter = fadeIn(effectsDefault()) + scaleIn(spatialFast(), initialScale = 0.96f),
        exit = fadeOut(effectsFast()) + scaleOut(spatialFast(), targetScale = 0.97f),
        modifier = Modifier.fillMaxSize()
    ) {
        com.yunget.app.ui.components.PredictiveBackContainer(
            enabled = showAccountManager,
            onBack = { showAccountManager = false },
        ) {
        // 平台 id 与显示名：顺序按"常用程度"排，与网盘页一致。
        // 每个平台的账号列表映射成统一的 MultiAccountRow —— 各平台实体字段不同，
        // 但这一页只关心"谁是谁、谁是主账号"，所以在这里收敛。
        com.yunget.app.ui.screens.AccountManagerScreen(
            platforms = listOf(
                com.yunget.app.ui.screens.PlatformAccounts(
                    "quark", tr("夸克网盘", "Quark Drive"),
                    quarkAccounts.map { com.yunget.app.ui.items.MultiAccountRow(it.id, it.remark, it.nickname, it.isPrimary) },
                ),
                com.yunget.app.ui.screens.PlatformAccounts(
                    "uc", tr("UC 网盘", "UC Drive"),
                    ucAccounts.map { com.yunget.app.ui.items.MultiAccountRow(it.id, it.remark, it.nickname, it.isPrimary) },
                ),
                com.yunget.app.ui.screens.PlatformAccounts(
                    "xunlei", tr("迅雷网盘", "Xunlei Drive"),
                    xunleiAccounts.map { com.yunget.app.ui.items.MultiAccountRow(it.id, it.remark, it.nickname, it.isPrimary) },
                ),
                com.yunget.app.ui.screens.PlatformAccounts(
                    "baidu", tr("百度网盘", "Baidu Netdisk"),
                    baiduAccounts.map { com.yunget.app.ui.items.MultiAccountRow(it.id, it.remark, it.nickname, it.isPrimary) },
                ),
                com.yunget.app.ui.screens.PlatformAccounts(
                    "c139", tr("中国移动云盘", "China Mobile Cloud"),
                    c139Accounts.map { com.yunget.app.ui.items.MultiAccountRow(it.id, it.remark, it.nickname, it.isPrimary) },
                ),
                com.yunget.app.ui.screens.PlatformAccounts(
                    "pan123", tr("123 云盘", "123 Cloud"),
                    pan123Accounts.map { com.yunget.app.ui.items.MultiAccountRow(it.id, it.remark, it.nickname, it.isPrimary) },
                ),
                com.yunget.app.ui.screens.PlatformAccounts(
                    "pan115", tr("115 网盘", "115 Drive"),
                    pan115Accounts.map { com.yunget.app.ui.items.MultiAccountRow(it.id, it.remark, it.nickname, it.isPrimary) },
                ),
                com.yunget.app.ui.screens.PlatformAccounts(
                    "guangya", tr("光鸭云盘", "GuangYa Drive"),
                    guangyaAccounts.map { com.yunget.app.ui.items.MultiAccountRow(it.id, it.remark, it.nickname, it.isPrimary) },
                ),
                com.yunget.app.ui.screens.PlatformAccounts(
                    "ilanzou", tr("蓝奏云优享版", "Lanzou Premium"),
                    ilanzouAccounts.map { com.yunget.app.ui.items.MultiAccountRow(it.id, it.remark, it.nickname, it.isPrimary) },
                ),
                com.yunget.app.ui.screens.PlatformAccounts(
                    "lanzou", tr("蓝奏云", "Lanzou Cloud"),
                    lanzouAccounts.map { com.yunget.app.ui.items.MultiAccountRow(it.id, it.remark, it.nickname, it.isPrimary) },
                ),
                com.yunget.app.ui.screens.PlatformAccounts(
                    "feijipan", tr("小飞机网盘", "FeijiPan"),
                    externalAccountsByPlatform["feijipan"].orEmpty().map {
                        com.yunget.app.ui.items.MultiAccountRow(
                            id = it.id,
                            remark = it.remark,
                            nickname = it.nickname,
                            isPrimary = it.isPrimary,
                            detail = com.yunget.app.data.account.ExternalAccountStore.extractAccountDetail("feijipan", it.payload),
                        )
                    },
                    openable = true,
                ),
                com.yunget.app.ui.screens.PlatformAccounts(
                    "ctfile", tr("城通网盘", "CTFile"),
                    externalAccountsByPlatform["ctfile"].orEmpty().map {
                        com.yunget.app.ui.items.MultiAccountRow(
                            id = it.id,
                            remark = it.remark,
                            nickname = it.nickname,
                            isPrimary = it.isPrimary,
                            detail = com.yunget.app.data.account.ExternalAccountStore.extractAccountDetail("ctfile", it.payload),
                        )
                    },
                    openable = true,
                ),
                com.yunget.app.ui.screens.PlatformAccounts(
                    "aliyun", tr("阿里云盘", "Alibaba Cloud Drive"),
                    externalAccountsByPlatform["aliyun"].orEmpty().map {
                        com.yunget.app.ui.items.MultiAccountRow(
                            id = it.id,
                            remark = it.remark,
                            nickname = it.nickname,
                            isPrimary = it.isPrimary,
                            detail = com.yunget.app.data.account.ExternalAccountStore.extractAccountDetail("aliyun", it.payload),
                        )
                    },
                    openable = true,
                ),
                com.yunget.app.ui.screens.PlatformAccounts(
                    "tianyi", tr("天翼云盘", "Tianyi Cloud"),
                    externalAccountsByPlatform["tianyi"].orEmpty().map {
                        com.yunget.app.ui.items.MultiAccountRow(
                            id = it.id,
                            remark = it.remark,
                            nickname = it.nickname,
                            isPrimary = it.isPrimary,
                            detail = com.yunget.app.data.account.ExternalAccountStore.extractAccountDetail("tianyi", it.payload),
                        )
                    },
                    openable = true,
                ),
                com.yunget.app.ui.screens.PlatformAccounts(
                    "weiyun", tr("腾讯微云", "Tencent Weiyun"),
                    externalAccountsByPlatform["weiyun"].orEmpty().map {
                        com.yunget.app.ui.items.MultiAccountRow(
                            id = it.id,
                            remark = it.remark,
                            nickname = it.nickname,
                            isPrimary = it.isPrimary,
                            detail = com.yunget.app.data.account.ExternalAccountStore.extractAccountDetail("weiyun", it.payload),
                        )
                    },
                    openable = true,
                ),
                com.yunget.app.ui.screens.PlatformAccounts(
                    "wopan", tr("联通沃盘", "Unicom WoPan"),
                    externalAccountsByPlatform["wopan"].orEmpty().map {
                        com.yunget.app.ui.items.MultiAccountRow(
                            id = it.id,
                            remark = it.remark,
                            nickname = it.nickname,
                            isPrimary = it.isPrimary,
                            detail = com.yunget.app.data.account.ExternalAccountStore.extractAccountDetail("wopan", it.payload),
                        )
                    },
                    openable = true,
                ),
                com.yunget.app.ui.screens.PlatformAccounts(
                    "pikpak", "PikPak",
                    externalAccountsByPlatform["pikpak"].orEmpty().map {
                        com.yunget.app.ui.items.MultiAccountRow(
                            id = it.id,
                            remark = it.remark,
                            nickname = it.nickname,
                            isPrimary = it.isPrimary,
                            detail = com.yunget.app.data.account.ExternalAccountStore.extractAccountDetail("pikpak", it.payload),
                        )
                    },
                    openable = true,
                ),
            ),
            onBack = { showAccountManager = false },
            onSelectPrimary = { platform, id ->
                when (platform) {
                    "quark" -> viewModel.setPrimary(id)
                    "uc" -> ucViewModel.setPrimary(id)
                    "xunlei" -> xunleiViewModel.setPrimary(id)
                    "baidu" -> baiduViewModel.setPrimary(id)
                    "c139" -> c139ViewModel.setPrimary(id)
                    "pan123" -> pan123ViewModel.setPrimary(id)
                    "pan115" -> pan115ViewModel.setPrimary(id)
                    "guangya" -> guangyaViewModel.setPrimary(id)
                    "ilanzou" -> ilanzouViewModel.setPrimary(id)
                    "lanzou" -> lanzouViewModel.setPrimary(id)
                    "feijipan", "ctfile", "aliyun", "tianyi", "weiyun", "wopan", "pikpak" -> {
                        if (externalAccountStore.setPrimary(platform, id)) {
                            externalAccountRefresh++
                        }
                    }
                }
            },
            onDeleteAccount = { platform, id ->
                when (platform) {
                    "quark" -> viewModel.removeAccount(id)
                    "uc" -> ucViewModel.removeAccount(id)
                    "xunlei" -> xunleiViewModel.removeAccount(id)
                    "baidu" -> baiduViewModel.removeAccount(id)
                    "c139" -> c139ViewModel.removeAccount(id)
                    "pan123" -> pan123ViewModel.removeAccount(id)
                    "pan115" -> pan115ViewModel.removeAccount(id)
                    "guangya" -> guangyaViewModel.removeAccount(id)
                    "ilanzou" -> ilanzouViewModel.removeAccount(id)
                    "lanzou" -> lanzouViewModel.removeAccount(id)
                    "feijipan", "ctfile", "aliyun", "tianyi", "weiyun", "wopan", "pikpak" -> {
                        if (externalAccountStore.deleteAccount(platform, id)) {
                            externalAccountRefresh++
                            if (externalAccountStore.loadAll(platform).isEmpty()) {
                                com.yunget.app.ui.login.clearExternalDriveSession(platform) { cleared ->
                                    if (!cleared) {
                                        SnackbarController.show(tr("已移除拾云中的账号记录。请在官网退出网页会话，或更新系统 WebView。", "Removed account record from Shiyun. Sign out of the web session on the official site, or update system WebView."))
                                    }
                                }
                            }
                        }
                    }
                }
            },
            // 从账号管理页直接再加一个号：先关掉这一页，再打开对应平台的登录页。
            // 登录页自己会在「已有账号」时显示"保存为新增账号"开关，所以这里
            // 不需要额外传"这次是新增"的意图 —— 由用户在那个开关上决定。
            onAddAccount = { platform ->
                showAccountManager = false
                loginAddNew = true
                when (platform) {
                    "quark" -> {
                        viewModel.changeLoginMode(true)
                        showQuarkLogin = true
                    }
                    "uc" -> showUCLogin = true
                    "xunlei" -> {
                        xunleiViewModel.resetLoginFlow()
                        showXunleiLogin = true
                    }
                    "baidu" -> showBaiduLogin = true
                    "c139" -> showC139Login = true
                    "pan123" -> showPan123Login = true
                    "pan115" -> showPan115Login = true
                    "guangya" -> showGuangYaLogin = true
                    "ilanzou" -> showILanzouLogin = true
                    "lanzou" -> showLanzouLogin = true
                    "feijipan", "ctfile", "aliyun", "tianyi", "weiyun", "wopan", "pikpak" -> {
                        loginAddNew = false
                        externalLoginAddNew = true
                        externalLoginPlatform = platform
                    }
                }
            },
            onOpenAccount = { platform, _ ->
                if (platform == "feijipan") {
                    showAccountManager = false
                    externalBrowsePlatform = "feijipan"
                } else if (platform in setOf("ctfile", "aliyun", "tianyi", "weiyun", "wopan", "pikpak")) {
                    showAccountManager = false
                    externalBrowseUrl = null
                    externalBrowsePlatform = platform
                }
            },
        )
        }
    }

    AnimatedVisibility(
        visible = externalLoginPlatform != null,
        enter = fadeIn(effectsDefault()) + scaleIn(motionTween(220), initialScale = 0.96f),
        exit = fadeOut(effectsFast()) + scaleOut(motionTween(160), targetScale = 0.96f),
        modifier = Modifier.fillMaxSize(),
    ) {
        externalLoginPlatform?.let { platform ->
            com.yunget.app.ui.login.ExternalDriveLoginScreen(
                platform = platform,
                downloadManager = downloadManager,
                initialAddNew = externalLoginAddNew,
                onBack = {
                    externalLoginPlatform = null
                    externalLoginAddNew = false
                },
                onSaved = {
                    externalLoginPlatform = null
                    externalLoginAddNew = false
                    externalAccountRefresh++
                    showAccountManager = true
                },
                onDownloaded = {
                    externalLoginPlatform = null
                    externalLoginAddNew = false
                    openActiveDownloads()
                },
            )
        }
    }

    AnimatedVisibility(
        visible = externalBrowsePlatform != null,
        enter = fadeIn(effectsDefault()) + scaleIn(motionTween(220), initialScale = 0.96f),
        exit = fadeOut(effectsFast()) + scaleOut(motionTween(160), targetScale = 0.96f),
        modifier = Modifier.fillMaxSize(),
    ) {
        val browsePlatform = externalBrowsePlatform
        if (browsePlatform != null && externalBrowseUrl == null &&
            com.yunget.app.data.network.NativeExternalDriveRegistry.isNativeSupported(browsePlatform)
        ) {
            val webFallbackUrl = com.yunget.app.ui.login.externalDrives[browsePlatform]?.url
            com.yunget.app.ui.screens.NativeExternalDriveScreen(
                platform = browsePlatform,
                downloadManager = downloadManager,
                onBack = {
                    externalBrowsePlatform = null
                    externalBrowseUrl = null
                },
                onDownloaded = {
                    externalBrowsePlatform = null
                    externalBrowseUrl = null
                    openActiveDownloads()
                },
                onRelogin = {
                    externalBrowsePlatform = null
                    externalBrowseUrl = null
                    externalLoginAddNew = false
                    externalLoginPlatform = browsePlatform
                },
                onOpenWebFallback = webFallbackUrl?.let { fallbackUrl ->
                    { externalBrowseUrl = fallbackUrl }
                },
                onAddAccount = {
                    externalBrowsePlatform = null
                    externalBrowseUrl = null
                    externalLoginAddNew = true
                    externalLoginPlatform = browsePlatform
                },
                onAccountsChanged = { externalAccountRefresh++ },
            )
        } else {
            externalBrowsePlatform?.let { platform ->
                com.yunget.app.ui.login.ExternalDriveLoginScreen(
                    platform = platform,
                    downloadManager = downloadManager,
                    initialUrl = externalBrowseUrl,
                    browseMode = true,
                    onBack = {
                        externalBrowsePlatform = null
                        externalBrowseUrl = null
                    },
                    onSaved = { externalAccountRefresh++ },
                    onDownloaded = {
                        externalBrowsePlatform = null
                        externalBrowseUrl = null
                        openActiveDownloads()
                    },
                )
            }
        }
    }

    // 公告与社区：M3 Expressive 弹簧过渡 + 预测性返回
    AnimatedVisibility(
        visible = showAnnouncement,
        enter = fadeIn(effectsDefault()) + scaleIn(spatialFast(), initialScale = 0.96f),
        exit = fadeOut(effectsFast()) + scaleOut(spatialFast(), targetScale = 0.97f),
        modifier = Modifier.fillMaxSize()
    ) {
        com.yunget.app.ui.components.PredictiveBackContainer(
            enabled = showAnnouncement,
            onBack = { showAnnouncement = false },
        ) {
            com.yunget.app.ui.screens.AnnouncementScreen(
                onBack = { showAnnouncement = false },
            )
        }
    }

    AnimatedVisibility(
        visible = showSupport,
        enter = fadeIn(effectsDefault()) + scaleIn(spatialFast(), initialScale = 0.96f),
        exit = fadeOut(effectsFast()) + scaleOut(spatialFast(), targetScale = 0.97f),
        modifier = Modifier.fillMaxSize()
    ) {
        com.yunget.app.ui.components.PredictiveBackContainer(
            enabled = showSupport,
            onBack = { showSupport = false },
        ) {
            SupportScreen(
                onBack = { showSupport = false }
            )
        }
    }

    // 主题与外观：M3 Expressive 弹簧过渡 + 预测性返回
    AnimatedVisibility(
        visible = showTheme,
        enter = fadeIn(effectsDefault()) + scaleIn(spatialFast(), initialScale = 0.96f),
        exit = fadeOut(effectsFast()) + scaleOut(spatialFast(), targetScale = 0.97f),
        modifier = Modifier.fillMaxSize()
    ) {
        com.yunget.app.ui.components.PredictiveBackContainer(
            enabled = showTheme,
            onBack = { showTheme = false },
        ) {
            ThemeScreen(
                onBack = { showTheme = false }
            )
        }
    }

    // 网盘链接收藏：叠加覆盖层 + 预测性返回
    AnimatedVisibility(
        visible = showBookmarks,
        enter = fadeIn(effectsDefault()) + scaleIn(spatialFast(), initialScale = 0.96f),
        exit = fadeOut(effectsFast()) + scaleOut(spatialFast(), targetScale = 0.97f),
        modifier = Modifier.fillMaxSize()
    ) {
        com.yunget.app.ui.components.PredictiveBackContainer(
            enabled = showBookmarks,
            onBack = { showBookmarks = false },
        ) {
            BookmarkScreen(
                viewModel = bookmarkViewModel,
                onBack = { showBookmarks = false },
                onResolve = { link, pwd ->
                    showBookmarks = false
                    currentTab = MainTab.Resolve
                    resolveViewModel.startResolve(link, pwd)
                }
            )
        }
    }
    }
    }
    }


    // 首次下载引导：加入「忽略电池优化」白名单（锁屏保持下载生效的前提）
    if (showBatteryGuide) {
        AlertDialog(
            onDismissRequest = { showBatteryGuide = false },
            title = { Text(tr("保持后台下载", "Keep downloading in background")) },
            text = {
                Text(
                    text = tr("「锁屏后保持下载」已开启，但应用尚未加入「忽略电池优化」白名单，息屏后可能被系统中断下载。是否前往系统设置？", "Keep downloading when locked is on, but the app is not on the battery optimization allowlist; downloads may be interrupted when the screen turns off. Open system settings?"),
                    style = MaterialTheme.typography.bodyMedium
                )
            },
            confirmButton = {
                TextButton(
                    onClick = {
                        showBatteryGuide = false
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
                TextButton(onClick = { showBatteryGuide = false }) { Text(tr("暂不", "Not now")) }
            }
        )
    }

    // 发现新版本弹窗（覆盖在主页之上）
    if (showWhatsNew) {
        val pkgInfo = remember(context) {
            runCatching { context.packageManager.getPackageInfo(context.packageName, 0) }.getOrNull()
        }
        val verName = pkgInfo?.versionName ?: UpdateChecker.currentVersion(context)
        val verCode = pkgInfo?.versionCode ?: 125
        com.yunget.app.ui.components.ShiyunWhatsNewSheet(
            versionName = verName,
            versionCode = verCode,
            onDismiss = {
                showWhatsNew = false
                settings.lastSeenWhatsNewVersion = verName
            },
            onOpenSupport = {
                settings.lastSeenWhatsNewVersion = verName
                showSupport = true
            },
            onOpenAbout = {
                settings.lastSeenWhatsNewVersion = verName
                showAbout = true
            },
            onOpenMigrationCenter = {
                settings.lastSeenWhatsNewVersion = verName
                showMigrationPrep = true
            },
        )
    }

    if (showMigrationPrep) {
        com.yunget.app.ui.components.MigrationPrepDialog(
            onDismiss = { showMigrationPrep = false },
            onRepairDownloadDir = {
                showMigrationPrep = false
                currentTab = MainTab.Settings
            },
        )
    }

    pendingRelease?.let { release ->
        if (showUpdateDialog) {
            UpdateDialog(
                currentVersion = UpdateChecker.currentVersion(context),
                release = release,
                onDownload = {
                    showUpdateDialog = false
                    // 优先走 Cloudflare 边缘直链，保留 cdn.gh-proxy.org 与 GitHub 原链回退，并透传 SHA-256 校验
                    val apk = UpdateChecker.selectApk(release, Build.SUPPORTED_ABIS.toList())
                    if (apk != null) {
                        val deltaAvailable = UpdateChecker.selectDeltaPatch(release, apk, UpdateChecker.currentVersion(context)) != null
                        val plan = UpdateChecker.buildDownloadPlan(release, apk, preferGhProxy = false, mirrorPrefixes = UpdateChecker.mirrorPrefixesFor(context))
                        val enqueueFull: (String?) -> Unit = { fallbackReason ->
                            scope.launch {
                                if (!fallbackReason.isNullOrBlank()) {
                                    SnackbarController.show(tr("增量更新未命中（$fallbackReason），已自动回退下载完整安装包", "Incremental update missed ($fallbackReason); fall back to full package download"))
                                }
                                downloadManager.enqueue(
                                    url = plan.primaryUrl,
                                    fileName = apk.name,
                                    platform = "update",
                                    fallbackUrl = plan.fallbackUrl,
                                    altSources = plan.altSources,
                                    submission = DownloadSubmissionContext(expectedSha256 = plan.expectedSha256),
                                )
                                if (!policyVerdict.status.isHardBlocked) {
                                    openActiveDownloads()
                                }
                            }
                        }
                        if (deltaAvailable) {
                            com.yunget.app.data.update.DeltaUpdateCoordinator.start(
                                context = context,
                                release = release,
                                targetApk = apk,
                                preferGhProxy = false,
                                onFallbackFullApk = { reason -> enqueueFull(reason) },
                            )
                        } else {
                            enqueueFull(null)
                            SnackbarController.show(
                                if (policyVerdict.status.isHardBlocked) tr("已加入后台下载，完成后请从系统通知栏点击安装", "Added to background downloads; tap Install from the system notification when done")
                                else tr("已加入下载，完成后点击「打开」即可安装", "Added to downloads; tap Open to install when done")
                            )
                        }
                    } else {
                        val hasAnyApk = release.assets.any { it.name.endsWith(".apk", ignoreCase = true) }
                        SnackbarController.show(if (hasAnyApk) tr("当前设备架构暂无匹配 APK", "No matching APK for this device architecture") else tr("未找到 APK 下载链接", "No APK download link found"))
                    }
                },
                onDownloadMirror = {
                    showUpdateDialog = false
                    // 备用镜像下载：优先 cdn.gh-proxy.org，保留边缘直链与 GitHub 原链回退
                    val apk = UpdateChecker.selectApk(release, Build.SUPPORTED_ABIS.toList())
                    if (apk != null) {
                        val deltaAvailable = UpdateChecker.selectDeltaPatch(release, apk, UpdateChecker.currentVersion(context)) != null
                        val plan = UpdateChecker.buildDownloadPlan(release, apk, preferGhProxy = true, mirrorPrefixes = UpdateChecker.mirrorPrefixesFor(context))
                        val enqueueFull: (String?) -> Unit = { fallbackReason ->
                            scope.launch {
                                if (!fallbackReason.isNullOrBlank()) {
                                    SnackbarController.show(tr("增量更新未命中（$fallbackReason），已自动回退通过镜像站下载完整包", "Incremental update missed ($fallbackReason); fall back to full package download via mirror"))
                                }
                                downloadManager.enqueue(
                                    url = plan.primaryUrl,
                                    fileName = apk.name,
                                    platform = "update",
                                    fallbackUrl = plan.fallbackUrl,
                                    altSources = plan.altSources,
                                    submission = DownloadSubmissionContext(expectedSha256 = plan.expectedSha256),
                                )
                                if (!policyVerdict.status.isHardBlocked) {
                                    openActiveDownloads()
                                }
                            }
                        }
                        if (deltaAvailable) {
                            com.yunget.app.data.update.DeltaUpdateCoordinator.start(
                                context = context,
                                release = release,
                                targetApk = apk,
                                preferGhProxy = true,
                                onFallbackFullApk = { reason -> enqueueFull(reason) },
                            )
                        } else {
                            enqueueFull(null)
                            SnackbarController.show(
                                if (policyVerdict.status.isHardBlocked) tr("已通过镜像站加入后台下载，完成后请从系统通知栏点击安装", "Added via mirror to background downloads; tap Install from the system notification when done")
                                else tr("已通过镜像站加入下载，完成后点击「打开」即可安装", "Added via mirror; tap Open to install when done")
                            )
                        }
                    } else {
                        val hasAnyApk = release.assets.any { it.name.endsWith(".apk", ignoreCase = true) }
                        SnackbarController.show(if (hasAnyApk) tr("当前设备架构暂无匹配 APK", "No matching APK for this device architecture") else tr("未找到 APK 下载链接", "No APK download link found"))
                    }
                },
                onLater = { showUpdateDialog = false },
                onIgnore = {
                    context.getSharedPreferences("yunget_prefs", android.content.Context.MODE_PRIVATE)
                        .edit()
                        .putString("ignored_version", release.tagName)
                        .apply()
                    showUpdateDialog = false
                }
            )
        }
    }

    // 全局增量更新进度与就绪安装弹窗（跨页面持久展示，防止黑盒等待或系统拦截自动调起后丢失安装包）
    val deltaUpdateState by com.yunget.app.data.update.DeltaUpdateCoordinator.state.collectAsStateWithLifecycle()
    when (val st = deltaUpdateState) {
        com.yunget.app.data.update.DeltaUpdateCoordinator.State.Idle -> Unit
        is com.yunget.app.data.update.DeltaUpdateCoordinator.State.Downloading -> {
            val pct = if (st.totalBytes > 0L) (st.downloadedBytes.toFloat() / st.totalBytes.toFloat()).coerceIn(0f, 1f) else -1f
            val dlText = android.text.format.Formatter.formatShortFileSize(context, st.downloadedBytes)
            val totalText = if (st.totalBytes > 0L) android.text.format.Formatter.formatShortFileSize(context, st.totalBytes) else tr("未知大小", "Unknown size")
            val speedText = if (st.speedBps > 0L) " · ${android.text.format.Formatter.formatShortFileSize(context, st.speedBps)}/s" else ""
            AlertDialog(
                onDismissRequest = {},
                title = { Text(tr("正在增量更新至 ${st.targetVersion}", "Updating incrementally to ${st.targetVersion}")) },
                text = {
                    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                        Text(
                            text = tr("正在下载增量补丁：${st.patchName}", "Downloading incremental patch: ${st.patchName}"),
                            style = MaterialTheme.typography.bodyMedium,
                        )
                        if (pct >= 0f) {
                            com.yunget.app.ui.miuix.LinearProgressIndicator(
                                progress = { pct },
                                modifier = Modifier.fillMaxWidth(),
                            )
                            Text(
                                text = tr("已下载 $dlText / $totalText（${(pct * 100).toInt()}%）$speedText", "Downloaded $dlText / $totalText (${(pct * 100).toInt()}%)$speedText"),
                                style = MaterialTheme.typography.labelMedium,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                            )
                        } else {
                            com.yunget.app.ui.miuix.LinearProgressIndicator(modifier = Modifier.fillMaxWidth())
                            Text(
                                text = tr("已下载 $dlText$speedText", "Downloaded $dlText$speedText"),
                                style = MaterialTheme.typography.labelMedium,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                            )
                        }
                    }
                },
                confirmButton = {
                    TextButton(onClick = { com.yunget.app.data.update.DeltaUpdateCoordinator.cancel() }) {
                        Text(tr("取消", "Cancel"))
                    }
                },
            )
        }
        is com.yunget.app.data.update.DeltaUpdateCoordinator.State.Merging -> {
            AlertDialog(
                onDismissRequest = {},
                title = { Text(tr("正在合并安装包 ${st.targetVersion}", "Merging package ${st.targetVersion}")) },
                text = {
                    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                        Text(text = st.stageText, style = MaterialTheme.typography.bodyMedium)
                        com.yunget.app.ui.miuix.LinearProgressIndicator(modifier = Modifier.fillMaxWidth())
                    }
                },
                confirmButton = {
                    TextButton(onClick = { com.yunget.app.data.update.DeltaUpdateCoordinator.cancel() }) {
                        Text(tr("取消", "Cancel"))
                    }
                },
            )
        }
        is com.yunget.app.data.update.DeltaUpdateCoordinator.State.ReadyToInstall -> {
            AlertDialog(
                onDismissRequest = { com.yunget.app.data.update.DeltaUpdateCoordinator.dismiss() },
                title = { Text(tr("增量更新已就绪（${st.targetVersion}）", "Incremental update ready (${st.targetVersion})")) },
                text = {
                    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        Text(
                            text = tr("新安装包已在本地合并完成并通过 SHA-256 与签名证书校验。", "The new package was merged locally and passed SHA-256 and signing certificate verification."),
                            style = MaterialTheme.typography.bodyMedium,
                        )
                        if (!st.launchError.isNullOrBlank()) {
                            Text(
                                text = st.launchError,
                                style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.error,
                            )
                        } else {
                            Text(
                                text = tr("若系统安装界面未自动弹出，请直接点击下方「立即安装」。", "If the system installer did not open automatically, tap Install now below."),
                                style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                            )
                        }
                    }
                },
                confirmButton = {
                    TextButton(onClick = { com.yunget.app.data.update.DeltaUpdateCoordinator.retryInstall(context) }) {
                        Text(if (st.needsUnknownSourcesPermission) tr("前往授权 / 立即安装", "Grant permission / Install now") else tr("立即安装", "Install now"))
                    }
                },
                dismissButton = {
                    TextButton(onClick = { com.yunget.app.data.update.DeltaUpdateCoordinator.dismiss() }) {
                        Text(tr("稍后", "Later"))
                    }
                },
            )
        }
    }

    if (showAnalyticsDisclosure) {
        AnalyticsDisclosureDialog(
            onFinished = { showAnalyticsDisclosure = false },
        )
    }

    // 本机密钥失效提示：只在「真的丢了密钥、凭证已被清空」时弹一次（标记由数据层写入）。
    // 这里**不可关闭**（onDismissRequest 为空）：用户必须看到「为什么突然要重新登录」，
    // 否则只会觉得账号莫名消失。
    if (credentialLostNotice && !showAnalyticsDisclosure) {
        AlertDialog(
            onDismissRequest = { },
            title = { Text(CredentialStore.LOST_TITLE) },
            text = { Text(CredentialStore.LOST_MESSAGE) },
            confirmButton = {
                TextButton(onClick = {
                    CredentialStore.consumeKeyLostNotice(context)
                    credentialLostNotice = false
                }) { Text(tr("知道了", "Got it")) }
            }
        )
    }

    if (showProviderConcurrencyNotice && !showAnalyticsDisclosure && !credentialLostNotice && !showProviderConcurrencyDialog) {
        com.yunget.app.ui.components.ProviderConcurrencyNoticeDialog(
            globalConnections = settings.downloadThreads,
            onOpenQuickTune = {
                settings.providerConcurrencyNoticeAckVersion = com.yunget.app.data.download.ProviderDownloadPolicy.CONCURRENCY_NOTICE_VERSION
                showProviderConcurrencyNotice = false
                providerSafeCapEnabled = settings.providerSafeCapEnabled
                providerThreadOverrides = settings.providerThreadOverrides
                showProviderConcurrencyDialog = true
            },
            onDismissForever = {
                settings.providerConcurrencyNoticeAckVersion = com.yunget.app.data.download.ProviderDownloadPolicy.CONCURRENCY_NOTICE_VERSION
                showProviderConcurrencyNotice = false
            },
        )
    }

    if (showProviderConcurrencyDialog) {
        val maxAllowed = if (settings.downloadEngineId == com.yunget.app.data.download.NativePreviewRouting.ENGINE_ID) {
            SettingsRepository.MAX_DOWNLOAD_THREADS
        } else {
            SettingsRepository.COMPAT_DOWNLOAD_THREADS
        }
        com.yunget.app.ui.components.ProviderConcurrencyQuickDialog(
            globalConnections = settings.downloadThreads,
            maxAllowedConnections = maxAllowed,
            safeCapEnabled = providerSafeCapEnabled,
            overrides = providerThreadOverrides,
            onSafeCapEnabledChange = { enabled ->
                providerSafeCapEnabled = enabled
                settings.providerSafeCapEnabled = enabled
            },
            onOverrideChange = { key, value ->
                val next = providerThreadOverrides.toMutableMap()
                if (value == null) next.remove(key) else next[key] = value
                providerThreadOverrides = next
                settings.providerThreadOverrides = next
            },
            onResetAll = {
                providerSafeCapEnabled = true
                providerThreadOverrides = emptyMap()
                settings.providerSafeCapEnabled = true
                settings.providerThreadOverrides = emptyMap()
                SnackbarController.show(tr("已恢复全部分网盘默认安全并发", "All per-drive safe concurrency limits restored"))
            },
            onDismiss = { showProviderConcurrencyDialog = false },
        )
    }

    if (showPolicyBackupMenu) {
        AlertDialog(
            onDismissRequest = { showPolicyBackupMenu = false },
            title = { Text(tr("导出 / 备份本地数据与账号", "Export / back up local data and accounts")) },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    Text(
                        tr("请选择备份方式，可将已登录网盘凭据、收藏夹与下载配置完整带走迁移：", "Choose a backup method to migrate signed-in drive credentials, bookmarks and download settings:"),
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                    )
                    Button(
                        onClick = {
                            showPolicyBackupMenu = false
                            showPolicyLocalExportDialog = true
                        },
                        modifier = Modifier.fillMaxWidth(),
                    ) {
                        Text(tr("本地加密导出到下载目录", "Export encrypted locally to download folder"))
                    }
                    FilledTonalButton(
                        onClick = {
                            showPolicyBackupMenu = false
                            showPolicyWebDavDialog = true
                        },
                        modifier = Modifier.fillMaxWidth(),
                    ) {
                        Text(tr("WebDAV 加密备份 / 同步", "WebDAV encrypted backup / sync"))
                    }
                }
            },
            confirmButton = {},
            dismissButton = {
                TextButton(onClick = { showPolicyBackupMenu = false }) { Text(tr("关闭", "Close")) }
            },
        )
    }

    if (showPolicyWebDavDialog) {
        WebDavBackupDialog(
            onDismiss = { showPolicyWebDavDialog = false },
            exportSnapshot = {
                AndroidWebDavSync.exportSnapshot(backupManager, settings, db.bookmarkDao())
            },
            restoreSnapshot = { snapshot ->
                val restored = AndroidWebDavSync.restoreSnapshot(
                    snapshot, backupManager, settings, db.bookmarkDao(),
                )
                withContext(Dispatchers.Main) {
                    externalAccountRefresh++
                }
                restored
            },
            initialUrl = settings.webdavUrl,
            initialUser = settings.webdavUser,
            onRememberEndpoint = { u, usr ->
                settings.webdavUrl = u
                settings.webdavUser = usr
            },
        )
    }

    if (showPolicyLocalExportDialog) {
        PolicyExportAuthDialog(
            onDismiss = { showPolicyLocalExportDialog = false },
            onConfirm = { password, onlyLoggedIn ->
                showPolicyLocalExportDialog = false
                scope.launch {
                    val content = runCatching {
                        withContext(Dispatchers.IO) { backupManager.export(password, onlyLoggedIn) }
                    }.getOrNull()
                    if (content == null) {
                        SnackbarController.show(tr("导出失败", "Export failed"))
                        return@launch
                    }
                    val saved = withContext(Dispatchers.IO) {
                        backupManager.saveToDownloads(context, content, encrypted = true)
                    }
                    SnackbarController.show(if (saved) tr("已加密导出到下载目录", "Exported encrypted to download folder") else tr("导出失败", "Export failed"))
                }
            },
        )
    }
}

@Composable
private fun VersionPolicyTopBanner(
    verdict: VersionPolicyVerdict,
    persistent: Boolean,
    checkingUpgrade: Boolean,
    onUpgrade: () -> Unit,
    onDismiss: () -> Unit,
) {
    val container = if (persistent) {
        MaterialTheme.colorScheme.errorContainer
    } else {
        MaterialTheme.colorScheme.secondaryContainer
    }
    val onContainer = if (persistent) {
        MaterialTheme.colorScheme.onErrorContainer
    } else {
        MaterialTheme.colorScheme.onSecondaryContainer
    }
    Surface(
        color = container,
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 12.dp, vertical = 6.dp),
        shape = RoundedCornerShape(14.dp),
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 12.dp, vertical = 10.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            Icon(
                imageVector = Icons.Outlined.SystemUpdate,
                contentDescription = null,
                tint = onContainer,
                modifier = Modifier.size(20.dp),
            )
            Column(
                modifier = Modifier.weight(1f),
                verticalArrangement = Arrangement.spacedBy(2.dp),
            ) {
                Text(
                    text = verdict.displayTitle() + if (verdict.targetVersion.isNotBlank()) "（${verdict.targetVersion}）" else "",
                    style = MaterialTheme.typography.labelLarge,
                    fontWeight = FontWeight.SemiBold,
                    color = onContainer,
                )
                Text(
                    text = verdict.displayMessage(),
                    style = MaterialTheme.typography.bodySmall,
                    color = onContainer,
                )
            }
            TextButton(
                enabled = !checkingUpgrade,
                onClick = onUpgrade,
            ) {
                Text(if (checkingUpgrade) tr("检查中…", "Checking…") else tr("立即升级", "Upgrade now"), color = onContainer, fontWeight = FontWeight.SemiBold)
            }
            if (!persistent) {
                IconButton(onClick = onDismiss, modifier = Modifier.size(28.dp)) {
                    Icon(
                        imageVector = Icons.Outlined.Close,
                        contentDescription = tr("稍后", "Later"),
                        tint = onContainer,
                        modifier = Modifier.size(18.dp),
                    )
                }
            }
        }
    }
}

@Composable
private fun VersionPolicyBlockingScreen(
    verdict: VersionPolicyVerdict,
    checkingUpgrade: Boolean,
    rechecking: Boolean,
    snackbarHostState: com.yunget.app.ui.miuix.SnackbarHostState,
    onUpgrade: () -> Unit,
    onOpenDownloadPage: () -> Unit,
    onBackupExport: () -> Unit,
    onRecheck: () -> Unit,
) {
    BackHandler(enabled = true) {
        // 阻断期间禁止返回绕过，引导用户升级或导出备份
    }
    Scaffold(
        modifier = Modifier.fillMaxSize(),
        snackbarHost = { SnackbarHost(snackbarHostState) },
    ) { innerPadding ->
        Box(
            modifier = Modifier
                .fillMaxSize()
                .padding(innerPadding)
                .padding(horizontal = 24.dp, vertical = 20.dp),
            contentAlignment = Alignment.Center,
        ) {
            Column(
                modifier = Modifier
                    .widthIn(max = 460.dp)
                    .verticalScroll(rememberScrollState()),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(16.dp),
            ) {
                Surface(
                    modifier = Modifier.size(64.dp),
                    shape = RoundedCornerShape(18.dp),
                    color = MaterialTheme.colorScheme.errorContainer,
                ) {
                    Box(contentAlignment = Alignment.Center) {
                        Icon(
                            imageVector = Icons.Outlined.Security,
                            contentDescription = null,
                            tint = MaterialTheme.colorScheme.onErrorContainer,
                            modifier = Modifier.size(32.dp),
                        )
                    }
                }
                Text(
                    text = verdict.displayTitle(),
                    style = MaterialTheme.typography.headlineSmall,
                    fontWeight = FontWeight.SemiBold,
                    textAlign = TextAlign.Center,
                )
                if (verdict.targetVersion.isNotBlank()) {
                    Surface(
                        color = MaterialTheme.colorScheme.primaryContainer,
                        shape = RoundedCornerShape(999.dp),
                    ) {
                        Text(
                            text = tr("建议升级至 ${verdict.targetVersion}", "Upgrade to ${verdict.targetVersion} recommended"),
                            modifier = Modifier.padding(horizontal = 12.dp, vertical = 4.dp),
                            style = MaterialTheme.typography.labelMedium,
                            color = MaterialTheme.colorScheme.onPrimaryContainer,
                        )
                    }
                }
                Text(
                    text = verdict.displayMessage(),
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    textAlign = TextAlign.Center,
                )
                Spacer(Modifier.size(4.dp))
                Button(
                    enabled = !checkingUpgrade,
                    onClick = onUpgrade,
                    modifier = Modifier.fillMaxWidth(),
                ) {
                    Icon(Icons.Outlined.Download, contentDescription = null, modifier = Modifier.size(18.dp))
                    Spacer(Modifier.width(8.dp))
                    Text(if (checkingUpgrade) tr("正在获取安全更新…", "Fetching security update…") else tr("立即下载并安全升级", "Download & upgrade now"))
                }
                if (verdict.allowBackupExport) {
                    FilledTonalButton(
                        onClick = onBackupExport,
                        modifier = Modifier.fillMaxWidth(),
                    ) {
                        Icon(Icons.Outlined.Backup, contentDescription = null, modifier = Modifier.size(18.dp))
                        Spacer(Modifier.width(8.dp))
                        Text(tr("导出 / 备份本地数据与账号", "Export / back up local data and accounts"))
                    }
                }
                OutlinedButton(
                    enabled = !rechecking,
                    onClick = onRecheck,
                    modifier = Modifier.fillMaxWidth(),
                ) {
                    Icon(Icons.Outlined.Refresh, contentDescription = null, modifier = Modifier.size(18.dp))
                    Spacer(Modifier.width(8.dp))
                    Text(if (rechecking) tr("正在重新检查…", "Rechecking…") else tr("重新检查状态", "Re-check status"))
                }
                TextButton(onClick = onOpenDownloadPage) {
                    Text(tr("在浏览器中打开官方下载页", "Open official download page in browser"))
                }
            }
        }
    }
}

@Composable
private fun PolicyExportAuthDialog(
    onDismiss: () -> Unit,
    onConfirm: (password: String, onlyLoggedIn: Boolean) -> Unit,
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
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
                OutlinedTextField(
                    value = password,
                    onValueChange = { password = it },
                    modifier = Modifier.fillMaxWidth(),
                    label = { Text(tr("加密密码（至少 8 位）", "Encryption password (at least 8 characters)")) },
                    visualTransformation = PasswordVisualTransformation(),
                    keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Password),
                    singleLine = true,
                )
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    RadioButton(selected = onlyLoggedIn, onClick = { onlyLoggedIn = true })
                    Spacer(Modifier.width(8.dp))
                    Text(tr("仅导出当前已登录的网盘", "Only export currently signed-in drives"), style = MaterialTheme.typography.bodyMedium)
                }
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    RadioButton(selected = !onlyLoggedIn, onClick = { onlyLoggedIn = false })
                    Spacer(Modifier.width(8.dp))
                    Text(tr("导出全部绑定的网盘", "Export all linked drives"), style = MaterialTheme.typography.bodyMedium)
                }
            }
        },
        confirmButton = {
            Button(
                onClick = { onConfirm(password, onlyLoggedIn) },
                enabled = password.length >= 8,
            ) { Text(tr("导出", "Export")) }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) { Text(tr("取消", "Cancel")) }
        },
    )
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun MainAppBar(
    tab: MainTab,
    scrollBehavior: com.yunget.app.ui.miuix.TopAppBarScrollBehavior? = null,
    onBookmarks: () -> Unit = {},
    onProviderConcurrency: () -> Unit = {},
) {
    val title = if (tab == MainTab.Resolve) tr("拾云", "Shiyun") else tab.title
    val haptic = LocalHapticFeedback.current
    val actions: @Composable RowScope.() -> Unit = {
        val actionTint = MaterialTheme.colorScheme.onSurface
        if (tab == MainTab.Resolve) {
            top.yukonga.miuix.kmp.basic.IconButton(onClick = {
                haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                onBookmarks()
            }) {
                Icon(Icons.Outlined.Bookmarks, contentDescription = tr("收藏网盘链接", "Saved links"), tint = actionTint)
            }
        }
        if (tab == MainTab.Download) {
            top.yukonga.miuix.kmp.basic.IconButton(onClick = {
                haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                onProviderConcurrency()
            }) {
                Icon(
                    Icons.Outlined.Tune,
                    contentDescription = tr("分网盘并发快捷调节", "Per-provider concurrency"),
                    tint = actionTint,
                )
            }
        }
        Spacer(Modifier.size(6.dp))
    }
    if (LocalAppUiStyle.current == AppUiStyle.CLASSIC) {
        LargeTopAppBar(
            title = {
                Text(
                    text = title,
                    style = MaterialTheme.typography.headlineMedium,
                    fontWeight = FontWeight.SemiBold,
                )
            },
            actions = actions,
            scrollBehavior = scrollBehavior,
            colors = TopAppBarDefaults.topAppBarColors(
                containerColor = MaterialTheme.colorScheme.background,
                scrolledContainerColor = MaterialTheme.colorScheme.background,
            ),
        )
    } else {
        // MiuiX HyperOS-style top app bar for the modern UI (classic keeps Material LargeTopAppBar).
        top.yukonga.miuix.kmp.basic.SmallTopAppBar(
            title = title,
            actions = actions,
            color = MaterialTheme.colorScheme.background,
            defaultWindowInsetsPadding = true,
        )
    }
}

/**
 * 根壳：Compact 使用 Scaffold + 悬浮液态玻璃底栏，Medium/Expanded 使用左侧 Rail。
 *
 * 两条分支只保留导航形态差异，顶栏 / 政策横幅 / Tab 内容走同一份 [shellBody]；
 * 整个壳通过 [LocalWindowLayout] 下发当前断点，页面据此决定单列/双栏与底部留白。
 * Compact 分支的 Scaffold、backdrop、Snackbar 偏移与底栏条件与旧实现保持一致。
 */
@Composable
private fun MainAppShell(
    layout: AppWindowLayout,
    currentTab: MainTab,
    onTabSelected: (MainTab) -> Unit,
    settingsFullscreen: Boolean,
    hideBottomBar: Boolean,
    snackbarHostState: com.yunget.app.ui.miuix.SnackbarHostState,
    liquidBottomBackdrop: LayerBackdrop,
    topBar: @Composable () -> Unit,
    policyBanner: @Composable () -> Unit,
    content: @Composable () -> Unit,
) {
    CompositionLocalProvider(
        LocalWindowLayout provides layout,
        LocalBottomBarClearance provides layout.bottomBarClearance,
    ) {
        val density = LocalDensity.current
        var railWidthDp by remember { mutableStateOf(0) }
        val shellBody: @Composable (Modifier, Boolean) -> Unit = { modifier, includeTopBar ->
            Column(modifier = modifier) {
                if (includeTopBar && !settingsFullscreen) topBar()
                if (!settingsFullscreen) policyBanner()
                Box(
                    modifier = Modifier
                        .weight(1f)
                        .fillMaxWidth()
                ) {
                    content()
                }
            }
        }
        // Rail 与悬浮底栏共用同一套 Scaffold + Row 结构，只切换 Rail 与顶栏/底栏的挂载位置。
        // 这样跨 600dp（旋转、分屏、折叠展开）时 shellBody 始终在同一组合位置，输入与页面状态不会重置。
        Scaffold(
            modifier = Modifier.fillMaxSize(),
            containerColor = if (layout.useRail) {
                MiuixTheme.colorScheme.surface
            } else {
                androidx.compose.ui.graphics.Color.Transparent
            },
            snackbarHost = {
                SnackbarHost(
                    hostState = snackbarHostState,
                    modifier = if (layout.useRail) {
                        Modifier
                            .padding(start = if (settingsFullscreen) 0.dp else railWidthDp.dp)
                            .navigationBarsPadding()
                            .padding(bottom = 16.dp)
                    } else {
                        Modifier.padding(bottom = if (settingsFullscreen) 0.dp else 84.dp)
                    },
                )
            },
            topBar = { if (!layout.useRail && !settingsFullscreen) topBar() },
            contentWindowInsets = if (layout.useRail || settingsFullscreen) {
                WindowInsets(0, 0, 0, 0)
            } else {
                WindowInsets.systemBars.union(WindowInsets.displayCutout)
            },
        ) { innerPadding ->
            Row(modifier = Modifier.fillMaxSize()) {
                if (layout.useRail && !settingsFullscreen) {
                    Box(
                        modifier = Modifier.onSizeChanged {
                            railWidthDp = with(density) { it.width.toDp().value.roundToInt() }
                        }
                    ) {
                        MainNavigationRail(
                            currentTab = currentTab,
                            onTabSelected = onTabSelected,
                        )
                    }
                }
                Box(
                    modifier = if (layout.useRail && !settingsFullscreen) {
                        Modifier.weight(1f).fillMaxSize()
                    } else {
                        Modifier.fillMaxSize()
                    }
                ) {
                    // 底栏模式的内容层铺满区域并位于悬浮底栏下方，液态玻璃才能实时采样、模糊背后的列表内容。
                    Box(
                        modifier = if (layout.useRail) {
                            Modifier.fillMaxSize()
                        } else {
                            Modifier
                                .fillMaxSize()
                                .layerBackdrop(liquidBottomBackdrop)
                                .background(MiuixTheme.colorScheme.surface)
                        }
                    ) {
                        // 铰链的窗口坐标换算到 Rail 右侧的内容区坐标，双栏页面据此避让。
                        val contentLayout = remember(layout, railWidthDp, settingsFullscreen, layout.useRail) {
                            if (layout.useRail && !settingsFullscreen) {
                                layout.relativeToContent(railWidthDp)
                            } else {
                                layout
                            }
                        }
                        CompositionLocalProvider(LocalWindowLayout provides contentLayout) {
                            shellBody(
                                modifier = if (layout.useRail) {
                                    Modifier.fillMaxSize()
                                } else {
                                    Modifier.fillMaxSize().padding(innerPadding)
                                },
                                includeTopBar = layout.useRail,
                            )
                        }
                    }
                    if (!layout.useRail && !settingsFullscreen && !hideBottomBar) {
                        MainBottomBar(
                            currentTab = currentTab,
                            onTabSelected = onTabSelected,
                            backdrop = liquidBottomBackdrop,
                            modifier = Modifier.align(Alignment.BottomCenter),
                        )
                    }
                }
            }
        }
    }
}

@Composable
internal fun MainBottomBar(
    currentTab: MainTab,
    onTabSelected: (MainTab) -> Unit,
    backdrop: Backdrop? = null,
    modifier: Modifier = Modifier,
) {
    if (LocalAppUiStyle.current == AppUiStyle.CLASSIC) {
        Box(modifier) { SharedBottomBar(currentTab, onTabSelected, true, spatialFast()) }
    } else {
        val effectiveBackdrop = backdrop ?: rememberLayerBackdrop()
        ShiyunLiquidBottomBar(currentTab, onTabSelected, effectiveBackdrop, modifier)
    }
}

@Composable
internal fun MainNavigationRail(currentTab: MainTab, onTabSelected: (MainTab) -> Unit) {
    SharedNavigationRail(currentTab, onTabSelected, LocalAppUiStyle.current == AppUiStyle.CLASSIC, spatialFast())
}
