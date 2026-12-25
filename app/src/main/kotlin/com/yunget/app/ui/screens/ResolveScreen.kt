package com.yunget.app.ui.screens

import com.yunget.app.ui.navigation.LocalBottomBarClearance
import com.yunget.app.ui.navigation.LocalWindowLayout
import com.yunget.app.ui.navigation.twoPaneHingeSpec
import com.yunget.app.ui.i18n.tr
import top.yukonga.miuix.kmp.basic.Button as MiuixButton
import top.yukonga.miuix.kmp.basic.ButtonDefaults as MiuixButtonDefaults
import top.yukonga.miuix.kmp.basic.Card as MiuixCard
import top.yukonga.miuix.kmp.basic.TextField as MiuixTextField

import android.content.ClipboardManager
import android.content.Context
import android.os.Build
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.SizeTransform
import androidx.compose.animation.animateContentSize
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.expandVertically
import androidx.compose.animation.shrinkVertically
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.scaleOut
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.outlined.ContentPaste
import androidx.compose.material.icons.outlined.ErrorOutline
import androidx.compose.material.icons.outlined.Link
import androidx.compose.material.icons.outlined.History
import androidx.compose.material.icons.outlined.KeyboardArrowDown
import androidx.compose.material.icons.outlined.Key
import androidx.compose.material.icons.outlined.QrCodeScanner
import androidx.compose.material.icons.outlined.Download
import androidx.compose.material.icons.outlined.ArrowForward
import com.yunget.app.ui.miuix.Button
import com.yunget.app.ui.miuix.ButtonDefaults
import com.yunget.app.ui.miuix.FilterChip
import com.yunget.app.ui.miuix.HorizontalDivider
import com.yunget.app.ui.components.HomeShortcutGrid
import com.yunget.app.ui.components.ShiyunLoading
import com.yunget.app.ui.theme.effectsDefault
import com.yunget.app.ui.theme.effectsFast
import com.yunget.app.ui.theme.LocalUiMetrics
import com.yunget.app.ui.components.ShareLinkField
import com.yunget.app.ui.theme.spatialDefault
import com.yunget.app.ui.theme.spatialFast
import com.yunget.app.ui.miuix.AlertDialog
import androidx.compose.material3.ExperimentalMaterial3Api
import com.yunget.app.ui.miuix.FilledTonalButton
import com.yunget.app.ui.miuix.Icon
import com.yunget.app.ui.miuix.IconButton
import androidx.compose.material3.MaterialTheme
import com.yunget.app.ui.miuix.OutlinedTextField
import com.yunget.app.ui.miuix.Text
import com.yunget.app.ui.miuix.TextButton
import com.yunget.app.ui.miuix.Surface
import com.yunget.app.ui.miuix.TopAppBarScrollBehavior
import com.yunget.app.ui.miuix.VerticalDivider
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.nestedscroll.nestedScroll
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.compose.LocalLifecycleOwner
import com.yunget.app.data.network.ShareLinkParser
import com.yunget.app.data.network.SharePlatform
import com.yunget.app.ui.SnackbarController
import com.yunget.app.ui.resolve.DownloadLinkDialog
import com.yunget.app.ui.resolve.ShareDetailScreen
import com.yunget.app.ui.scanner.rememberQrScanLauncher
import com.yunget.app.ui.viewmodel.BaiduCloudViewModel
import com.yunget.app.ui.viewmodel.BookmarkViewModel
import com.yunget.app.ui.viewmodel.C139CloudViewModel
import com.yunget.app.ui.viewmodel.GuangYaCloudViewModel
import com.yunget.app.ui.viewmodel.ILanzouCloudViewModel
import com.yunget.app.ui.viewmodel.LanzouCloudViewModel
import com.yunget.app.ui.viewmodel.Pan115CloudViewModel
import com.yunget.app.ui.viewmodel.Pan123CloudViewModel
import com.yunget.app.ui.viewmodel.QuarkCloudViewModel
import com.yunget.app.ui.viewmodel.ResolveUiState
import com.yunget.app.ui.viewmodel.ResolveViewModel
import com.yunget.app.ui.viewmodel.UCCoudViewModel
import com.yunget.app.ui.viewmodel.XunleiCloudViewModel
import com.yunget.app.ui.resolve.VideoResultSection

/**
 * 解析页：输入分享链接与提取码 → 解析 → 展示分享详情 → 获取下载直链。
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ResolveScreen(
    scrollBehavior: TopAppBarScrollBehavior,
    viewModel: ResolveViewModel,
    /** 夸克云盘浏览 ViewModel（分享文件转存目录选择用） */
    quarkCloudViewModel: QuarkCloudViewModel,
    /** 迅雷网盘云盘浏览 ViewModel（迅雷分享转存目录选择用） */
    xunleiCloudViewModel: XunleiCloudViewModel,
    /** 百度网盘云盘浏览 ViewModel（百度分享转存目录选择用） */
    baiduCloudViewModel: BaiduCloudViewModel,
    /** 139 网盘云盘浏览 ViewModel（139 分享转存目录选择用） */
    c139CloudViewModel: C139CloudViewModel,
    /** UC 网盘云盘浏览 ViewModel（UC 分享转存目录选择用） */
    ucCloudViewModel: UCCoudViewModel,
    /** 123 云盘浏览 ViewModel（123 分享转存目录选择用） */
    pan123CloudViewModel: Pan123CloudViewModel,
    /** 115 网盘浏览 ViewModel（115 分享转存目录选择用） */
    pan115CloudViewModel: Pan115CloudViewModel,
    /** 光鸭云盘浏览 ViewModel（光鸭分享转存目录选择用） */
    guangyaCloudViewModel: GuangYaCloudViewModel,
    /** 蓝奏云优享版浏览 ViewModel（转存目录选择用） */
    ilanzouCloudViewModel: ILanzouCloudViewModel,
    /** 蓝奏云浏览 ViewModel（转存目录选择用） */
    lanzouCloudViewModel: LanzouCloudViewModel,
    /** 收藏 ViewModel（主页快捷方式网格的数据源） */
    bookmarkViewModel: BookmarkViewModel,
    /** 点快捷方式网格的「管理」：切到收藏页 */
    onOpenBookmarks: () -> Unit,
    onOpenExternalWeb: (platform: String, url: String) -> Unit = { _, _ -> },
    modifier: Modifier = Modifier
) {
    if (com.yunget.app.ui.theme.LocalAppUiStyle.current == com.yunget.app.ui.theme.AppUiStyle.CLASSIC) {
        com.yunget.app.ui.classic.ResolveScreen(
            scrollBehavior = scrollBehavior,
            viewModel = viewModel,
            quarkCloudViewModel = quarkCloudViewModel,
            xunleiCloudViewModel = xunleiCloudViewModel,
            baiduCloudViewModel = baiduCloudViewModel,
            c139CloudViewModel = c139CloudViewModel,
            ucCloudViewModel = ucCloudViewModel,
            pan123CloudViewModel = pan123CloudViewModel,
            pan115CloudViewModel = pan115CloudViewModel,
            guangyaCloudViewModel = guangyaCloudViewModel,
            ilanzouCloudViewModel = ilanzouCloudViewModel,
            lanzouCloudViewModel = lanzouCloudViewModel,
            bookmarkViewModel = bookmarkViewModel,
            onOpenBookmarks = onOpenBookmarks,
            onOpenExternalWeb = onOpenExternalWeb,
            modifier = modifier,
        )
        return
    }

    val twoPane = LocalWindowLayout.current.twoPane
    val ui = LocalUiMetrics.current
    val state = viewModel.uiState
    val downloadLink = viewModel.downloadLink
    val downloadError = viewModel.downloadError
    val context = LocalContext.current

    // 输入框状态提升到页面层：进入详情/文件夹再返回时不清空
    var link by rememberSaveable { mutableStateOf("") }
    var pwd by rememberSaveable { mutableStateOf("") }
    var pwdEdited by rememberSaveable { mutableStateOf(false) }

    // 剪贴板分享链接提示状态：待提示的剪贴板文本 + 已忽略的文本
    // 用 rememberSaveable：切换 Tab 后返回仍保留（避免「忽略后切页回来又弹」）
    var clipboardSuggestion by rememberSaveable { mutableStateOf<String?>(null) }
    var ignoredClipboard by rememberSaveable { mutableStateOf<String?>(null) }

    // 检测函数：读取剪贴板，满足条件则设置提示（三重触发：组合时 / ON_RESUME / 剪贴板变化）
    // 网盘分享链接、普通 http(s) 直链均提示（后者粘贴后直接走多线程下载）
    val maybeSuggestClipboard: () -> Unit = {
        val text = if (com.yunget.app.ui.theme.ThemeController.clipboardSuggestEnabled) readClipboardSafely(context) else null
        if (text != null &&
            state is ResolveUiState.Idle &&
            text.isNotBlank() &&
            text != link &&
            text != ignoredClipboard &&
            (ShareLinkParser.parse(text) != null || com.yunget.app.data.network.C139KoulingParser.parse(text) != null || looksLikeDirectUrl(text))
        ) {
            clipboardSuggestion = text
        }
    }
    val latestMaybeSuggest by rememberUpdatedState(maybeSuggestClipboard)

    val lifecycleOwner = LocalLifecycleOwner.current
    val clipboard = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
    DisposableEffect(lifecycleOwner, clipboard) {
        val handler = android.os.Handler(android.os.Looper.getMainLooper())
        // 剪贴板变化立即检测（前台最灵敏，复制即提示）
        val clipListener = ClipboardManager.OnPrimaryClipChangedListener {
            latestMaybeSuggest()
            // 部分 ROM 剪贴板内容写入有延迟，300ms 后重试一次
            handler.removeCallbacksAndMessages(null)
            handler.postDelayed({ latestMaybeSuggest() }, 300)
        }
        clipboard.addPrimaryClipChangedListener(clipListener)
        // 打开应用 / 从后台切回时检测
        val observer = LifecycleEventObserver { _, event ->
            if (event == Lifecycle.Event.ON_RESUME) latestMaybeSuggest()
        }
        lifecycleOwner.lifecycle.addObserver(observer)
        // 冷启动兜底：组合完成立即检测一次（避免 ON_RESUME 早于 observer 注册导致漏检）
        latestMaybeSuggest()
        onDispose {
            handler.removeCallbacksAndMessages(null)
            clipboard.removePrimaryClipChangedListener(clipListener)
            lifecycleOwner.lifecycle.removeObserver(observer)
        }
    }

    // Android 11 及以下：轻量轮询兜底（2s 一次）。
    // 部分 ROM（如 vivo）剪贴板监听不触发时仍能识别；Android 12+ 读剪贴板会弹系统提示，不轮询。
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
        LaunchedEffect(Unit) {
            while (true) {
                kotlinx.coroutines.delay(2000)
                latestMaybeSuggest()
            }
        }
    }

    // 链接变化时自动匹配提取码（用户未手动输入时）
    LaunchedEffect(link) {
        if (!pwdEdited && pwd.isEmpty()) {
            extractPwdFromText(link)?.let { pwd = it }
        }
    }

    // 下载错误提示
    LaunchedEffect(downloadError) {
        downloadError?.let {
            SnackbarController.show(it)
            viewModel.consumeDownloadError()
        }
    }

    val clipboardContent: @Composable () -> Unit = {
        // 提示放入可滚动工作区，避免覆盖输入框和主操作。
        // animatedSuggestion 保留最后提示内容，保证退出动画期间卡片不消失
        var animatedSuggestion by remember { mutableStateOf<String?>(null) }
        LaunchedEffect(com.yunget.app.ui.theme.ThemeController.clipboardSuggestEnabled) {
            if (!com.yunget.app.ui.theme.ThemeController.clipboardSuggestEnabled) clipboardSuggestion = null
        }
        LaunchedEffect(clipboardSuggestion) {
            clipboardSuggestion?.let { animatedSuggestion = it }
        }
        AnimatedVisibility(
            visible = state is ResolveUiState.Idle && clipboardSuggestion != null,
            enter = fadeIn(effectsDefault()) +
                slideInVertically(spatialDefault()) { -it / 2 } +
                scaleIn(spatialDefault()),
            exit = fadeOut(effectsFast()) +
                slideOutVertically(spatialFast()) { -it / 2 } +
                scaleOut(spatialFast()),
            modifier = Modifier
                .fillMaxWidth()
        ) {
            animatedSuggestion?.let { suggestion ->
                val parsed = ShareLinkParser.parse(suggestion)
                val command = com.yunget.app.data.network.C139KoulingParser.parse(suggestion)
                ClipboardSuggestCard(
                    platformName = parsed?.platform?.let { platformLabel(it) } ?: if (command != null) tr("139 网盘口令", "139 Cloud code") else tr("下载", "Downloads"),
                    isDirectLink = parsed == null && command == null,
                    onPaste = {
                        val resolvedPwd = parsed?.pwd ?: command?.password
                        link = suggestion
                        pwd = resolvedPwd.orEmpty()
                        pwdEdited = true
                        clipboardSuggestion = null
                        ResolveHistoryStore.record(context, suggestion, pwd)
                        // 网盘链接 → 解析；非网盘直链 → ViewModel 内部自动转为多线程下载
                        viewModel.startResolve(suggestion, resolvedPwd)
                    },
                    onDismiss = {
                        ignoredClipboard = suggestion
                        clipboardSuggestion = null
                    }
                )
            }
        }
    }

    if (twoPane) {
        ResolveTwoPaneContent(
            viewModel = viewModel,
            scrollBehavior = scrollBehavior,
            state = state,
            link = link,
            onLinkChange = { link = it },
            pwd = pwd,
            onPwdChange = {
                pwd = it
                pwdEdited = true
            },
            onClearLink = {
                link = ""
                pwd = ""
                pwdEdited = false
            },
            onClearPwd = { pwd = "" },
            clipboardContent = clipboardContent,
            bookmarkViewModel = bookmarkViewModel,
            onOpenBookmarks = onOpenBookmarks,
            onOpenExternalWeb = onOpenExternalWeb,
            quarkCloudViewModel = quarkCloudViewModel,
            xunleiCloudViewModel = xunleiCloudViewModel,
            baiduCloudViewModel = baiduCloudViewModel,
            c139CloudViewModel = c139CloudViewModel,
            ucCloudViewModel = ucCloudViewModel,
            pan123CloudViewModel = pan123CloudViewModel,
            pan115CloudViewModel = pan115CloudViewModel,
            guangyaCloudViewModel = guangyaCloudViewModel,
            ilanzouCloudViewModel = ilanzouCloudViewModel,
            lanzouCloudViewModel = lanzouCloudViewModel,
            modifier = modifier,
        )
    } else {
        Box(modifier = modifier.fillMaxSize()) {
            // 状态切换过渡：输入态/加载/详情/错误之间平滑淡入淡出 + 轻微位移
            AnimatedContent(
                targetState = state,
                modifier = Modifier.fillMaxSize(),
                // 文件列表内容更新不重建整页，Idle / Error 共用输入工作区。
                contentKey = {
                    when (it) {
                        is ResolveUiState.Detail -> "detail"
                        is ResolveUiState.Video -> "video"
                        is ResolveUiState.OpenWeb -> "web"
                        is ResolveUiState.Loading -> "loading"
                        else -> "input"
                    }
                },
                transitionSpec = {
                    (fadeIn(effectsDefault()) +
                        slideInVertically(spatialDefault()) { it / 24 } +
                        scaleIn(spatialDefault(), initialScale = 0.98f))
                        .togetherWith(fadeOut(effectsFast()) + scaleOut(spatialFast(), targetScale = 0.98f))
                        .using(SizeTransform(sizeAnimationSpec = { _, _ -> spatialDefault() }))
                },
                label = "resolveState"
            ) { s ->
                when (s) {
                    is ResolveUiState.Detail,
                    is ResolveUiState.Loading,
                    is ResolveUiState.Video,
                    is ResolveUiState.OpenWeb -> ResolveResultPane(
                        state = s,
                        viewModel = viewModel,
                        scrollBehavior = scrollBehavior,
                        onOpenExternalWeb = onOpenExternalWeb,
                        quarkCloudViewModel = quarkCloudViewModel,
                        xunleiCloudViewModel = xunleiCloudViewModel,
                        baiduCloudViewModel = baiduCloudViewModel,
                        c139CloudViewModel = c139CloudViewModel,
                        ucCloudViewModel = ucCloudViewModel,
                        pan123CloudViewModel = pan123CloudViewModel,
                        pan115CloudViewModel = pan115CloudViewModel,
                        guangyaCloudViewModel = guangyaCloudViewModel,
                        ilanzouCloudViewModel = ilanzouCloudViewModel,
                        lanzouCloudViewModel = lanzouCloudViewModel,
                    )
                    else -> ResolveInputContent(
                        viewModel = viewModel,
                        scrollBehavior = scrollBehavior,
                        state = s,
                        link = link,
                        onLinkChange = { link = it },
                        pwd = pwd,
                        onPwdChange = {
                            pwd = it
                            pwdEdited = true
                        },
                        onClearLink = {
                            link = ""
                            pwd = ""
                            pwdEdited = false
                        },
                        onClearPwd = { pwd = "" },
                        clipboardContent = clipboardContent,
                        bookmarkViewModel = bookmarkViewModel,
                        onOpenBookmarks = onOpenBookmarks
                    )
                }
            }
        }
    }

    // 获取下载直链加载弹窗（转存/取链需要时间，避免无反馈）
    if (viewModel.isFetchingDownloadLink) {
        AlertDialog(
            onDismissRequest = { viewModel.cancelFetchDownloadLink() },
            dismissButton = {
                TextButton(
                    onClick = { viewModel.cancelFetchDownloadLink() },
                    modifier = Modifier.heightIn(min = 48.dp)
                ) {
                    Text(tr("取消", "Cancel"))
                }
            },
            confirmButton = {},
            title = { Text(tr("获取下载链接", "Get download link")) },
            text = {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    ShiyunLoading(modifier = Modifier.size(48.dp))
                    Spacer(modifier = Modifier.width(12.dp))
                    Text(
                        text = tr("正在获取下载链接，请稍候…", "Fetching download link, please wait…"),
                        style = MaterialTheme.typography.bodyMedium
                    )
                }
            }
        )
    }

    // 下载直链弹窗（支持下载前自定义文件名）
    downloadLink?.let { link ->
        DownloadLinkDialog(
            link = link,
            onDownload = { viewModel.startDownload(link) },
            onDownloadWithName = { customName -> viewModel.startDownload(link.copy(filename = customName)) },
            onDismiss = { viewModel.dismissDownloadDialog() }
        )
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun ResolveInputContent(
    viewModel: ResolveViewModel,
    scrollBehavior: TopAppBarScrollBehavior,
    state: ResolveUiState,
    link: String,
    onLinkChange: (String) -> Unit,
    pwd: String,
    onPwdChange: (String) -> Unit,
    onClearLink: () -> Unit,
    onClearPwd: () -> Unit,
    clipboardContent: @Composable () -> Unit,
    /** 收藏 ViewModel：主页快捷方式网格的数据源与「管理」入口 */
    bookmarkViewModel: BookmarkViewModel,
    /** 点「管理」：切到收藏页 */
    onOpenBookmarks: () -> Unit
) {
    val context = LocalContext.current
    var showPassword by rememberSaveable { mutableStateOf(pwd.isNotBlank()) }
    var multiLineCandidates by rememberSaveable { mutableStateOf<List<String>>(emptyList()) }
    var history by remember { mutableStateOf(ResolveHistoryStore.load(context)) }
    LaunchedEffect(pwd) {
        if (pwd.isNotBlank()) showPassword = true
    }
    fun applyExtractedText(text: String) {
        onLinkChange(text)
        val extracted = extractPwdFromText(text)
        if (!extracted.isNullOrBlank()) {
            onPwdChange(extracted)
            showPassword = true
        }
    }
    val runResolve: (String, String) -> Unit = { targetLink, targetPwd ->
        ResolveHistoryStore.record(context, targetLink, targetPwd)
        history = ResolveHistoryStore.load(context)
        viewModel.startResolve(targetLink, targetPwd)
    }
    val autoResolvePref = remember(context) { com.yunget.app.data.prefs.SettingsRepository(context) }
    val pasteLink = {
        val raw = readClipboardSafely(context)?.trim().orEmpty()
        if (raw.isBlank()) {
            SnackbarController.show(tr("剪贴板为空", "Clipboard is empty"))
        } else {
            val candidates = extractMultiLineLinkCandidates(raw)
            val target = if (candidates.size > 1) {
                multiLineCandidates = candidates
                SnackbarController.show(tr("检测到 ${candidates.size} 条链接，已提取第 1 条，可在下方切换", "Detected ${candidates.size} links; extracted the first one. Switch below"))
                candidates.first()
            } else {
                multiLineCandidates = emptyList()
                raw
            }
            applyExtractedText(target)
            if (autoResolvePref.autoResolveOnPaste) {
                val p = extractPwdFromText(target) ?: pwd
                runResolve(target, p)
            }
        }
    }
    val launchQrScanner = rememberQrScanLauncher { text ->
        multiLineCandidates = emptyList()
        applyExtractedText(text)
        com.yunget.app.data.analytics.AnonymousAnalytics.track(
            "qr_scan_success",
            mapOf("kind" to if (ShareLinkParser.parse(text) != null) "share" else "other"),
        )
        if (autoResolvePref.autoResolveOnPaste) {
            val p = extractPwdFromText(text) ?: pwd
            runResolve(text, p)
        } else {
            SnackbarController.show(tr("已识别二维码内容，确认后即可解析", "QR code content recognized. Confirm to resolve"))
        }
    }

    ResolveLandingContent(
        link = link,
        pwd = pwd,
        showPassword = showPassword,
        errorMessage = (state as? ResolveUiState.Error)?.message,
        multiLineCandidates = multiLineCandidates,
        onSelectCandidate = { candidate -> applyExtractedText(candidate) },
        onDismissCandidates = { multiLineCandidates = emptyList() },
        onLinkChange = {
            if (it.isBlank()) multiLineCandidates = emptyList()
            onLinkChange(it)
        },
        onPwdChange = onPwdChange,
        onClearLink = {
            multiLineCandidates = emptyList()
            onClearLink()
        },
        onClearPwd = onClearPwd,
        onPasteLink = pasteLink,
        onScanQr = launchQrScanner,
        onTogglePassword = { showPassword = !showPassword },
        onResolve = { runResolve(link, pwd) },
        modifier = Modifier.nestedScroll(scrollBehavior.nestedScrollConnection),
        clipboardContent = clipboardContent,
        shortcutsContent = {
            HomeShortcutGrid(
                viewModel = bookmarkViewModel,
                onManage = onOpenBookmarks,
                onOpen = { bookmark ->
                    onLinkChange(bookmark.link)
                    onPwdChange(bookmark.pwd)
                    runResolve(bookmark.link, bookmark.pwd)
                }
            )
        },
        historyContent = {
            ResolveHistorySection(
                history = history,
                onSelect = { item ->
                    multiLineCandidates = emptyList()
                    onLinkChange(item.link)
                    onPwdChange(item.pwd)
                    runResolve(item.link, item.pwd)
                },
                onClear = {
                    ResolveHistoryStore.clear(context)
                    history = emptyList()
                },
                onRemove = { item ->
                    ResolveHistoryStore.remove(context, item.link)
                    history = ResolveHistoryStore.load(context)
                },
            )
        }
    )
}

/** 平板 Expanded：左侧输入常驻，右侧显示解析结果 / 分享目录 / 视频结果。 */
@Composable
private fun ResolveTwoPaneContent(
    viewModel: ResolveViewModel,
    scrollBehavior: TopAppBarScrollBehavior,
    state: ResolveUiState,
    link: String,
    onLinkChange: (String) -> Unit,
    pwd: String,
    onPwdChange: (String) -> Unit,
    onClearLink: () -> Unit,
    onClearPwd: () -> Unit,
    clipboardContent: @Composable () -> Unit,
    bookmarkViewModel: BookmarkViewModel,
    onOpenBookmarks: () -> Unit,
    onOpenExternalWeb: (platform: String, url: String) -> Unit,
    quarkCloudViewModel: QuarkCloudViewModel,
    xunleiCloudViewModel: XunleiCloudViewModel,
    baiduCloudViewModel: BaiduCloudViewModel,
    c139CloudViewModel: C139CloudViewModel,
    ucCloudViewModel: UCCoudViewModel,
    pan123CloudViewModel: Pan123CloudViewModel,
    pan115CloudViewModel: Pan115CloudViewModel,
    guangyaCloudViewModel: GuangYaCloudViewModel,
    ilanzouCloudViewModel: ILanzouCloudViewModel,
    lanzouCloudViewModel: LanzouCloudViewModel,
    modifier: Modifier = Modifier,
) {
    val ui = LocalUiMetrics.current
    val hingeSpec = twoPaneHingeSpec(
        layout = LocalWindowLayout.current,
        preferredLeftWidth = 360.dp,
        minLeftWidth = 300.dp,
        maxLeftWidth = 420.dp,
    )
    Row(
        modifier = modifier.fillMaxSize().padding(horizontal = ui.space(12.dp), vertical = ui.space(8.dp)),
        horizontalArrangement = Arrangement.spacedBy(ui.space(12.dp)),
    ) {
        Box(modifier = Modifier.width(hingeSpec.leftWidth).fillMaxHeight()) {
            ResolveInputContent(
                viewModel = viewModel,
                scrollBehavior = scrollBehavior,
                state = state,
                link = link,
                onLinkChange = onLinkChange,
                pwd = pwd,
                onPwdChange = onPwdChange,
                onClearLink = onClearLink,
                onClearPwd = onClearPwd,
                clipboardContent = clipboardContent,
                bookmarkViewModel = bookmarkViewModel,
                onOpenBookmarks = onOpenBookmarks,
            )
        }
        if (hingeSpec.addSpacer) {
            Spacer(Modifier.width(hingeSpec.spacerBeforeDivider))
        }
        VerticalDivider(
            modifier = Modifier.fillMaxHeight(),
            color = MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.55f),
        )
        Box(modifier = Modifier.weight(1f).fillMaxHeight()) {
            AnimatedContent(
                targetState = state,
                modifier = Modifier.fillMaxSize(),
                contentKey = {
                    when (it) {
                        is ResolveUiState.Detail -> "detail"
                        is ResolveUiState.Video -> "video"
                        is ResolveUiState.OpenWeb -> "web"
                        is ResolveUiState.Loading -> "loading"
                        else -> "idle"
                    }
                },
                transitionSpec = {
                    (fadeIn(effectsDefault()) +
                        slideInVertically(spatialDefault()) { it / 24 } +
                        scaleIn(spatialDefault(), initialScale = 0.98f))
                        .togetherWith(fadeOut(effectsFast()) + scaleOut(spatialFast(), targetScale = 0.98f))
                        .using(SizeTransform(sizeAnimationSpec = { _, _ -> spatialDefault() }))
                },
                label = "resolveResultState",
            ) { s ->
                ResolveResultPane(
                    state = s,
                    viewModel = viewModel,
                    scrollBehavior = scrollBehavior,
                    onOpenExternalWeb = onOpenExternalWeb,
                    quarkCloudViewModel = quarkCloudViewModel,
                    xunleiCloudViewModel = xunleiCloudViewModel,
                    baiduCloudViewModel = baiduCloudViewModel,
                    c139CloudViewModel = c139CloudViewModel,
                    ucCloudViewModel = ucCloudViewModel,
                    pan123CloudViewModel = pan123CloudViewModel,
                    pan115CloudViewModel = pan115CloudViewModel,
                    guangyaCloudViewModel = guangyaCloudViewModel,
                    ilanzouCloudViewModel = ilanzouCloudViewModel,
                    lanzouCloudViewModel = lanzouCloudViewModel,
                    embeddedInPane = true,
                )
            }
        }
    }
}

/** 解析结果区：单列时全页展示，双栏时嵌入右侧 pane；Idle/Error 显示占位提示。 */
@Composable
private fun ResolveResultPane(
    state: ResolveUiState,
    viewModel: ResolveViewModel,
    scrollBehavior: TopAppBarScrollBehavior,
    onOpenExternalWeb: (platform: String, url: String) -> Unit,
    quarkCloudViewModel: QuarkCloudViewModel,
    xunleiCloudViewModel: XunleiCloudViewModel,
    baiduCloudViewModel: BaiduCloudViewModel,
    c139CloudViewModel: C139CloudViewModel,
    ucCloudViewModel: UCCoudViewModel,
    pan123CloudViewModel: Pan123CloudViewModel,
    pan115CloudViewModel: Pan115CloudViewModel,
    guangyaCloudViewModel: GuangYaCloudViewModel,
    ilanzouCloudViewModel: ILanzouCloudViewModel,
    lanzouCloudViewModel: LanzouCloudViewModel,
    embeddedInPane: Boolean = false,
    modifier: Modifier = Modifier,
) {
    when (state) {
        is ResolveUiState.Detail -> ShareDetailScreen(
            session = state.session,
            files = state.files,
            viewModel = viewModel,
            quarkCloudViewModel = quarkCloudViewModel,
            xunleiCloudViewModel = xunleiCloudViewModel,
            baiduCloudViewModel = baiduCloudViewModel,
            c139CloudViewModel = c139CloudViewModel,
            ucCloudViewModel = ucCloudViewModel,
            pan123CloudViewModel = pan123CloudViewModel,
            pan115CloudViewModel = pan115CloudViewModel,
            guangYaCloudViewModel = guangyaCloudViewModel,
            scrollBehavior = scrollBehavior,
            // 顶部左上角返回：退出文件页回到输入页（输入框内容保留）
            onExit = { viewModel.backToInput() },
            // 列表「返回上一级」：子目录回上级，根目录回输入页
            onBack = { viewModel.navigateBack() },
            embeddedInPane = embeddedInPane,
            modifier = modifier.fillMaxSize(),
        )
        is ResolveUiState.Loading -> Box(modifier.fillMaxSize()) { LoadingContent() }
        is ResolveUiState.Video -> VideoResultSection(
            result = state.result,
            modifier = modifier.fillMaxSize(),
            onDownloadMedia = { media -> viewModel.downloadVideoMedia(media) },
            onDownloadAudio = { viewModel.downloadVideoAudio(it) },
            onDownloadSelected = { viewModel.downloadVideoMedias(it) },
            onBack = { viewModel.backToInput() },
            onDownloadAll = { viewModel.downloadAllVideoMedia() },
        )
        is ResolveUiState.OpenWeb -> ResolveOpenWebPane(
            state = state,
            onOpenExternalWeb = onOpenExternalWeb,
            onBack = { viewModel.backToInput() },
            modifier = modifier.fillMaxSize(),
        )
        else -> ResolveResultPlaceholder(
            isError = state is ResolveUiState.Error,
            modifier = modifier.fillMaxSize(),
        )
    }
}

@Composable
private fun ResolveOpenWebPane(
    state: ResolveUiState.OpenWeb,
    onOpenExternalWeb: (platform: String, url: String) -> Unit,
    onBack: () -> Unit,
    modifier: Modifier = Modifier,
) {
    androidx.activity.compose.BackHandler { onBack() }
    Column(
        modifier = modifier.fillMaxSize().padding(24.dp),
        verticalArrangement = Arrangement.Center,
    ) {
        Text(state.title, style = MaterialTheme.typography.headlineSmall)
        Text(
            tr("该网盘使用应用内官方网页连接器。登录后可浏览文件，网页触发的下载会交给拾云。", "This drive uses an in-app web connector. Sign in to browse files; downloads triggered on the page are handed to Shiyun."),
            style = MaterialTheme.typography.bodyMedium,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            modifier = Modifier.padding(top = 10.dp, bottom = 20.dp),
        )
        Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            Button(onClick = { onOpenExternalWeb(state.platform, state.url) }) {
                Text(tr("打开应用内网页", "Open in-app web page"))
            }
            com.yunget.app.ui.miuix.OutlinedButton(onClick = onBack) {
                Text(tr("返回解析输入", "Back to resolver"))
            }
        }
    }
}

@Composable
private fun ResolveResultPlaceholder(
    isError: Boolean,
    modifier: Modifier = Modifier,
) {
    val ui = LocalUiMetrics.current
    Box(
        modifier = modifier.fillMaxSize().padding(ui.space(12.dp)),
        contentAlignment = Alignment.Center,
    ) {
        Surface(
            shape = RoundedCornerShape(24.dp),
            color = MaterialTheme.colorScheme.surfaceContainerLow,
        ) {
            Column(
                modifier = Modifier.padding(horizontal = 28.dp, vertical = 32.dp),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(10.dp),
            ) {
                Icon(
                    imageVector = if (isError) Icons.Outlined.ErrorOutline else Icons.Outlined.Link,
                    contentDescription = null,
                    tint = if (isError) MaterialTheme.colorScheme.error else MaterialTheme.colorScheme.primary,
                    modifier = Modifier.size(40.dp),
                )
                Text(
                    text = tr("解析结果", "Resolved results"),
                    style = MaterialTheme.typography.titleMedium,
                    fontWeight = FontWeight.SemiBold,
                )
                Text(
                    text = if (isError) {
                        tr("左侧解析未完成，请检查链接与提取码。", "Resolve did not finish. Check the link and code on the left.")
                    } else {
                        tr("在左侧粘贴链接并开始解析，结果会显示在这里。", "Paste a link on the left and start resolving; results appear here.")
                    },
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    textAlign = TextAlign.Center,
                )
            }
        }
    }
}

/** 生产与截图共用的输入界面；数据、导航及业务操作全部由调用方注入。 */
@Composable
internal fun ResolveLandingContent(
    link: String,
    pwd: String,
    showPassword: Boolean,
    errorMessage: String?,
    onLinkChange: (String) -> Unit,
    onPwdChange: (String) -> Unit,
    onClearLink: () -> Unit,
    onClearPwd: () -> Unit,
    onPasteLink: () -> Unit,
    onScanQr: () -> Unit = {},
    onTogglePassword: () -> Unit,
    onResolve: () -> Unit,
    modifier: Modifier = Modifier,
    multiLineCandidates: List<String> = emptyList(),
    onSelectCandidate: (String) -> Unit = {},
    onDismissCandidates: () -> Unit = {},
    clipboardContent: @Composable () -> Unit = {},
    shortcutsContent: @Composable () -> Unit = {},
    historyContent: @Composable () -> Unit = {},
) {
    val ui = LocalUiMetrics.current
    val haptic = LocalHapticFeedback.current
    val passwordRotation by animateFloatAsState(
        targetValue = if (showPassword) 180f else 0f,
        animationSpec = spatialFast(),
        label = "resolvePasswordArrow"
    )
    val isDirect = remember(link) {
        ShareLinkParser.parse(link) == null && looksLikeDirectUrl(link)
    }

    val listState = rememberLazyListState()
    BoxWithConstraints(modifier.fillMaxSize()) {
        val contentInset = ((maxWidth - 680.dp) / 2).coerceAtLeast(ui.space(16.dp))
        LazyColumn(
            state = listState,
            modifier = Modifier.fillMaxSize().imePadding(),
            contentPadding = PaddingValues(start = contentInset, end = contentInset, top = ui.space(12.dp), bottom = ui.space(LocalBottomBarClearance.current)),
            verticalArrangement = Arrangement.spacedBy(ui.space(12.dp))
        ) {
            item(key = "resolve_workspace", contentType = "workspace") {
                MiuixCard(
                    modifier = Modifier.fillMaxWidth().animateContentSize(spatialDefault()),
                    cornerRadius = 24.dp,
                ) {
                    Column(
                        modifier = Modifier.padding(ui.space(14.dp)),
                        verticalArrangement = Arrangement.spacedBy(ui.space(10.dp))
                    ) {
                        clipboardContent()

                        ShareLinkField(link, onLinkChange, onClearLink)

                        val batchLinks = remember(link) {
                            if (link.length >= 16) ShareLinkParser.parseAll(link) else emptyList()
                        }
                        AnimatedVisibility(
                            visible = batchLinks.size >= 2,
                            enter = fadeIn(effectsDefault()) + expandVertically(spatialDefault()),
                            exit = fadeOut(effectsFast()) + shrinkVertically(spatialFast()),
                        ) {
                            Surface(
                                shape = RoundedCornerShape(16.dp),
                                color = MaterialTheme.colorScheme.secondaryContainer.copy(alpha = 0.55f),
                                contentColor = MaterialTheme.colorScheme.onSecondaryContainer,
                            ) {
                                Column(
                                    modifier = Modifier.fillMaxWidth().padding(10.dp),
                                    verticalArrangement = Arrangement.spacedBy(4.dp),
                                ) {
                                    Row(
                                        modifier = Modifier.fillMaxWidth(),
                                        horizontalArrangement = Arrangement.SpaceBetween,
                                        verticalAlignment = Alignment.CenterVertically,
                                    ) {
                                        Text(
                                            text = tr(
                                                "已识别 ${batchLinks.size} 条混合链接（已去重与自动配码）",
                                                "${batchLinks.size} mixed links detected (deduped, codes paired)",
                                            ),
                                            style = MaterialTheme.typography.labelLarge,
                                            fontWeight = FontWeight.SemiBold,
                                        )
                                        Text(
                                            text = tr("点击单条解析", "Tap to parse"),
                                            style = MaterialTheme.typography.labelSmall,
                                            color = MaterialTheme.colorScheme.onSecondaryContainer.copy(alpha = 0.78f),
                                        )
                                    }
                                    batchLinks.take(6).forEachIndexed { idx, item ->
                                        TextButton(
                                            onClick = {
                                                onLinkChange(item.rawUrl)
                                                onPwdChange(item.inferredPwd.orEmpty())
                                                onResolve()
                                            },
                                            modifier = Modifier.fillMaxWidth(),
                                            contentPadding = PaddingValues(horizontal = 6.dp, vertical = 2.dp),
                                        ) {
                                            Row(
                                                modifier = Modifier.fillMaxWidth(),
                                                verticalAlignment = Alignment.CenterVertically,
                                                horizontalArrangement = Arrangement.spacedBy(8.dp),
                                            ) {
                                                Text(
                                                    text = "${idx + 1}. ${item.platformLabel}",
                                                    style = MaterialTheme.typography.labelMedium,
                                                    color = MaterialTheme.colorScheme.primary,
                                                    fontWeight = FontWeight.SemiBold,
                                                )
                                                Text(
                                                    text = item.rawUrl.removePrefix("https://").removePrefix("http://"),
                                                    style = MaterialTheme.typography.bodySmall,
                                                    maxLines = 1,
                                                    overflow = TextOverflow.Ellipsis,
                                                    modifier = Modifier.weight(1f),
                                                )
                                                if (!item.inferredPwd.isNullOrBlank()) {
                                                    Text(
                                                        text = "码:${item.inferredPwd}",
                                                        style = MaterialTheme.typography.labelSmall,
                                                        color = MaterialTheme.colorScheme.tertiary,
                                                    )
                                                }
                                            }
                                        }
                                    }
                                    if (batchLinks.size > 6) {
                                        Text(
                                            text = tr(
                                                "其余 ${batchLinks.size - 6} 条链接已识别就绪",
                                                "${batchLinks.size - 6} more links detected",
                                            ),
                                            style = MaterialTheme.typography.labelSmall,
                                            color = MaterialTheme.colorScheme.onSecondaryContainer.copy(alpha = 0.75f),
                                        )
                                    }
                                }
                            }
                        }

                        if (multiLineCandidates.size > 1) {
                            Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalArrangement = Arrangement.SpaceBetween,
                                    verticalAlignment = Alignment.CenterVertically,
                                ) {
                                    Text(
                                        text = tr("检测到 ", "Found ") + "${multiLineCandidates.size}" + tr(" 条链接，点击切换：", " links. Tap to switch:"),
                                        style = MaterialTheme.typography.labelMedium,
                                        color = MaterialTheme.colorScheme.primary,
                                    )
                                    TextButton(
                                        onClick = onDismissCandidates,
                                        contentPadding = PaddingValues(horizontal = 8.dp, vertical = 0.dp),
                                    ) {
                                        Text(tr("收起", "Collapse"), style = MaterialTheme.typography.labelSmall)
                                    }
                                }
                                Row(
                                    modifier = Modifier.fillMaxWidth().horizontalScroll(rememberScrollState()),
                                    horizontalArrangement = Arrangement.spacedBy(6.dp),
                                ) {
                                    multiLineCandidates.forEachIndexed { idx, candidate ->
                                        FilterChip(
                                            selected = link == candidate,
                                            onClick = { onSelectCandidate(candidate) },
                                            label = {
                                                Text(
                                                    text = "${idx + 1}. ${candidate.take(28)}",
                                                    maxLines = 1,
                                                    overflow = TextOverflow.Ellipsis,
                                                )
                                            },
                                        )
                                    }
                                }
                            }
                        }

                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.spacedBy(8.dp),
                            verticalAlignment = Alignment.CenterVertically,
                        ) {
                            MiuixButton(
                                onClick = { onPasteLink() },
                                modifier = Modifier.weight(1f),
                                cornerRadius = 12.dp,
                                minHeight = 44.dp,
                                insideMargin = PaddingValues(horizontal = 10.dp, vertical = 8.dp),
                                colors = MiuixButtonDefaults.buttonColors(
                                    color = MaterialTheme.colorScheme.surfaceContainerHigh,
                                    contentColor = MaterialTheme.colorScheme.onSurface,
                                ),
                            ) {
                                Icon(Icons.Outlined.ContentPaste, contentDescription = null, tint = MaterialTheme.colorScheme.onSurface, modifier = Modifier.size(18.dp))
                                Spacer(Modifier.width(4.dp))
                                Text(tr("粘贴", "Paste"), color = MaterialTheme.colorScheme.onSurface, maxLines = 1, softWrap = false)
                            }
                            MiuixButton(
                                onClick = { onScanQr() },
                                modifier = Modifier.weight(1f),
                                cornerRadius = 12.dp,
                                minHeight = 44.dp,
                                insideMargin = PaddingValues(horizontal = 10.dp, vertical = 8.dp),
                                colors = MiuixButtonDefaults.buttonColors(
                                    color = MaterialTheme.colorScheme.surfaceContainerHigh,
                                    contentColor = MaterialTheme.colorScheme.onSurface,
                                ),
                            ) {
                                Icon(Icons.Outlined.QrCodeScanner, contentDescription = null, tint = MaterialTheme.colorScheme.onSurface, modifier = Modifier.size(18.dp))
                                Spacer(Modifier.width(4.dp))
                                Text(tr("扫码", "Scan"), color = MaterialTheme.colorScheme.onSurface, maxLines = 1, softWrap = false)
                            }
                            val hasPwd = pwd.isNotBlank()
                            val codeTint = if (hasPwd) MaterialTheme.colorScheme.onPrimaryContainer else MaterialTheme.colorScheme.onSurface
                            MiuixButton(
                                onClick = onTogglePassword,
                                modifier = Modifier.widthIn(max = 144.dp),
                                cornerRadius = 12.dp,
                                minHeight = 44.dp,
                                insideMargin = PaddingValues(horizontal = 12.dp, vertical = 8.dp),
                                colors = MiuixButtonDefaults.buttonColors(
                                    color = if (hasPwd) MaterialTheme.colorScheme.primaryContainer else MaterialTheme.colorScheme.surfaceContainerHigh,
                                ),
                            ) {
                                Icon(Icons.Outlined.Key, contentDescription = null, tint = codeTint, modifier = Modifier.size(18.dp))
                                Spacer(Modifier.width(4.dp))
                                Text(
                                    text = if (hasPwd) tr("码", "Code") + ":$pwd" else tr("提取码", "Code"),
                                    color = codeTint,
                                    maxLines = 1,
                                    softWrap = false,
                                    overflow = TextOverflow.Ellipsis,
                                    modifier = Modifier.weight(1f, fill = false),
                                )
                                Spacer(Modifier.width(2.dp))
                                Icon(
                                    Icons.Outlined.KeyboardArrowDown,
                                    contentDescription = if (showPassword) tr("收起提取码", "Hide code") else tr("展开提取码", "Show code"),
                                    tint = codeTint,
                                    modifier = Modifier.size(18.dp).graphicsLayer { rotationZ = passwordRotation }
                                )
                            }
                        }

                        AnimatedVisibility(
                            visible = showPassword,
                            enter = fadeIn(effectsDefault()) + expandVertically(spatialDefault()),
                            exit = fadeOut(effectsFast()) + shrinkVertically(spatialFast())
                        ) {
                            MiuixTextField(
                                value = pwd,
                                onValueChange = onPwdChange,
                                modifier = Modifier.fillMaxWidth(),
                                label = tr("提取码", "Share code"),
                                cornerRadius = 16.dp,
                                trailingIcon = {
                                    if (pwd.isNotEmpty()) {
                                        IconButton(onClick = onClearPwd, modifier = Modifier.size(44.dp)) {
                                            Icon(Icons.Filled.Close, contentDescription = tr("清空提取码", "Clear code"))
                                        }
                                    }
                                },
                                textStyle = MaterialTheme.typography.bodyLarge,
                                singleLine = true,
                            )
                        }

                        AnimatedVisibility(
                            visible = errorMessage != null,
                            enter = fadeIn(effectsDefault()) + expandVertically(spatialDefault()),
                            exit = fadeOut(effectsFast()) + shrinkVertically(spatialFast())
                        ) {
                            if (errorMessage != null) {
                                Surface(
                                    shape = RoundedCornerShape(16.dp),
                                    color = MaterialTheme.colorScheme.errorContainer,
                                    contentColor = MaterialTheme.colorScheme.onErrorContainer
                                ) {
                                    Row(
                                        modifier = Modifier.fillMaxWidth().padding(16.dp),
                                        horizontalArrangement = Arrangement.spacedBy(12.dp)
                                    ) {
                                        Icon(Icons.Outlined.ErrorOutline, contentDescription = null, modifier = Modifier.size(24.dp))
                                        Column(modifier = Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                                            Text(tr("解析未完成", "Resolve incomplete"), style = MaterialTheme.typography.titleSmall)
                                            Text(errorMessage, style = MaterialTheme.typography.bodyMedium)
                                        }
                                    }
                                }
                            }
                        }

                        // 输入工作区仅此一个主操作；分享/直链沿用原有 ViewModel 分流。
                        val canResolve = link.isNotBlank()
                        val primaryContent = if (canResolve) {
                            MaterialTheme.colorScheme.onPrimary
                        } else {
                            MaterialTheme.colorScheme.onSurface.copy(alpha = 0.38f)
                        }
                        MiuixButton(
                            onClick = {
                                haptic.performHapticFeedback(HapticFeedbackType.Confirm)
                                onResolve()
                            },
                            modifier = Modifier.fillMaxWidth(),
                            enabled = canResolve,
                            cornerRadius = 16.dp,
                            minHeight = maxOf(48f, ui.space(52.dp).value).dp,
                            insideMargin = PaddingValues(horizontal = 24.dp, vertical = 14.dp),
                            colors = MiuixButtonDefaults.buttonColorsPrimary(
                                disabledColor = MaterialTheme.colorScheme.surfaceContainerHighest,
                                disabledContentColor = primaryContent,
                            ),
                        ) {
                            AnimatedContent(
                                targetState = isDirect,
                                transitionSpec = {
                                    fadeIn(effectsFast()).togetherWith(fadeOut(effectsFast()))
                                },
                                label = "resolvePrimaryAction",
                            ) { direct ->
                                Row(verticalAlignment = Alignment.CenterVertically) {
                                    Icon(
                                        imageVector = if (direct) Icons.Outlined.Download else Icons.Outlined.ArrowForward,
                                        contentDescription = null,
                                        tint = primaryContent,
                                        modifier = Modifier.size(20.dp)
                                    )
                                    Spacer(Modifier.width(8.dp))
                                    Text(
                                        if (direct) tr("开始下载", "Start download") else tr("开始解析", "Start resolving"),
                                        color = primaryContent,
                                        style = MaterialTheme.typography.labelLarge,
                                    )
                                }
                            }
                        }
                    }
                }
            }
            item(key = "resolve_shortcuts", contentType = "shortcuts") {
                shortcutsContent()
            }
            item(key = "resolve_tips", contentType = "tips") {
                HomeTipsCard()
            }
            item(key = "resolve_history", contentType = "history") {
                historyContent()
            }
        }
        com.yunget.app.ui.components.LazyColumnFastScrollbar(
            listState = listState,
            modifier = Modifier.align(Alignment.CenterEnd),
            topPadding = 12.dp,
            bottomPadding = 12.dp
        )
    }
}

@Composable
private fun HomeTipsCard() {
    MiuixCard(
        modifier = Modifier.fillMaxWidth(),
        cornerRadius = 20.dp,
    ) {
        Column(
            modifier = Modifier.padding(horizontal = 18.dp, vertical = 16.dp),
            verticalArrangement = Arrangement.spacedBy(14.dp),
        ) {
            Text(
                text = tr("使用提示", "Quick start"),
                style = MaterialTheme.typography.titleSmall,
                fontWeight = FontWeight.SemiBold,
                color = MaterialTheme.colorScheme.onSurface,
            )
            HomeTipRow(
                icon = Icons.Outlined.ContentPaste,
                title = tr("粘贴链接或分享口令", "Paste a link or share text"),
                caption = tr("自动识别网盘、提取码、视频与直链", "Detects drives, share codes, videos and direct URLs"),
            )
            HomeTipRow(
                icon = Icons.Outlined.Download,
                title = tr("选择文件并开始下载", "Pick files and start downloading"),
                caption = tr("支持目录浏览、批量选择与断点续传", "Browse folders, batch select and resume downloads"),
            )
        }
    }
}

@Composable
private fun HomeTipRow(icon: ImageVector, title: String, caption: String) {
    Row(
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Surface(
            shape = RoundedCornerShape(12.dp),
            color = MaterialTheme.colorScheme.secondaryContainer,
        ) {
            Box(
                modifier = Modifier.size(40.dp),
                contentAlignment = Alignment.Center,
            ) {
                Icon(
                    imageVector = icon,
                    contentDescription = null,
                    tint = MaterialTheme.colorScheme.onSecondaryContainer,
                    modifier = Modifier.size(20.dp),
                )
            }
        }
        Column(modifier = Modifier.weight(1f)) {
            Text(
                text = title,
                style = MaterialTheme.typography.bodyMedium,
                fontWeight = FontWeight.Medium,
                color = MaterialTheme.colorScheme.onSurface,
            )
            Text(
                text = caption,
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
        }
    }
}

/** 官方 Compose Preview Screenshot 的入口：仅本地示例状态，无 ViewModel / Room 访问。 */
@Composable
internal fun ResolveLandingPreviewContent() {
    var previewLink by remember { mutableStateOf("https://pan.quark.cn/s/preview") }
    var previewPassword by remember { mutableStateOf("") }
    var showPassword by remember { mutableStateOf(false) }
    Surface(color = MaterialTheme.colorScheme.surface) {
        ResolveLandingContent(
            link = previewLink,
            pwd = previewPassword,
            showPassword = showPassword,
            errorMessage = null,
            onLinkChange = { previewLink = it },
            onPwdChange = { previewPassword = it },
            onClearLink = { previewLink = ""; previewPassword = "" },
            onClearPwd = { previewPassword = "" },
            onPasteLink = { previewLink = "https://pan.quark.cn/s/preview" },
            onTogglePassword = { showPassword = !showPassword },
            onResolve = {},
            shortcutsContent = {
                HomeShortcutGrid(
                    bookmarks = emptyList(),
                    onOpen = {},
                    onManage = {},
                    onRemove = {}
                )
            }
        )
    }
}

/** 平板双栏截图预览：仅本地示例状态，无 ViewModel / Room 访问。 */
@Composable
internal fun ResolveTwoPanePreviewContent() {
    var previewLink by remember { mutableStateOf("https://pan.quark.cn/s/preview") }
    var previewPassword by remember { mutableStateOf("") }
    var showPassword by remember { mutableStateOf(false) }
    val ui = LocalUiMetrics.current
    Surface(color = MaterialTheme.colorScheme.surface) {
        Row(
            modifier = Modifier.fillMaxSize().padding(horizontal = ui.space(12.dp), vertical = ui.space(8.dp)),
            horizontalArrangement = Arrangement.spacedBy(ui.space(12.dp)),
        ) {
            Box(modifier = Modifier.width(360.dp).fillMaxHeight()) {
                ResolveLandingContent(
                    link = previewLink,
                    pwd = previewPassword,
                    showPassword = showPassword,
                    errorMessage = null,
                    onLinkChange = { previewLink = it },
                    onPwdChange = { previewPassword = it },
                    onClearLink = { previewLink = ""; previewPassword = "" },
                    onClearPwd = { previewPassword = "" },
                    onPasteLink = { previewLink = "https://pan.quark.cn/s/preview" },
                    onTogglePassword = { showPassword = !showPassword },
                    onResolve = {},
                    shortcutsContent = {
                        HomeShortcutGrid(
                            bookmarks = emptyList(),
                            onOpen = {},
                            onManage = {},
                            onRemove = {}
                        )
                    }
                )
            }
            VerticalDivider(
                modifier = Modifier.fillMaxHeight(),
                color = MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.55f),
            )
            Box(modifier = Modifier.weight(1f).fillMaxHeight()) {
                ResolveResultPlaceholder(isError = false, modifier = Modifier.fillMaxSize())
            }
        }
    }
}

/** 全屏加载中（进入文件夹/解析中展示，避免闪回输入页） */
@Composable
private fun LoadingContent() {
    Box(modifier = Modifier.fillMaxSize().padding(24.dp), contentAlignment = Alignment.Center) {
        Surface(
            shape = RoundedCornerShape(24.dp),
            color = MaterialTheme.colorScheme.surfaceContainerLow
        ) {
            Column(
                modifier = Modifier.padding(24.dp),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                ShiyunLoading(modifier = Modifier.size(48.dp))
                Text(tr("正在加载内容", "Loading"), style = MaterialTheme.typography.titleMedium)
                Text(
                    text = tr("正在解析链接或读取目录，请稍候…", "Resolving the link or reading the folder…"),
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }
        }
    }
}

/** 安全读取剪贴板最新文本；失败返回 null（部分 ROM 可能限制剪贴板访问） */
private fun readClipboardSafely(context: Context): String? = runCatching {
    val cm = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
    cm.primaryClip
        ?.takeIf { it.itemCount > 0 }
        ?.getItemAt(0)
        ?.coerceToText(context)
        ?.toString()
}.getOrNull()

/** 平台名称（提示卡片展示） */
private fun platformLabel(platform: SharePlatform): String = when (platform) {
    SharePlatform.QUARK -> tr("夸克网盘", "Quark Drive")
    SharePlatform.UC -> tr("UC 网盘", "UC Drive")
    SharePlatform.XUNLEI -> tr("迅雷网盘", "Xunlei Drive")
    SharePlatform.BAIDU -> tr("百度网盘", "Baidu Netdisk")
    SharePlatform.C139 -> tr("139 网盘", "139 Cloud")
    SharePlatform.PAN123 -> tr("123云盘", "123 Cloud")
    SharePlatform.PAN115 -> tr("115网盘", "115 Drive")
    SharePlatform.GUANGYA -> tr("光鸭云盘", "GuangYa Drive")
    SharePlatform.ILANZOU -> tr("蓝奏云优享版", "Lanzou Premium")
    SharePlatform.LANZOU -> tr("蓝奏云", "Lanzou Cloud")
    SharePlatform.FEIJIPAN -> tr("小飞机网盘", "FeijiPan")
    SharePlatform.CTFILE -> tr("城通网盘", "CTFile")
    SharePlatform.GITHUB -> "GitHub"
}

/**
 * 是否看上去是一个可直接下载的普通 http(s) 链接。
 * 仅用于剪贴板提示判定；真正的分流在 ResolveViewModel.startResolve 里做。
 */
private fun looksLikeDirectUrl(text: String): Boolean {
    val url = Regex("""https?://[^\s]+""").find(text.trim())?.value ?: return false
    return url.length > "https://".length
}

/** 剪贴板分享链接提示卡片：检测到分享链接/直链时，询问是否粘贴处理 */
@Composable
private fun ClipboardSuggestCard(
    platformName: String,
    onPaste: () -> Unit,
    onDismiss: () -> Unit,
    modifier: Modifier = Modifier,
    /** true = 非网盘普通直链（粘贴后直接多线程下载，不做解析） */
    isDirectLink: Boolean = false
) {
    Surface(
        modifier = modifier.fillMaxWidth().animateContentSize(spatialFast()),
        shape = RoundedCornerShape(16.dp),
        color = MaterialTheme.colorScheme.secondaryContainer,
        contentColor = MaterialTheme.colorScheme.onSecondaryContainer
    ) {
        Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                Icon(Icons.Outlined.ContentPaste, contentDescription = null, modifier = Modifier.size(24.dp))
                Column(modifier = Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                    Text(
                        text = if (isDirectLink) tr("剪贴板中有下载链接", "Download link in clipboard") else tr("剪贴板中有 $platformName 分享", "Clipboard has a $platformName share"),
                        style = MaterialTheme.typography.titleSmall
                    )
                    Text(
                        text = if (isDirectLink) tr("可直接添加到下载任务", "Can be added to downloads directly") else tr("可直接粘贴并解析分享内容", "Paste to resolve the shared content"),
                        style = MaterialTheme.typography.bodyMedium
                    )
                }
            }
            FlowRow(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.End,
                verticalArrangement = Arrangement.spacedBy(4.dp)
            ) {
                TextButton(onClick = onDismiss, modifier = Modifier.heightIn(min = 48.dp)) {
                    Text(tr("忽略", "Ignore"), color = MaterialTheme.colorScheme.onSecondaryContainer)
                }
                TextButton(onClick = onPaste, modifier = Modifier.heightIn(min = 48.dp)) {
                    Text(if (isDirectLink) tr("粘贴并下载", "Paste & download") else tr("粘贴并解析", "Paste & resolve"))
                }
            }
        }
    }
}

internal data class ResolveHistoryEntry(
    val link: String,
    val pwd: String,
    val label: String,
    val timestampMs: Long,
)

internal object ResolveHistoryStore {
    private const val PREFS = "yunget_resolve_history"
    private const val KEY = "items"
    private const val MAX_ITEMS = 15

    fun load(context: Context): List<ResolveHistoryEntry> = runCatching {
        val raw = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(KEY, null).orEmpty()
        if (raw.isBlank()) return@runCatching emptyList()
        val arr = org.json.JSONArray(raw)
        (0 until arr.length()).mapNotNull { i ->
            val obj = arr.optJSONObject(i) ?: return@mapNotNull null
            val link = obj.optString("link").trim()
            if (link.isBlank()) return@mapNotNull null
            ResolveHistoryEntry(
                link = link,
                pwd = obj.optString("pwd"),
                label = obj.optString("label").ifBlank { inferResolveLabel(link) },
                timestampMs = obj.optLong("ts", 0L),
            )
        }
    }.getOrDefault(emptyList())

    fun record(context: Context, link: String, pwd: String) {
        val cleanLink = link.trim()
        if (cleanLink.isBlank()) return
        val existing = load(context).filterNot { it.link == cleanLink }
        val updated = listOf(
            ResolveHistoryEntry(
                link = cleanLink,
                pwd = pwd.trim(),
                label = inferResolveLabel(cleanLink),
                timestampMs = System.currentTimeMillis(),
            )
        ) + existing
        save(context, updated.take(MAX_ITEMS))
    }

    fun remove(context: Context, link: String) {
        val cleanLink = link.trim()
        if (cleanLink.isBlank()) return
        val updated = load(context).filterNot { it.link == cleanLink }
        save(context, updated)
    }

    fun clear(context: Context) {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().remove(KEY).apply()
    }

    private fun save(context: Context, items: List<ResolveHistoryEntry>) {
        val arr = org.json.JSONArray()
        items.forEach { item ->
            arr.put(
                org.json.JSONObject()
                    .put("link", item.link)
                    .put("pwd", item.pwd)
                    .put("label", item.label)
                    .put("ts", item.timestampMs)
            )
        }
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putString(KEY, arr.toString()).apply()
    }
}

private fun inferResolveLabel(text: String): String {
    ShareLinkParser.parse(text)?.let { return platformLabel(it.platform) }
    if (com.yunget.app.data.network.C139KoulingParser.parse(text) != null) return tr("139 口令", "139 Cloud code")
    com.yunget.app.data.network.video.VideoLinkParser.parse(text)?.let { return it.platform.displayName }
    return tr("直链", "Direct link")
}

internal fun extractPwdFromText(text: String): String? =
    ShareLinkParser.parse(text)?.pwd?.takeIf { it.isNotBlank() }
        ?: com.yunget.app.data.network.C139KoulingParser.parse(text)?.password?.takeIf { it.isNotBlank() }

internal fun extractMultiLineLinkCandidates(text: String): List<String> {
    val lines = text.lines().map { it.trim() }.filter { it.isNotBlank() }
    if (lines.size > 1) {
        val lineCandidates = lines.filter { line ->
            ShareLinkParser.parse(line) != null ||
                com.yunget.app.data.network.C139KoulingParser.parse(line) != null ||
                com.yunget.app.data.network.video.VideoLinkParser.parse(line) != null ||
                looksLikeDirectUrl(line)
        }.distinct()
        if (lineCandidates.size > 1) return lineCandidates
    }
    val urls = Regex("""https?://[^\s]+""").findAll(text).map { it.value }.distinct().toList()
    return if (urls.size > 1) urls else emptyList()
}

@Composable
internal fun ResolveHistorySection(
    history: List<ResolveHistoryEntry>,
    onSelect: (ResolveHistoryEntry) -> Unit,
    onClear: () -> Unit,
    onRemove: ((ResolveHistoryEntry) -> Unit)? = null,
) {
    if (history.isEmpty()) return
    var expanded by rememberSaveable { mutableStateOf(false) }
    val arrowRotation by animateFloatAsState(
        targetValue = if (expanded) 180f else 0f,
        animationSpec = spatialFast(),
        label = "historyArrow",
    )
    Surface(
        modifier = Modifier.fillMaxWidth().animateContentSize(spatialDefault()),
        shape = MaterialTheme.shapes.large,
        color = MaterialTheme.colorScheme.surface,
    ) {
        Column(modifier = Modifier.padding(horizontal = 14.dp, vertical = 10.dp)) {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .clickable { expanded = !expanded }
                    .padding(vertical = 4.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Icon(
                    Icons.Outlined.History,
                    contentDescription = null,
                    modifier = Modifier.size(18.dp),
                    tint = MaterialTheme.colorScheme.primary,
                )
                Spacer(Modifier.width(8.dp))
                Text(
                    text = tr("最近解析", "Recent") + " (${history.size})",
                    style = MaterialTheme.typography.titleSmall,
                    modifier = Modifier.weight(1f),
                )
                if (expanded) {
                    TextButton(
                        onClick = onClear,
                        contentPadding = PaddingValues(horizontal = 8.dp, vertical = 0.dp),
                    ) {
                        Text(tr("清空", "Clear"), style = MaterialTheme.typography.labelMedium)
                    }
                }
                Icon(
                    Icons.Outlined.KeyboardArrowDown,
                    contentDescription = if (expanded) tr("收起历史", "Collapse history") else tr("展开历史", "Expand history"),
                    modifier = Modifier.size(20.dp).graphicsLayer { rotationZ = arrowRotation },
                    tint = MaterialTheme.colorScheme.onSurfaceVariant,
                )
            }
            AnimatedVisibility(visible = expanded) {
                Column(
                    modifier = Modifier.padding(top = 6.dp),
                    verticalArrangement = Arrangement.spacedBy(6.dp),
                ) {
                    history.forEach { entry ->
                        Surface(
                            modifier = Modifier
                                .fillMaxWidth()
                                .clickable { onSelect(entry) },
                            shape = RoundedCornerShape(12.dp),
                            color = MaterialTheme.colorScheme.surfaceContainerLow,
                        ) {
                            Row(
                                modifier = Modifier.fillMaxWidth().padding(horizontal = 12.dp, vertical = 10.dp),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(8.dp),
                            ) {
                                Surface(
                                    shape = RoundedCornerShape(6.dp),
                                    color = MaterialTheme.colorScheme.secondaryContainer,
                                ) {
                                    Text(
                                        text = entry.label,
                                        style = MaterialTheme.typography.labelSmall,
                                        color = MaterialTheme.colorScheme.onSecondaryContainer,
                                        modifier = Modifier.padding(horizontal = 6.dp, vertical = 2.dp),
                                    )
                                }
                                Text(
                                    text = entry.link,
                                    style = MaterialTheme.typography.bodySmall,
                                    maxLines = 1,
                                    overflow = TextOverflow.Ellipsis,
                                    modifier = Modifier.weight(1f),
                                )
                                if (entry.pwd.isNotBlank()) {
                                    Text(
                                        text = tr("码:${entry.pwd}", "Code:${entry.pwd}"),
                                        style = MaterialTheme.typography.labelSmall,
                                        color = MaterialTheme.colorScheme.primary,
                                    )
                                }
                                if (onRemove != null) {
                                    IconButton(
                                        onClick = { onRemove(entry) },
                                        modifier = Modifier.size(28.dp),
                                    ) {
                                        Icon(
                                            Icons.Filled.Close,
                                            contentDescription = tr("删除历史", "Delete history"),
                                            modifier = Modifier.size(16.dp),
                                            tint = MaterialTheme.colorScheme.onSurfaceVariant,
                                        )
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
