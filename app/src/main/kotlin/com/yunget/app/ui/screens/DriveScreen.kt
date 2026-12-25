package com.yunget.app.ui.screens

import com.yunget.app.ui.navigation.LocalBottomBarClearance
import com.yunget.app.ui.navigation.LocalWindowLayout
import com.yunget.app.ui.navigation.twoPaneHingeSpec
import com.yunget.app.ui.i18n.tr

import androidx.compose.animation.EnterTransition
import androidx.compose.animation.ExitTransition
import androidx.compose.animation.slideInHorizontally
import androidx.compose.animation.slideOutHorizontally
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.automirrored.outlined.Login
import androidx.compose.material.icons.outlined.Cloud
import androidx.compose.material.icons.outlined.Sort
import com.yunget.app.ui.miuix.FilledTonalButton
import com.yunget.app.ui.miuix.HorizontalDivider
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.luminance
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.Role
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.yunget.app.ui.login.externalDrives
import com.yunget.app.ui.theme.ThemeController
import com.yunget.app.ui.theme.spatialDefault
import com.yunget.app.ui.theme.spatialFast

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.tween
import androidx.compose.animation.expandVertically
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.scaleOut
import androidx.compose.animation.shrinkVertically
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.MoreVert
import com.yunget.app.ui.miuix.CardDefaults
import androidx.compose.material3.ExperimentalMaterial3Api
import com.yunget.app.ui.miuix.Icon
import androidx.compose.material3.MaterialTheme
import com.yunget.app.ui.miuix.Surface
import com.yunget.app.ui.miuix.Text
import com.yunget.app.ui.miuix.TopAppBarScrollBehavior
import com.yunget.app.ui.miuix.PullToRefreshBox
import com.yunget.app.ui.miuix.VerticalDivider
import androidx.compose.ui.platform.LocalContext
import com.yunget.app.ui.miuix.TextButton
import com.yunget.app.ui.miuix.Switch
import com.yunget.app.data.prefs.SettingsRepository
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.input.nestedscroll.nestedScroll
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.yunget.app.data.db.BaiduAccountEntity
import com.yunget.app.data.db.C139AccountEntity
import com.yunget.app.data.db.GuangYaAccountEntity
import com.yunget.app.data.db.ILanzouAccountEntity
import com.yunget.app.data.db.LanzouAccountEntity
import com.yunget.app.data.db.Pan115AccountEntity
import com.yunget.app.data.db.Pan123AccountEntity
import com.yunget.app.data.db.QuarkAccountEntity
import com.yunget.app.data.db.UCAccountEntity
import com.yunget.app.data.db.XunleiAccountEntity
import com.yunget.app.data.network.model.QuotaInfo
import com.yunget.app.ui.viewmodel.BaiduCloudViewModel
import com.yunget.app.ui.viewmodel.C139CloudViewModel
import com.yunget.app.ui.viewmodel.DriveQuotaViewModel
import com.yunget.app.ui.viewmodel.GuangYaCloudViewModel
import com.yunget.app.ui.viewmodel.ILanzouCloudViewModel
import com.yunget.app.ui.viewmodel.LanzouCloudViewModel
import com.yunget.app.ui.viewmodel.Pan115CloudViewModel
import com.yunget.app.ui.viewmodel.Pan123CloudViewModel
import com.yunget.app.ui.viewmodel.QuarkCloudViewModel
import com.yunget.app.ui.viewmodel.UCCoudViewModel
import com.yunget.app.ui.viewmodel.XunleiCloudViewModel
import com.yunget.app.ui.theme.effectsDefault
import com.yunget.app.ui.theme.effectsFast
import com.yunget.app.ui.miuix.Card
import com.yunget.app.ui.miuix.IconButton
import com.yunget.app.ui.miuix.LinearProgressIndicator
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.layout.ContentScale
import androidx.compose.foundation.Image
import androidx.compose.foundation.clickable
import androidx.compose.material.icons.outlined.ManageAccounts
import androidx.compose.material.icons.outlined.ChevronRight

/** 网盘账号展示模型，登录态均由各平台真实账号实体驱动。 */
/**
 * 账号副标题：**备注优先**，没有备注才用平台昵称。
 *
 * 平台昵称往往是一串数字或与账号无关的网名，同一个人有多个账号时完全分不出谁是谁。
 * 备注是用户自己起的名字，优先显示它才有意义。
 */
private fun displayName(remark: String?, nickname: String?): String? =
    remark?.takeIf { it.isNotBlank() } ?: nickname?.takeIf { it.isNotBlank() }

private fun formatDriveSubtitle(
    remark: String?,
    nickname: String?,
    accountCount: Int,
    fallback: String,
    mask: Boolean = false,
): String {
    val base = displayName(remark, nickname)?.let { if (mask) maskAccount(it) else it } ?: return fallback
    return if (accountCount > 1) tr("$base · 共 $accountCount 个账号", "$base · $accountCount accounts") else base
}

private data class DriveAccount(
    val id: String,
    val name: String,
    val description: String,
    val avatarText: String,
    val isLoggedIn: Boolean = false
)

/**
 * 网盘页列表里的一项：账号信息 + 已登录/未登录各自该做的事。
 *
 * [onClick] 是已登录时点卡片的动作（进浏览页），[onLogin] 是未登录时的动作（进登录页）。
 * 分开而不是在调用点写 `if (isLoggedIn) A else B`，是因为分组后列表要按登录态拆成两段，
 * 拆的时候不该再重新判断一次"这一项该干嘛"。
 */
private data class DriveEntry(
    val account: DriveAccount,
    val quota: QuotaInfo?,
    val onClick: () -> Unit,
    val onMoreClick: (() -> Unit)?,
    val onLogin: () -> Unit
)

internal val internalDriveProviderIds = listOf(
    "quark", "uc", "xunlei", "baidu", "c139", "pan123",
    "pan115", "guangya", "ilanzou", "lanzou",
)

/** 网盘 ID → 现有单列浏览页 target（0 = 账号列表）。 */
internal fun driveProviderTarget(providerId: String?): Int = when (providerId) {
    "quark" -> 1
    "uc" -> 2
    "xunlei" -> 3
    "baidu" -> 4
    "c139" -> 5
    "pan123" -> 6
    "pan115" -> 7
    "guangya" -> 8
    "ilanzou" -> 9
    "lanzou" -> 10
    else -> 0
}

/** 平板双栏：选中网盘失效（注销/不可浏览）时回退到第一个可浏览网盘；否则保持当前选择。 */
internal fun reconcileDriveProviderSelection(
    selectedId: String?,
    selectableProviderIds: List<String>,
): String? = selectedId?.takeIf { it in selectableProviderIds } ?: selectableProviderIds.firstOrNull()

private fun sortDriveEntries(entries: List<DriveEntry>, accountOrder: List<String>): List<DriveEntry> =
    entries.sortedBy { entry ->
        accountOrder.indexOf(entry.account.id).takeIf { it >= 0 } ?: Int.MAX_VALUE
    }

/** 十个平台的账号、配额与文件浏览入口；业务状态由调用方与现有 ViewModel 持有。 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun DriveScreen(
    scrollBehavior: TopAppBarScrollBehavior,
    quarkAccount: QuarkAccountEntity?,
    ucAccount: UCAccountEntity?,
    xunleiAccount: XunleiAccountEntity?,
    baiduAccount: BaiduAccountEntity?,
    c139Account: C139AccountEntity?,
    pan123Account: Pan123AccountEntity?,
    /** 115 网盘账号（MainScreen 接线后传入；默认 null 时卡片按未接线状态展示） */
    pan115Account: Pan115AccountEntity? = null,
    /** 光鸭云盘账号（同上） */
    guangyaAccount: GuangYaAccountEntity? = null,
    /** 蓝奏云优享版账号（同上） */
    ilanzouAccount: ILanzouAccountEntity? = null,
    /** 蓝奏云账号（同上） */
    lanzouAccount: LanzouAccountEntity? = null,
    /** 夸克云盘浏览 ViewModel（网盘 Tab 内切换展示，非全屏） */
    quarkCloudViewModel: QuarkCloudViewModel,
    /** UC 网盘云盘浏览 ViewModel */
    ucCloudViewModel: UCCoudViewModel,
    /** 迅雷网盘云盘浏览 ViewModel */
    xunleiCloudViewModel: XunleiCloudViewModel,
    /** 百度网盘云盘浏览 ViewModel */
    baiduCloudViewModel: BaiduCloudViewModel,
    /** 139 网盘云盘浏览 ViewModel */
    c139CloudViewModel: C139CloudViewModel,
    /** 123 云盘浏览 ViewModel */
    pan123CloudViewModel: Pan123CloudViewModel,
    /** 115 网盘浏览 ViewModel（MainScreen 尚未接线时为 null：卡片不进入浏览页，点击退回账号弹窗） */
    pan115CloudViewModel: Pan115CloudViewModel? = null,
    /** 光鸭云盘浏览 ViewModel（同上） */
    guangyaCloudViewModel: GuangYaCloudViewModel? = null,
    /** 蓝奏云优享版浏览 ViewModel（同上） */
    ilanzouCloudViewModel: ILanzouCloudViewModel? = null,
    /** 蓝奏云浏览 ViewModel（同上） */
    lanzouCloudViewModel: LanzouCloudViewModel? = null,
    /** 网盘空间详情 ViewModel（顶部空间总览） */
    driveQuotaViewModel: DriveQuotaViewModel,
    onQuarkLogin: () -> Unit,
    onQuarkLogout: () -> Unit,
    /** 修改夸克账号备注（空串 = 清除）。 */
    onQuarkUpdateRemark: ((String) -> Unit)? = null,
    /** 夸克的全部账号（多账号列表）。 */
    quarkAllAccounts: List<com.yunget.app.ui.items.MultiAccountRow> = emptyList(),
    onQuarkSelectPrimary: ((String) -> Unit)? = null,
    onQuarkDeleteAccount: ((String) -> Unit)? = null,
    /** 打开「账号管理」页（全平台多账号）。 */
    onManageAccounts: (() -> Unit)? = null,
    /** 夸克云盘下载入队后切换到「下载」Tab */
    onDownloadStarted: () -> Unit = {},
    onUCLogin: () -> Unit,
    onUCLogout: () -> Unit,
    onXunleiLogin: () -> Unit,
    onXunleiLogout: () -> Unit,
    onBaiduLogin: () -> Unit,
    onBaiduLogout: () -> Unit,
    onC139Login: () -> Unit,
    onC139Logout: () -> Unit,
    onPan123Login: () -> Unit,
    onPan123Logout: () -> Unit,
    /** 115 网盘登录/退出（MainScreen 接线后接管，默认空实现保证旧调用点仍可编译） */
    onPan115Login: () -> Unit = {},
    onPan115Logout: () -> Unit = {},
    /** 光鸭云盘登录/退出 */
    onGuangYaLogin: () -> Unit = {},
    onGuangYaLogout: () -> Unit = {},
    /** 蓝奏云优享版登录/退出 */
    onILanzouLogin: () -> Unit = {},
    onILanzouLogout: () -> Unit = {},
    /** 蓝奏云登录/退出 */
    onLanzouLogin: () -> Unit = {},
    onLanzouLogout: () -> Unit = {},
    /** 文析同源缺口平台的已登录昵称：小飞机、城通、阿里、天翼、微云、沃盘、PikPak。 */
    externalAccountLabels: Map<String, String?> = emptyMap(),
    onOpenExternalDrive: (String) -> Unit = {},
    onLoginExternalDrive: (String) -> Unit = {},
    /** 全部内置平台多账号列表（用于网盘卡片账号计数与云盘页内一键切号）。 */
    platformAccounts: Map<String, List<com.yunget.app.ui.items.MultiAccountRow>> = emptyMap(),
    onSelectPlatformPrimary: (String, String) -> Unit = { _, _ -> },
    onAddPlatformAccount: (String) -> Unit = {},
    /** MainScreen 硬件键盘 Esc 递增的请求号；传给云盘浏览页做子目录/多选返回。 */
    escapeRequest: Int = 0,
    modifier: Modifier = Modifier
) {
    if (com.yunget.app.ui.theme.LocalAppUiStyle.current == com.yunget.app.ui.theme.AppUiStyle.CLASSIC) {
        com.yunget.app.ui.classic.DriveScreen(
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
            onQuarkLogin = onQuarkLogin,
            onQuarkLogout = onQuarkLogout,
            onQuarkUpdateRemark = onQuarkUpdateRemark,
            quarkAllAccounts = quarkAllAccounts,
            onQuarkSelectPrimary = onQuarkSelectPrimary,
            onQuarkDeleteAccount = onQuarkDeleteAccount,
            onManageAccounts = onManageAccounts,
            onDownloadStarted = onDownloadStarted,
            onUCLogin = onUCLogin,
            onUCLogout = onUCLogout,
            onXunleiLogin = onXunleiLogin,
            onXunleiLogout = onXunleiLogout,
            onBaiduLogin = onBaiduLogin,
            onBaiduLogout = onBaiduLogout,
            onC139Login = onC139Login,
            onC139Logout = onC139Logout,
            onPan123Login = onPan123Login,
            onPan123Logout = onPan123Logout,
            onPan115Login = onPan115Login,
            onPan115Logout = onPan115Logout,
            onGuangYaLogin = onGuangYaLogin,
            onGuangYaLogout = onGuangYaLogout,
            onILanzouLogin = onILanzouLogin,
            onILanzouLogout = onILanzouLogout,
            onLanzouLogin = onLanzouLogin,
            onLanzouLogout = onLanzouLogout,
            externalAccountLabels = externalAccountLabels,
            onOpenExternalDrive = onOpenExternalDrive,
            onLoginExternalDrive = onLoginExternalDrive,
            platformAccounts = platformAccounts,
            onSelectPlatformPrimary = onSelectPlatformPrimary,
            onAddPlatformAccount = onAddPlatformAccount,
            escapeRequest = escapeRequest,
            modifier = modifier,
        )
        return
    }

    val twoPane = LocalWindowLayout.current.twoPane
    val orderContext = LocalContext.current
    val orderSettings = remember(orderContext) { SettingsRepository(orderContext) }
    var accountOrder by remember { mutableStateOf(orderSettings.driveAccountOrder) }
    var hideUnlogged by remember { mutableStateOf(orderSettings.hideUnloggedDrives) }
    var showOrder by rememberSaveable { mutableStateOf(false) }
    val orderItems = listOf(
        "quark" to tr("夸克网盘", "Quark Drive"), "uc" to tr("UC 网盘", "UC Drive"), "xunlei" to tr("迅雷网盘", "Xunlei Drive"),
        "baidu" to tr("百度网盘", "Baidu Netdisk"), "c139" to tr("139 网盘", "139 Cloud"), "pan123" to tr("123 云盘", "123 Cloud"),
        "pan115" to tr("115 网盘", "115 Drive"), "guangya" to tr("光鸭云盘", "GuangYa Drive"), "ilanzou" to tr("蓝奏云优享版", "Lanzou Premium"), "lanzou" to tr("蓝奏云", "Lanzou Cloud")
    ) + externalDrives.map { (id, drive) -> id to drive.title }
    if (showOrder) DriveOrderDialog(
        items = orderItems, order = accountOrder,
        onChange = { accountOrder = it; orderSettings.driveAccountOrder = it },
        onDismiss = { showOrder = false }
    )
    var showQuarkSheet by remember { mutableStateOf(false) }
    var showUCSheet by remember { mutableStateOf(false) }
    var showXunleiSheet by remember { mutableStateOf(false) }
    var showBaiduSheet by remember { mutableStateOf(false) }
    var showC139Sheet by remember { mutableStateOf(false) }
    var showPan123Sheet by remember { mutableStateOf(false) }
    var showPan115Sheet by remember { mutableStateOf(false) }
    var showGuangYaSheet by remember { mutableStateOf(false) }
    var showILanzouSheet by remember { mutableStateOf(false) }
    var showLanzouSheet by remember { mutableStateOf(false) }
    // 当前选中的网盘：单列时决定是否进入全屏云盘页，双栏时决定右侧 pane 内容。
    // 用单个状态替代原来 10 个 show*Cloud 布尔值，切换网盘/旋转时不会出现多个选中态冲突。
    var activeProvider by rememberSaveable { mutableStateOf<String?>(null) }

    // 夸克：登录态由数据库驱动；已登录则副标题显示昵称
    val quark = DriveAccount(
        id = "quark",
        name = tr("夸克网盘", "Quark Drive"),
        description = formatDriveSubtitle(quarkAccount?.remark, quarkAccount?.nickname, platformAccounts["quark"].orEmpty().size, tr("登录后浏览文件与下载", "Sign in to browse files and download")),
        avatarText = tr("夸", "Q"),
        isLoggedIn = quarkAccount != null
    )
    val uc = DriveAccount(
        id = "uc",
        name = tr("UC 网盘", "UC Drive"),
        description = formatDriveSubtitle(ucAccount?.remark, ucAccount?.nickname, platformAccounts["uc"].orEmpty().size, tr("登录后浏览文件与下载", "Sign in to browse files and download")),
        avatarText = "UC",
        isLoggedIn = ucAccount != null
    )
    val xunlei = DriveAccount(
        id = "xunlei",
        name = tr("迅雷网盘", "Xunlei Drive"),
        description = formatDriveSubtitle(xunleiAccount?.remark, xunleiAccount?.nickname, platformAccounts["xunlei"].orEmpty().size, tr("登录后浏览文件与下载", "Sign in to browse files and download")),
        avatarText = tr("迅", "X"),
        isLoggedIn = xunleiAccount != null
    )
    val baidu = DriveAccount(
        id = "baidu",
        name = tr("百度网盘", "Baidu Netdisk"),
        description = formatDriveSubtitle(baiduAccount?.remark, baiduAccount?.nickname, platformAccounts["baidu"].orEmpty().size, tr("登录后浏览文件与下载", "Sign in to browse files and download")),
        avatarText = tr("度", "D"),
        isLoggedIn = baiduAccount != null
    )
    val c139 = DriveAccount(
        id = "c139",
        name = tr("139 网盘", "139 Cloud"),
        description = formatDriveSubtitle(c139Account?.remark, c139Account?.nickname, platformAccounts["c139"].orEmpty().size, tr("登录后浏览文件与下载", "Sign in to browse files and download")),
        avatarText = "139",
        isLoggedIn = c139Account != null
    )
    val pan123 = DriveAccount(
        id = "pan123",
        name = tr("123 云盘", "123 Cloud"),
        description = formatDriveSubtitle(pan123Account?.remark, pan123Account?.nickname, platformAccounts["pan123"].orEmpty().size, tr("登录后浏览文件与下载", "Sign in to browse files and download")),
        avatarText = "123",
        isLoggedIn = pan123Account != null
    )
    val pan115 = DriveAccount(
        id = "pan115",
        name = tr("115 网盘", "115 Drive"),
        description = formatDriveSubtitle(pan115Account?.remark, pan115Account?.nickname, platformAccounts["pan115"].orEmpty().size, tr("登录后浏览文件与下载", "Sign in to browse files and download")),
        avatarText = "115",
        isLoggedIn = pan115Account != null
    )
    val guangya = DriveAccount(
        id = "guangya",
        name = tr("光鸭云盘", "GuangYa Drive"),
        description = formatDriveSubtitle(guangyaAccount?.remark, guangyaAccount?.nickname, platformAccounts["guangya"].orEmpty().size, tr("登录后浏览文件与下载", "Sign in to browse files and download")),
        avatarText = tr("光", "G"),
        isLoggedIn = guangyaAccount != null
    )
    val ilanzou = DriveAccount(
        id = "ilanzou",
        name = tr("蓝奏云优享版", "Lanzou Premium"),
        description = formatDriveSubtitle(ilanzouAccount?.remark, ilanzouAccount?.nickname, platformAccounts["ilanzou"].orEmpty().size, tr("登录后浏览文件与下载", "Sign in to browse files and download"), mask = true),
        avatarText = tr("蓝优", "LY"),
        isLoggedIn = ilanzouAccount != null
    )
    val lanzou = DriveAccount(
        id = "lanzou",
        name = tr("蓝奏云", "Lanzou Cloud"),
        description = formatDriveSubtitle(lanzouAccount?.remark, lanzouAccount?.nickname, platformAccounts["lanzou"].orEmpty().size, tr("登录后浏览文件与下载", "Sign in to browse files and download"), mask = true),
        avatarText = tr("蓝", "Blue"),
        isLoggedIn = lanzouAccount != null
    )

    // 进入网盘页加载空间详情（仅已登录平台）
    LaunchedEffect(Unit) {
        driveQuotaViewModel.loadAll(includeBaidu = false)
    }
    // 下拉刷新状态：绑定空间配额加载中状态
    val isRefreshing by driveQuotaViewModel.loading.collectAsStateWithLifecycle()
    // 各平台配额：在 LazyColumn 外读出来（列表内容 lambda 不是 composable，不能在里面 collectAsState）
    val quarkQuota by driveQuotaViewModel.quarkQuota.collectAsStateWithLifecycle()
    val ucQuota by driveQuotaViewModel.ucQuota.collectAsStateWithLifecycle()
    val xunleiQuota by driveQuotaViewModel.xunleiQuota.collectAsStateWithLifecycle()
    val baiduQuota by driveQuotaViewModel.baiduQuota.collectAsStateWithLifecycle()
    val c139Quota by driveQuotaViewModel.c139Quota.collectAsStateWithLifecycle()
    val pan123Quota by driveQuotaViewModel.pan123Quota.collectAsStateWithLifecycle()

    val entries = listOf(
        DriveEntry(quark, quarkQuota, { activeProvider = "quark" }, { showQuarkSheet = true }, onQuarkLogin),
        DriveEntry(uc, ucQuota, { activeProvider = "uc" }, { showUCSheet = true }, onUCLogin),
        DriveEntry(xunlei, xunleiQuota, { activeProvider = "xunlei" }, { showXunleiSheet = true }, onXunleiLogin),
        DriveEntry(baidu, baiduQuota, { activeProvider = "baidu" }, { showBaiduSheet = true }, onBaiduLogin),
        DriveEntry(c139, c139Quota, { activeProvider = "c139" }, { showC139Sheet = true }, onC139Login),
        DriveEntry(pan123, pan123Quota, { activeProvider = "pan123" }, { showPan123Sheet = true }, onPan123Login),
        // 以下 4 个平台暂未接入空间配额（DriveQuotaViewModel 只有 6 个平台），故 quota 为 null。
        // 浏览 ViewModel 未接线时点击退回账号信息弹窗，避免进入空白页。
        DriveEntry(
            pan115, null,
            when {
                pan115CloudViewModel != null -> ({ activeProvider = "pan115" })
                else -> ({ showPan115Sheet = true })
            },
            { showPan115Sheet = true }, onPan115Login
        ),
        DriveEntry(
            guangya, null,
            when {
                guangyaCloudViewModel != null -> ({ activeProvider = "guangya" })
                else -> ({ showGuangYaSheet = true })
            },
            { showGuangYaSheet = true }, onGuangYaLogin
        ),
        DriveEntry(
            ilanzou, null,
            when {
                ilanzouCloudViewModel != null -> ({ activeProvider = "ilanzou" })
                else -> ({ showILanzouSheet = true })
            },
            { showILanzouSheet = true }, onILanzouLogin
        ),
        DriveEntry(
            lanzou, null,
            when {
                lanzouCloudViewModel != null -> ({ activeProvider = "lanzou" })
                else -> ({ showLanzouSheet = true })
            },
            { showLanzouSheet = true }, onLanzouLogin
        ),
    ) + externalDrives.map { (id, drive) ->
        val label = externalAccountLabels[id]
        val saved = label != null
        DriveEntry(
            DriveAccount(
                id = id,
                name = drive.title,
                description = when {
                    saved && label.isNotBlank() && label != drive.title -> label
                    saved -> tr("已登录 · 原生 API 接入", "Signed in · Native API")
                    else -> tr("登录后原生浏览个人文件与高速下载", "Sign in to browse personal files and fast downloads")
                },
                avatarText = drive.avatar,
                isLoggedIn = saved,
            ),
            quota = null,
            onClick = { onOpenExternalDrive(id) },
            onMoreClick = if (saved) ({ onLoginExternalDrive(id) }) else null,
            onLogin = { onLoginExternalDrive(id) },
        )
    }

    val availableBrowserIds = buildSet {
        add("quark"); add("uc"); add("xunlei"); add("baidu"); add("c139"); add("pan123")
        if (pan115CloudViewModel != null) add("pan115")
        if (guangyaCloudViewModel != null) add("guangya")
        if (ilanzouCloudViewModel != null) add("ilanzou")
        if (lanzouCloudViewModel != null) add("lanzou")
    }
    val selectableProviderIds = sortDriveEntries(entries, accountOrder)
        .filter { it.account.id in internalDriveProviderIds && it.account.isLoggedIn && it.account.id in availableBrowserIds }
        .map { it.account.id }
    LaunchedEffect(twoPane, selectableProviderIds) {
        if (twoPane) {
            val next = reconcileDriveProviderSelection(activeProvider, selectableProviderIds)
            if (next != activeProvider) activeProvider = next
        }
    }
    val activeTarget = driveProviderTarget(activeProvider)

    if (twoPane) {
        val hingeSpec = twoPaneHingeSpec(
            layout = LocalWindowLayout.current,
            preferredLeftWidth = 280.dp,
            minLeftWidth = 240.dp,
            maxLeftWidth = 360.dp,
        )
        val dark = MaterialTheme.colorScheme.background.luminance() < 0.5f
        val dividerColor = MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.55f)
        val selectedEntry = entries.firstOrNull { it.account.id == activeProvider }
        Row(
            modifier = modifier.fillMaxSize().padding(horizontal = 12.dp, vertical = 8.dp),
            horizontalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            DriveProviderPane(
                entries = entries,
                accountOrder = accountOrder,
                hideUnlogged = hideUnlogged,
                onHideUnloggedChange = {
                    hideUnlogged = it
                    orderSettings.hideUnloggedDrives = it
                },
                onOrderClick = { showOrder = true },
                onManageAccounts = onManageAccounts,
                selectedProviderId = activeProvider,
                isRefreshing = isRefreshing,
                onRefresh = { driveQuotaViewModel.loadAll() },
                modifier = Modifier.width(hingeSpec.leftWidth).fillMaxHeight(),
            )
            if (hingeSpec.addSpacer) {
                Spacer(Modifier.width(hingeSpec.spacerBeforeDivider))
            }
            VerticalDivider(modifier = Modifier.fillMaxHeight(), color = dividerColor)
            Surface(
                modifier = Modifier.weight(1f).fillMaxHeight(),
                shape = RoundedCornerShape(20.dp),
                color = if (dark) MaterialTheme.colorScheme.surfaceContainerLow else MaterialTheme.colorScheme.surfaceContainerLowest,
                border = BorderStroke(1.dp, dividerColor),
            ) {
                Box(modifier = Modifier.fillMaxSize().clip(RoundedCornerShape(20.dp))) {
                    when {
                        selectedEntry == null || activeTarget == 0 -> DriveProviderPlaceholder(
                            title = tr("选择左侧网盘开始浏览", "Pick a drive on the left"),
                            message = tr("在左侧选择已登录的网盘，右侧会显示目录内容。", "Choose a signed-in drive on the left to browse its folders here."),
                        )
                        !selectedEntry.account.isLoggedIn -> DriveProviderPlaceholder(
                            title = tr("${selectedEntry.account.name} 尚未登录", "${selectedEntry.account.name} is not signed in"),
                            message = tr("登录后即可在右侧浏览文件并下载。", "Sign in to browse files and download from the right pane."),
                            actionLabel = tr("登录", "Sign in"),
                            onAction = selectedEntry.onLogin,
                        )
                        activeProvider.orEmpty() !in availableBrowserIds -> DriveProviderPlaceholder(
                            title = tr("该网盘暂未接入浏览", "This drive is not available yet"),
                            message = tr("请先在账号管理中登录，或等待后续版本接入该网盘。", "Sign in from account management, or wait for a later version to support browsing this drive."),
                        )
                        else -> DriveProviderBrowser(
                            target = activeTarget,
                            scrollBehavior = scrollBehavior,
                            platformAccounts = platformAccounts,
                            onSelectPlatformPrimary = onSelectPlatformPrimary,
                            onAddPlatformAccount = onAddPlatformAccount,
                            onManageAccounts = onManageAccounts,
                            onDownloadStarted = onDownloadStarted,
                            onExit = { activeProvider = null },
                            embeddedInPane = true,
                            escapeRequest = escapeRequest,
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
                        )
                    }
                }
            }
        }
    } else {
        // 原有单列流程：账号列表 ↔ 云盘浏览页：平滑过渡（淡入 + 轻微位移，不僵硬）
        AnimatedContent(
            targetState = activeTarget,
            modifier = modifier.fillMaxSize(),
            transitionSpec = {
                when (ThemeController.motionLevel) {
                    2 -> EnterTransition.None.togetherWith(ExitTransition.None)
                    1 -> fadeIn(effectsDefault()).togetherWith(fadeOut(effectsFast()))
                    else -> (fadeIn(effectsDefault()) + slideInHorizontally(spatialDefault()) { it / 12 })
                        .togetherWith(fadeOut(effectsFast()) + slideOutHorizontally(spatialFast()) { -it / 16 })
                }
            },
            label = "driveContent"
        ) { target ->
            if (target == 0) {
                PullToRefreshBox(
                    isRefreshing = isRefreshing,
                    onRefresh = { driveQuotaViewModel.loadAll() },
                    modifier = Modifier.fillMaxSize()
                ) {
                    DriveListContent(
                        entries = entries,
                        accountOrder = accountOrder,
                        hideUnlogged = hideUnlogged,
                        onHideUnloggedChange = {
                            hideUnlogged = it
                            orderSettings.hideUnloggedDrives = it
                        },
                        onOrderClick = { showOrder = true },
                        onManageAccounts = onManageAccounts,
                        modifier = Modifier.nestedScroll(scrollBehavior.nestedScrollConnection)
                    )
                }
            } else {
                DriveProviderBrowser(
                    target = target,
                    scrollBehavior = scrollBehavior,
                    platformAccounts = platformAccounts,
                    onSelectPlatformPrimary = onSelectPlatformPrimary,
                    onAddPlatformAccount = onAddPlatformAccount,
                    onManageAccounts = onManageAccounts,
                    onDownloadStarted = onDownloadStarted,
                    onExit = { activeProvider = null },
                    embeddedInPane = false,
                    escapeRequest = escapeRequest,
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
                )
            }
        }
    }

    // 已登录夸克：点击卡片弹出账号信息底部弹窗
    if (showQuarkSheet && quarkAccount != null) {
        QuarkAccountSheet(
            account = quarkAccount,
            onLogout = {
                onQuarkLogout()
                showQuarkSheet = false
            },
            onDismiss = { showQuarkSheet = false },
            onUpdateRemark = onQuarkUpdateRemark,
            allAccounts = quarkAllAccounts,
            onSelectPrimary = onQuarkSelectPrimary,
            onDeleteAccount = onQuarkDeleteAccount,
        )
    }

    // 已登录 UC：点击卡片弹出账号信息底部弹窗
    if (showUCSheet && ucAccount != null) {
        UCAccountSheet(
            account = ucAccount,
            onLogout = {
                onUCLogout()
                showUCSheet = false
            },
            onDismiss = { showUCSheet = false }
        )
    }

    // 已登录迅雷：点击卡片弹出账号信息底部弹窗
    if (showXunleiSheet && xunleiAccount != null) {
        XunleiAccountSheet(
            account = xunleiAccount,
            onLogout = {
                onXunleiLogout()
                showXunleiSheet = false
            },
            onDismiss = { showXunleiSheet = false }
        )
    }

    // 已登录百度：点击卡片弹出账号信息底部弹窗
    if (showBaiduSheet && baiduAccount != null) {
        BaiduAccountSheet(
            account = baiduAccount,
            onLogout = {
                onBaiduLogout()
                showBaiduSheet = false
            },
            onDismiss = { showBaiduSheet = false }
        )
    }

    // 已登录 139：点击卡片弹出账号信息底部弹窗
    if (showC139Sheet && c139Account != null) {
        C139AccountSheet(
            account = c139Account,
            onLogout = {
                onC139Logout()
                showC139Sheet = false
            },
            onDismiss = { showC139Sheet = false }
        )
    }

    // 已登录 123：点击卡片弹出账号信息底部弹窗
    if (showPan123Sheet && pan123Account != null) {
        Pan123AccountSheet(
            account = pan123Account,
            onLogout = {
                onPan123Logout()
                showPan123Sheet = false
            },
            onDismiss = { showPan123Sheet = false }
        )
    }

    // 已登录 115：点击卡片弹出账号信息底部弹窗
    if (showPan115Sheet && pan115Account != null) {
        Pan115AccountSheet(
            account = pan115Account,
            onLogout = {
                onPan115Logout()
                showPan115Sheet = false
            },
            onDismiss = { showPan115Sheet = false }
        )
    }

    // 已登录光鸭：点击卡片弹出账号信息底部弹窗
    if (showGuangYaSheet && guangyaAccount != null) {
        GuangYaAccountSheet(
            account = guangyaAccount,
            onLogout = {
                onGuangYaLogout()
                showGuangYaSheet = false
            },
            onDismiss = { showGuangYaSheet = false }
        )
    }

    // 已登录蓝奏云优享版：点击卡片弹出账号信息底部弹窗
    if (showILanzouSheet && ilanzouAccount != null) {
        ILanzouAccountSheet(
            account = ilanzouAccount,
            onLogout = {
                onILanzouLogout()
                showILanzouSheet = false
            },
            onDismiss = { showILanzouSheet = false }
        )
    }

    // 已登录蓝奏云：点击卡片弹出账号信息底部弹窗
    if (showLanzouSheet && lanzouAccount != null) {
        LanzouAccountSheet(
            account = lanzouAccount,
            onLogout = {
                onLanzouLogout()
                showLanzouSheet = false
            },
            onDismiss = { showLanzouSheet = false }
        )
    }
}

/**
 * 无数据层副作用的生产列表。排序只调整组内顺序，始终保留已登录／待登录分组。
 */
@Composable
private fun DriveListContent(
    entries: List<DriveEntry>,
    accountOrder: List<String>,
    hideUnlogged: Boolean,
    onHideUnloggedChange: (Boolean) -> Unit,
    onOrderClick: () -> Unit,
    onManageAccounts: (() -> Unit)?,
    modifier: Modifier = Modifier
) {
    val ordered = sortDriveEntries(entries, accountOrder)
    val loggedIn = ordered.filter { it.account.isLoggedIn }
    val loggedOut = ordered.filterNot { it.account.isLoggedIn }
    Box(modifier.fillMaxSize(), contentAlignment = Alignment.TopCenter) {
        LazyColumn(
            modifier = Modifier.widthIn(max = 720.dp).fillMaxSize(),
            contentPadding = PaddingValues(start = 16.dp, end = 16.dp, top = 12.dp, bottom = LocalBottomBarClearance.current),
            verticalArrangement = Arrangement.spacedBy(16.dp)
        ) {
            item(key = "overview") {
                DriveOverview(loggedIn.size, entries.size, onManageAccounts.takeIf { loggedIn.isNotEmpty() })
            }
            item(key = "display_options") {
                Surface(
                    Modifier.fillMaxWidth(), shape = MaterialTheme.shapes.large,
                    color = MaterialTheme.colorScheme.surface
                ) {
                    Column(Modifier.padding(4.dp)) {
                        Surface(onClick = onOrderClick, shape = RoundedCornerShape(16.dp), color = Color.Transparent) {
                            Row(
                                Modifier.fillMaxWidth().heightIn(min = 48.dp).padding(horizontal = 12.dp, vertical = 6.dp),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(12.dp)
                            ) {
                                Icon(Icons.Outlined.Sort, null, tint = MaterialTheme.colorScheme.primary)
                                Text(tr("平台排序", "Provider order"), modifier = Modifier.weight(1f), style = MaterialTheme.typography.bodyLarge)
                                Icon(Icons.Outlined.ChevronRight, null, tint = MaterialTheme.colorScheme.onSurfaceVariant)
                            }
                        }
                        HorizontalDivider(Modifier.padding(horizontal = 12.dp), color = MaterialTheme.colorScheme.outlineVariant)
                        Row(
                            modifier = Modifier.fillMaxWidth().clip(RoundedCornerShape(16.dp))
                                .toggleable(value = hideUnlogged, role = Role.Switch, onValueChange = onHideUnloggedChange)
                                .heightIn(min = 48.dp).padding(horizontal = 12.dp, vertical = 6.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(12.dp)
                        ) {
                            Text(tr("隐藏未登录网盘", "Hide signed-out drives"), modifier = Modifier.weight(1f), style = MaterialTheme.typography.bodyLarge)
                            Switch(checked = hideUnlogged, onCheckedChange = null)
                        }
                    }
                }
            }
            if (loggedIn.isNotEmpty()) {
                item(key = "logged_in") { DriveAccountGroup(tr("已登录", "Signed in"), loggedIn) }
            }
            if (!hideUnlogged && loggedOut.isNotEmpty()) {
                item(key = "logged_out") {
                    DriveAccountGroup(if (loggedIn.isEmpty()) tr("全部网盘", "All drives") else tr("待登录", "Not signed in"), loggedOut)
                }
            }
            if (hideUnlogged && loggedIn.isEmpty()) {
                item(key = "empty") {
                    Card(
                        Modifier.fillMaxWidth(), shape = RoundedCornerShape(24.dp),
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceContainerLow)
                    ) {
                        Column(Modifier.padding(20.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                            Icon(Icons.Outlined.Cloud, null, tint = MaterialTheme.colorScheme.primary)
                            Text(tr("还没有已登录账号", "No signed-in accounts yet"), style = MaterialTheme.typography.titleMedium)
                            Text(tr("显示全部网盘，选择一个平台登录后即可浏览文件与下载。", "Show all drives and sign in to a provider to browse files and download."), style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
                            FilledTonalButton(onClick = { onHideUnloggedChange(false) }, modifier = Modifier.heightIn(min = 48.dp)) {
                                Text(tr("显示全部网盘", "Show all drives"))
                            }
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun DriveOverview(loggedInCount: Int, platformCount: Int, onManageAccounts: (() -> Unit)?) {
    Surface(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(18.dp),
        color = MaterialTheme.colorScheme.primaryContainer,
    ) {
        Row(
            modifier = Modifier.fillMaxWidth().padding(14.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            Surface(
                modifier = Modifier.size(42.dp),
                shape = RoundedCornerShape(13.dp),
                color = MaterialTheme.colorScheme.primary.copy(alpha = 0.12f),
                contentColor = MaterialTheme.colorScheme.primary,
            ) {
                Box(contentAlignment = Alignment.Center) {
                    Icon(Icons.Outlined.Cloud, contentDescription = null, modifier = Modifier.size(23.dp))
                }
            }
            Column(modifier = Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(3.dp)) {
                Text(
                    tr("$loggedInCount / $platformCount 个平台已登录", "$loggedInCount / $platformCount providers signed in"),
                    style = MaterialTheme.typography.titleSmall,
                    fontWeight = FontWeight.SemiBold,
                    color = MaterialTheme.colorScheme.onPrimaryContainer,
                )
                Text(
                    if (loggedInCount == 0) tr("选择平台登录后浏览与下载", "Sign in to a provider to browse and download") else tr("浏览文件或管理账号", "Browse files or manage accounts"),
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onPrimaryContainer.copy(alpha = 0.78f),
                )
            }
            if (onManageAccounts != null) {
                FilledTonalButton(
                    onClick = onManageAccounts,
                    modifier = Modifier.heightIn(min = 48.dp),
                    shape = RoundedCornerShape(12.dp),
                ) {
                    Icon(Icons.Outlined.ManageAccounts, null, Modifier.size(18.dp))
                    Spacer(Modifier.width(6.dp))
                    Text(tr("管理账号", "Manage accounts"), style = MaterialTheme.typography.labelLarge)
                }
            }
        }
    }
}

@Composable
private fun DriveAccountGroup(title: String, entries: List<DriveEntry>) {
    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
        Row(
            Modifier.fillMaxWidth().padding(horizontal = 4.dp), verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            Text(title, style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold, modifier = Modifier.weight(1f))
            Text("${entries.size}" + tr(" 个平台", " providers"), style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
        }
        Surface(
            Modifier.fillMaxWidth(), shape = RoundedCornerShape(24.dp),
            color = MaterialTheme.colorScheme.surfaceContainerLow
        ) {
            Column(Modifier.padding(4.dp)) {
                entries.forEachIndexed { index, entry ->
                    if (index > 0) HorizontalDivider(Modifier.padding(horizontal = 12.dp), color = MaterialTheme.colorScheme.outlineVariant)
                    DriveAccountCard(
                        account = entry.account, quota = entry.quota,
                        onClick = if (entry.account.isLoggedIn) entry.onClick else entry.onLogin,
                        onMoreClick = entry.onMoreClick.takeIf { entry.account.isLoggedIn }
                    )
                }
            }
        }
    }
}

@Composable
private fun DriveAccountCard(account: DriveAccount, quota: QuotaInfo?, onClick: () -> Unit, onMoreClick: (() -> Unit)?) {
    val largeText = LocalDensity.current.fontScale > 1.2f
    Surface(
        onClick = onClick, modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(16.dp), color = Color.Transparent
    ) {
        Column(Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                val logoRes = com.yunget.app.ui.items.platformLogoRes(account.id)
                if (logoRes != null) {
                    Image(painterResource(logoRes), contentDescription = null, modifier = Modifier.size(40.dp), contentScale = ContentScale.Fit)
                } else {
                    Surface(shape = RoundedCornerShape(16.dp), color = MaterialTheme.colorScheme.secondaryContainer) {
                        Box(Modifier.size(40.dp), contentAlignment = Alignment.Center) {
                            Text(account.avatarText, style = MaterialTheme.typography.labelLarge, color = MaterialTheme.colorScheme.onSecondaryContainer)
                        }
                    }
                }
                Text(account.name, modifier = Modifier.weight(1f), style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.Medium)
                if (account.isLoggedIn && onMoreClick != null) {
                    IconButton(onClick = onMoreClick, modifier = Modifier.size(48.dp)) {
                        Icon(Icons.Outlined.MoreVert, contentDescription = tr("${account.name}账号选项", "${account.name} account options"), tint = MaterialTheme.colorScheme.onSurfaceVariant)
                    }
                } else {
                    Icon(
                        if (account.isLoggedIn) Icons.Outlined.ChevronRight else Icons.AutoMirrored.Outlined.Login,
                        contentDescription = if (account.isLoggedIn) tr("浏览文件", "Browse files") else tr("登录", "Sign in"),
                        tint = MaterialTheme.colorScheme.primary, modifier = Modifier.size(24.dp)
                    )
                }
            }
            Column(
                Modifier.fillMaxWidth().padding(start = if (largeText) 0.dp else 52.dp),
                verticalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                Text(account.description, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
                if (account.isLoggedIn && quota != null) QuotaInlineBar(quota)
            }
        }
    }
}

@Composable
private fun QuotaInlineBar(quota: QuotaInfo) {
    Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
        Text(
            if (quota.total > 0) tr("已用 ${formatBytes(quota.used)} / ${formatBytes(quota.total)}", "Used ${formatBytes(quota.used)} / ${formatBytes(quota.total)}")
            else tr("已用 ${formatBytes(quota.used)} · 总容量暂未获取", "Used ${formatBytes(quota.used)} · Total capacity unavailable"),
            style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant
        )
        if (quota.total > 0) {
            LinearProgressIndicator(
                progress = { (quota.used.toFloat() / quota.total.toFloat()).coerceIn(0f, 1f) },
                modifier = Modifier.fillMaxWidth().height(6.dp), color = MaterialTheme.colorScheme.primary,
                trackColor = MaterialTheme.colorScheme.surfaceContainerHighest
            )
        }
    }
}

/** 平板双栏左栏：网盘/账号列表，点击切换右侧目录。 */
@Composable
private fun DriveProviderPane(
    entries: List<DriveEntry>,
    accountOrder: List<String>,
    hideUnlogged: Boolean,
    onHideUnloggedChange: (Boolean) -> Unit,
    onOrderClick: () -> Unit,
    onManageAccounts: (() -> Unit)?,
    selectedProviderId: String?,
    isRefreshing: Boolean,
    onRefresh: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val ordered = sortDriveEntries(entries, accountOrder)
    val loggedIn = ordered.filter { it.account.isLoggedIn }
    val loggedOut = ordered.filterNot { it.account.isLoggedIn }
    val dark = MaterialTheme.colorScheme.background.luminance() < 0.5f
    val paneColor = if (dark) MaterialTheme.colorScheme.surfaceContainerLow else MaterialTheme.colorScheme.surfaceContainerLowest
    val dividerColor = MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.55f)
    Surface(
        modifier = modifier,
        shape = RoundedCornerShape(20.dp),
        color = paneColor,
        border = BorderStroke(1.dp, dividerColor),
    ) {
        Column(Modifier.fillMaxSize()) {
            Column(
                modifier = Modifier.fillMaxWidth().padding(start = 14.dp, end = 8.dp, top = 12.dp, bottom = 8.dp),
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Column(modifier = Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                        Text(
                            text = tr("网盘账号", "Drive accounts"),
                            style = MaterialTheme.typography.titleMedium,
                            fontWeight = FontWeight.SemiBold,
                        )
                        Text(
                            text = tr("点击切换右侧目录", "Tap to switch the folder pane"),
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                        )
                    }
                    if (onManageAccounts != null && loggedIn.isNotEmpty()) {
                        IconButton(onClick = onManageAccounts, modifier = Modifier.size(40.dp)) {
                            Icon(
                                Icons.Outlined.ManageAccounts,
                                contentDescription = tr("管理账号", "Manage accounts"),
                                tint = MaterialTheme.colorScheme.onSurfaceVariant,
                                modifier = Modifier.size(20.dp),
                            )
                        }
                    }
                    IconButton(onClick = onOrderClick, modifier = Modifier.size(40.dp)) {
                        Icon(
                            Icons.Outlined.Sort,
                            contentDescription = tr("平台排序", "Provider order"),
                            tint = MaterialTheme.colorScheme.onSurfaceVariant,
                            modifier = Modifier.size(20.dp),
                        )
                    }
                }
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .heightIn(min = 40.dp)
                        .clip(RoundedCornerShape(10.dp))
                        .toggleable(value = hideUnlogged, role = Role.Switch, onValueChange = onHideUnloggedChange),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Text(
                        text = tr("隐藏未登录网盘", "Hide signed-out drives"),
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        modifier = Modifier.weight(1f),
                    )
                    Switch(checked = hideUnlogged, onCheckedChange = null)
                }
            }
            HorizontalDivider(color = dividerColor)
            PullToRefreshBox(
                isRefreshing = isRefreshing,
                onRefresh = onRefresh,
                modifier = Modifier.weight(1f).fillMaxWidth(),
            ) {
                LazyColumn(
                    modifier = Modifier.fillMaxSize(),
                    contentPadding = PaddingValues(
                        start = 12.dp, end = 12.dp, top = 10.dp,
                        bottom = LocalBottomBarClearance.current,
                    ),
                    verticalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    if (loggedIn.isNotEmpty()) {
                        item(key = "pane_logged_header") {
                            DriveProviderGroupHeader(tr("已登录", "Signed in"), loggedIn.size)
                        }
                        items(loggedIn, key = { "pane:${it.account.id}" }) { entry ->
                            DriveProviderPaneCard(
                                entry = entry,
                                selected = entry.account.id == selectedProviderId,
                                onClick = if (entry.account.isLoggedIn) entry.onClick else entry.onLogin,
                                onMoreClick = entry.onMoreClick.takeIf { entry.account.isLoggedIn },
                            )
                        }
                    }
                    if (!hideUnlogged && loggedOut.isNotEmpty()) {
                        item(key = "pane_loggedout_header") {
                            DriveProviderGroupHeader(
                                if (loggedIn.isEmpty()) tr("全部网盘", "All drives") else tr("待登录", "Not signed in"),
                                loggedOut.size,
                            )
                        }
                        items(loggedOut, key = { "pane:${it.account.id}" }) { entry ->
                            DriveProviderPaneCard(
                                entry = entry,
                                selected = entry.account.id == selectedProviderId,
                                onClick = entry.onLogin,
                                onMoreClick = null,
                            )
                        }
                    }
                    if (hideUnlogged && loggedIn.isEmpty()) {
                        item(key = "pane_empty") {
                            Card(
                                Modifier.fillMaxWidth(),
                                shape = RoundedCornerShape(18.dp),
                                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceContainerLow),
                            ) {
                                Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                                    Text(tr("还没有已登录账号", "No signed-in accounts yet"), style = MaterialTheme.typography.titleSmall)
                                    Text(
                                        tr("显示全部网盘，选择平台登录后即可在右侧浏览。", "Show all drives and sign in to browse in the right pane."),
                                        style = MaterialTheme.typography.bodySmall,
                                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                                    )
                                    FilledTonalButton(
                                        onClick = { onHideUnloggedChange(false) },
                                        modifier = Modifier.heightIn(min = 44.dp),
                                    ) { Text(tr("显示全部网盘", "Show all drives")) }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun DriveProviderGroupHeader(title: String, count: Int) {
    Row(
        modifier = Modifier.fillMaxWidth().padding(horizontal = 4.dp, vertical = 2.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(8.dp),
    ) {
        Text(title, style = MaterialTheme.typography.labelLarge, fontWeight = FontWeight.SemiBold, modifier = Modifier.weight(1f))
        Text(
            "$count" + tr(" 个平台", " providers"),
            style = MaterialTheme.typography.bodySmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
        )
    }
}

@Composable
private fun DriveProviderPaneCard(
    entry: DriveEntry,
    selected: Boolean,
    onClick: () -> Unit,
    onMoreClick: (() -> Unit)?,
) {
    val account = entry.account
    val dark = MaterialTheme.colorScheme.background.luminance() < 0.5f
    val container = when {
        selected -> MaterialTheme.colorScheme.primaryContainer.copy(alpha = 0.55f)
        dark -> MaterialTheme.colorScheme.surfaceContainerHigh
        else -> MaterialTheme.colorScheme.surfaceContainerLow
    }
    val borderColor = if (selected) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.55f)
    Surface(
        onClick = onClick,
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(16.dp),
        color = container,
        border = BorderStroke(if (selected) 2.dp else 1.dp, borderColor),
    ) {
        Row(
            modifier = Modifier.fillMaxWidth().padding(start = 10.dp, end = 4.dp, top = 10.dp, bottom = 10.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            val logoRes = com.yunget.app.ui.items.platformLogoRes(account.id)
            if (logoRes != null) {
                Image(
                    painterResource(logoRes),
                    contentDescription = null,
                    modifier = Modifier.size(36.dp),
                    contentScale = ContentScale.Fit,
                )
            } else {
                Surface(shape = RoundedCornerShape(12.dp), color = MaterialTheme.colorScheme.secondaryContainer) {
                    Box(Modifier.size(36.dp), contentAlignment = Alignment.Center) {
                        Text(
                            account.avatarText,
                            style = MaterialTheme.typography.labelMedium,
                            color = MaterialTheme.colorScheme.onSecondaryContainer,
                        )
                    }
                }
            }
            Column(modifier = Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                Text(
                    text = account.name,
                    style = MaterialTheme.typography.bodyMedium,
                    fontWeight = FontWeight.SemiBold,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                )
                Text(
                    text = driveProviderPaneSubtitle(account),
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                )
            }
            if (selected) {
                Box(Modifier.size(8.dp).background(MaterialTheme.colorScheme.primary, CircleShape))
            }
            if (account.isLoggedIn && onMoreClick != null) {
                IconButton(onClick = onMoreClick, modifier = Modifier.size(44.dp)) {
                    Icon(
                        Icons.Outlined.MoreVert,
                        contentDescription = tr("${account.name}账号选项", "${account.name} account options"),
                        tint = MaterialTheme.colorScheme.onSurfaceVariant,
                        modifier = Modifier.size(20.dp),
                    )
                }
            } else if (!account.isLoggedIn) {
                Icon(
                    Icons.AutoMirrored.Outlined.Login,
                    contentDescription = tr("登录", "Sign in"),
                    tint = MaterialTheme.colorScheme.primary,
                    modifier = Modifier.size(20.dp),
                )
            }
        }
    }
}

private fun driveProviderPaneSubtitle(account: DriveAccount): String {
    if (!account.isLoggedIn) return tr("未登录 · 点击登录", "Not signed in · Tap to sign in")
    val fallback = tr("登录后浏览文件与下载", "Sign in to browse files and download")
    return if (account.description.isBlank() || account.description == fallback) {
        tr("已登录 · 浏览文件", "Signed in · Browse files")
    } else {
        account.description
    }
}

@Composable
private fun DriveProviderPlaceholder(
    title: String,
    message: String,
    actionLabel: String? = null,
    onAction: (() -> Unit)? = null,
) {
    Column(
        modifier = Modifier.fillMaxSize().padding(24.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center,
    ) {
        Icon(
            Icons.Outlined.Cloud,
            contentDescription = null,
            tint = MaterialTheme.colorScheme.primary,
            modifier = Modifier.size(40.dp),
        )
        Spacer(Modifier.height(12.dp))
        Text(title, style = MaterialTheme.typography.titleMedium, textAlign = TextAlign.Center)
        Spacer(Modifier.height(4.dp))
        Text(
            text = message,
            style = MaterialTheme.typography.bodyMedium,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            textAlign = TextAlign.Center,
        )
        if (actionLabel != null && onAction != null) {
            Spacer(Modifier.height(16.dp))
            FilledTonalButton(onClick = onAction, modifier = Modifier.heightIn(min = 48.dp)) {
                Text(actionLabel)
            }
        }
    }
}

@Composable
private fun DriveProviderBrowser(
    target: Int,
    scrollBehavior: TopAppBarScrollBehavior,
    platformAccounts: Map<String, List<com.yunget.app.ui.items.MultiAccountRow>>,
    onSelectPlatformPrimary: (String, String) -> Unit,
    onAddPlatformAccount: (String) -> Unit,
    onManageAccounts: (() -> Unit)?,
    onDownloadStarted: () -> Unit,
    onExit: () -> Unit,
    embeddedInPane: Boolean,
    escapeRequest: Int = 0,
    quarkCloudViewModel: QuarkCloudViewModel,
    ucCloudViewModel: UCCoudViewModel,
    xunleiCloudViewModel: XunleiCloudViewModel,
    baiduCloudViewModel: BaiduCloudViewModel,
    c139CloudViewModel: C139CloudViewModel,
    pan123CloudViewModel: Pan123CloudViewModel,
    pan115CloudViewModel: Pan115CloudViewModel?,
    guangyaCloudViewModel: GuangYaCloudViewModel?,
    ilanzouCloudViewModel: ILanzouCloudViewModel?,
    lanzouCloudViewModel: LanzouCloudViewModel?,
) {
    when (target) {
        1 -> com.yunget.app.ui.components.CloudAccountSwitchHost(
            platformKey = "quark",
            accounts = platformAccounts["quark"].orEmpty(),
            onSelectPrimary = { onSelectPlatformPrimary("quark", it) },
            onAddAccount = { onAddPlatformAccount("quark") },
            onManageAccounts = onManageAccounts,
            onReloadRoot = { quarkCloudViewModel.loadRoot() },
        ) {
            CloudDriveScreen(
                viewModel = quarkCloudViewModel,
                scrollBehavior = scrollBehavior,
                onExit = onExit,
                onDownloadStarted = onDownloadStarted,
                embeddedInPane = embeddedInPane,
                escapeRequest = escapeRequest,
            )
        }
        2 -> com.yunget.app.ui.components.CloudAccountSwitchHost(
            platformKey = "uc",
            accounts = platformAccounts["uc"].orEmpty(),
            onSelectPrimary = { onSelectPlatformPrimary("uc", it) },
            onAddAccount = { onAddPlatformAccount("uc") },
            onManageAccounts = onManageAccounts,
            onReloadRoot = { ucCloudViewModel.loadRoot() },
        ) {
            UCCoudScreen(
                viewModel = ucCloudViewModel,
                scrollBehavior = scrollBehavior,
                onExit = onExit,
                onDownloadStarted = onDownloadStarted,
                embeddedInPane = embeddedInPane,
                escapeRequest = escapeRequest,
            )
        }
        3 -> com.yunget.app.ui.components.CloudAccountSwitchHost(
            platformKey = "xunlei",
            accounts = platformAccounts["xunlei"].orEmpty(),
            onSelectPrimary = { onSelectPlatformPrimary("xunlei", it) },
            onAddAccount = { onAddPlatformAccount("xunlei") },
            onManageAccounts = onManageAccounts,
            onReloadRoot = { xunleiCloudViewModel.loadRoot() },
        ) {
            XunleiCloudScreen(
                viewModel = xunleiCloudViewModel,
                scrollBehavior = scrollBehavior,
                onExit = onExit,
                onDownloadStarted = onDownloadStarted,
                embeddedInPane = embeddedInPane,
                escapeRequest = escapeRequest,
            )
        }
        4 -> com.yunget.app.ui.components.CloudAccountSwitchHost(
            platformKey = "baidu",
            accounts = platformAccounts["baidu"].orEmpty(),
            onSelectPrimary = { onSelectPlatformPrimary("baidu", it) },
            onAddAccount = { onAddPlatformAccount("baidu") },
            onManageAccounts = onManageAccounts,
            onReloadRoot = { baiduCloudViewModel.loadRoot() },
        ) {
            BaiduCloudScreen(
                viewModel = baiduCloudViewModel,
                scrollBehavior = scrollBehavior,
                onExit = onExit,
                onDownloadStarted = onDownloadStarted,
                embeddedInPane = embeddedInPane,
                escapeRequest = escapeRequest,
            )
        }
        5 -> com.yunget.app.ui.components.CloudAccountSwitchHost(
            platformKey = "c139",
            accounts = platformAccounts["c139"].orEmpty(),
            onSelectPrimary = { onSelectPlatformPrimary("c139", it) },
            onAddAccount = { onAddPlatformAccount("c139") },
            onManageAccounts = onManageAccounts,
            onReloadRoot = { c139CloudViewModel.loadRoot() },
        ) {
            C139CloudScreen(
                viewModel = c139CloudViewModel,
                scrollBehavior = scrollBehavior,
                onExit = onExit,
                onDownloadStarted = onDownloadStarted,
                embeddedInPane = embeddedInPane,
                escapeRequest = escapeRequest,
            )
        }
        6 -> com.yunget.app.ui.components.CloudAccountSwitchHost(
            platformKey = "pan123",
            accounts = platformAccounts["pan123"].orEmpty(),
            onSelectPrimary = { onSelectPlatformPrimary("pan123", it) },
            onAddAccount = { onAddPlatformAccount("pan123") },
            onManageAccounts = onManageAccounts,
            onReloadRoot = { pan123CloudViewModel.loadRoot() },
        ) {
            Pan123CloudScreen(
                viewModel = pan123CloudViewModel,
                scrollBehavior = scrollBehavior,
                onExit = onExit,
                onDownloadStarted = onDownloadStarted,
                embeddedInPane = embeddedInPane,
                escapeRequest = escapeRequest,
            )
        }
        7 -> pan115CloudViewModel?.let { vm ->
            com.yunget.app.ui.components.CloudAccountSwitchHost(
                platformKey = "pan115",
                accounts = platformAccounts["pan115"].orEmpty(),
                onSelectPrimary = { onSelectPlatformPrimary("pan115", it) },
                onAddAccount = { onAddPlatformAccount("pan115") },
                onManageAccounts = onManageAccounts,
                onReloadRoot = { vm.loadRoot() },
            ) {
                Pan115CloudScreen(
                    viewModel = vm,
                    scrollBehavior = scrollBehavior,
                    onExit = onExit,
                    onDownloadStarted = onDownloadStarted,
                    embeddedInPane = embeddedInPane,
                    escapeRequest = escapeRequest,
                )
            }
        }
        8 -> guangyaCloudViewModel?.let { vm ->
            com.yunget.app.ui.components.CloudAccountSwitchHost(
                platformKey = "guangya",
                accounts = platformAccounts["guangya"].orEmpty(),
                onSelectPrimary = { onSelectPlatformPrimary("guangya", it) },
                onAddAccount = { onAddPlatformAccount("guangya") },
                onManageAccounts = onManageAccounts,
                onReloadRoot = { vm.loadRoot() },
            ) {
                GuangYaCloudScreen(
                    viewModel = vm,
                    scrollBehavior = scrollBehavior,
                    onExit = onExit,
                    onDownloadStarted = onDownloadStarted,
                    embeddedInPane = embeddedInPane,
                    escapeRequest = escapeRequest,
                )
            }
        }
        9 -> ilanzouCloudViewModel?.let { vm ->
            com.yunget.app.ui.components.CloudAccountSwitchHost(
                platformKey = "ilanzou",
                accounts = platformAccounts["ilanzou"].orEmpty(),
                onSelectPrimary = { onSelectPlatformPrimary("ilanzou", it) },
                onAddAccount = { onAddPlatformAccount("ilanzou") },
                onManageAccounts = onManageAccounts,
                onReloadRoot = { vm.loadRoot() },
            ) {
                ILanzouCloudScreen(
                    viewModel = vm,
                    scrollBehavior = scrollBehavior,
                    onExit = onExit,
                    onDownloadStarted = onDownloadStarted,
                    embeddedInPane = embeddedInPane,
                    escapeRequest = escapeRequest,
                )
            }
        }
        10 -> lanzouCloudViewModel?.let { vm ->
            com.yunget.app.ui.components.CloudAccountSwitchHost(
                platformKey = "lanzou",
                accounts = platformAccounts["lanzou"].orEmpty(),
                onSelectPrimary = { onSelectPlatformPrimary("lanzou", it) },
                onAddAccount = { onAddPlatformAccount("lanzou") },
                onManageAccounts = onManageAccounts,
                onReloadRoot = { vm.loadRoot() },
            ) {
                LanzouCloudScreen(
                    viewModel = vm,
                    scrollBehavior = scrollBehavior,
                    onExit = onExit,
                    onDownloadStarted = onDownloadStarted,
                    embeddedInPane = embeddedInPane,
                    escapeRequest = escapeRequest,
                )
            }
        }
    }
}

/** 官方 Screenshot Preview 使用真实生产布局和明确的假账号、假配额；不访问数据层。 */
@Composable
private fun drivePreviewEntries(): List<DriveEntry> = remember {
    listOf(
        DriveEntry(
            DriveAccount("quark", tr("夸克网盘", "Quark Drive"), tr("工作资料 · 主账号（预览）", "Work files · Primary account (preview)"), tr("夸", "Q"), true),
            QuotaInfo(used = 96L * 1024 * 1024 * 1024, total = 512L * 1024 * 1024 * 1024), {}, {}, {}
        ),
        DriveEntry(
            DriveAccount("baidu", tr("百度网盘", "Baidu Netdisk"), tr("照片与日常备份（预览）", "Photos & daily backup (preview)"), tr("度", "D"), true),
            QuotaInfo(used = 320L * 1024 * 1024 * 1024, total = 1024L * 1024 * 1024 * 1024), {}, {}, {}
        ),
        DriveEntry(DriveAccount("uc", tr("UC 网盘", "UC Drive"), tr("登录后浏览文件与下载", "Sign in to browse files and download"), "UC"), null, {}, null, {}),
        DriveEntry(DriveAccount("lanzou", tr("蓝奏云", "Lanzou Cloud"), tr("登录后浏览文件与下载", "Sign in to browse files and download"), tr("蓝", "Blue")), null, {}, null, {})
    )
}

@Composable
internal fun DrivePreviewContent() {
    DriveListContent(
        entries = drivePreviewEntries(), accountOrder = emptyList(), hideUnlogged = false,
        onHideUnloggedChange = {}, onOrderClick = {}, onManageAccounts = {}
    )
}

/** 平板双栏截图预览：左侧网盘账号列表 + 右侧目录区占位（不访问数据层）。 */
@Composable
internal fun DriveTwoPanePreviewContent() {
    val entries = drivePreviewEntries()
    val dark = MaterialTheme.colorScheme.background.luminance() < 0.5f
    val dividerColor = MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.55f)
    Row(
        modifier = Modifier.fillMaxSize().padding(horizontal = 12.dp, vertical = 8.dp),
        horizontalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        DriveProviderPane(
            entries = entries,
            accountOrder = emptyList(),
            hideUnlogged = false,
            onHideUnloggedChange = {},
            onOrderClick = {},
            onManageAccounts = {},
            selectedProviderId = "quark",
            isRefreshing = false,
            onRefresh = {},
            modifier = Modifier.width(280.dp).fillMaxHeight(),
        )
        VerticalDivider(modifier = Modifier.fillMaxHeight(), color = dividerColor)
        Surface(
            modifier = Modifier.weight(1f).fillMaxHeight(),
            shape = RoundedCornerShape(20.dp),
            color = if (dark) MaterialTheme.colorScheme.surfaceContainerLow else MaterialTheme.colorScheme.surfaceContainerLowest,
            border = BorderStroke(1.dp, dividerColor),
        ) {
            Box(modifier = Modifier.fillMaxSize().clip(RoundedCornerShape(20.dp))) {
                DriveProviderPlaceholder(
                    title = tr("夸克网盘", "Quark Drive"),
                    message = tr(
                        "平板双栏预览：右侧为当前网盘的目录浏览区（生产环境嵌入真实 CloudDriveScreen）。",
                        "Tablet two-pane preview: the right pane hosts the selected drive's folder browser (real CloudDriveScreen in production).",
                    ),
                )
            }
        }
    }
}

private fun formatBytes(bytes: Long): String {
    if (bytes <= 0) return "0 B"
    val units = arrayOf("B", "KB", "MB", "GB", "TB")
    var value = bytes.toDouble()
    var unit = 0
    while (value >= 1024 && unit < units.size - 1) { value /= 1024; unit++ }
    return if (unit == 0) "$bytes B" else String.format("%.1f %s", value, units[unit])
}
