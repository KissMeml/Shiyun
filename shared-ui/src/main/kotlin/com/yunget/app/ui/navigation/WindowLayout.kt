package com.yunget.app.ui.navigation

import androidx.compose.runtime.Composable
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.compositionLocalOf
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp

/**
 * 窗口宽度断点（以窗口宽度为准，不是设备物理尺寸）。
 *
 * - Compact：< 600dp（手机竖屏、分屏 1/3）——保持现有悬浮玻璃底栏与单列布局；
 * - Medium：600–839dp（小平板竖屏、折叠屏展开、分屏 1/2）——左侧 NavigationRail + 单列；
 * - Expanded：>= 840dp（平板横屏、自由窗口宽窗）——左侧 NavigationRail + 双栏页面。
 */
enum class WindowWidthClass { Compact, Medium, Expanded }

/**
 * 共享的自适应窗口布局描述。由 MainActivity 的 WindowSizeClass 驱动，
 * 通过 [LocalWindowLayout] 下发给各页面，避免每页自己读 Configuration 算断点。
 */
@Immutable
data class AppWindowLayout(
    val widthDp: Int,
    val heightDp: Int,
    val widthClass: WindowWidthClass,
    /** Medium/Expanded 使用左侧 NavigationRail；Compact 使用悬浮底栏。 */
    val useRail: Boolean,
    /** Expanded 下页面可启用左列表/右详情双栏；Medium 不强行分栏。 */
    val twoPane: Boolean,
    /** 极矮窗口（< 360dp）：按宽度决定导航形态，页面可隐藏/压缩大标题。 */
    val isShortHeight: Boolean,
    /** 列表底部需要预留的导航安全留白：Compact 112dp，Rail 模式 24dp。 */
    val bottomBarClearance: Dp,
) {
    val isCompact: Boolean get() = widthClass == WindowWidthClass.Compact
    val isMedium: Boolean get() = widthClass == WindowWidthClass.Medium
    val isExpanded: Boolean get() = widthClass == WindowWidthClass.Expanded
}

/** 默认按手机竖屏计算，保证 Preview / 未提供窗口信息的宿主保持 Compact 行为。 */
val LocalWindowLayout = staticCompositionLocalOf { appWindowLayout(412, 915) }

/** 页面列表底部留白：Compact 保留 1.4.27 的 112dp，Rail 模式只留 24dp。 */
val LocalBottomBarClearance = compositionLocalOf { COMPACT_BOTTOM_CLEARANCE_DP.dp }

/**
 * 大屏页面内容最大宽度：Compact 不限制（[Dp.Unspecified]），Medium/Expanded 居中限宽 860dp。
 * 用于设置页、二级页与向导；Compact 下 widthIn(max = Unspecified) 不产生任何约束。
 */
val LocalPageContentMaxWidth: Dp
    @Composable get() = pageContentMaxWidthFor(LocalWindowLayout.current)

/** 平板弹窗/底部弹窗最大宽度：Compact 不限制，Medium/Expanded 居中限宽 600dp。 */
val LocalDialogMaxWidth: Dp
    @Composable get() = dialogMaxWidthFor(LocalWindowLayout.current)

internal const val COMPACT_WIDTH_BREAKPOINT_DP = 600
internal const val EXPANDED_WIDTH_BREAKPOINT_DP = 840
internal const val SHORT_HEIGHT_BREAKPOINT_DP = 360
internal const val COMPACT_BOTTOM_CLEARANCE_DP = 112
internal const val RAIL_BOTTOM_CLEARANCE_DP = 24
internal const val TABLET_CONTENT_MAX_WIDTH_DP = 860
internal const val TABLET_DIALOG_MAX_WIDTH_DP = 600

internal fun pageContentMaxWidthFor(layout: AppWindowLayout): Dp =
    if (layout.isCompact) Dp.Unspecified else TABLET_CONTENT_MAX_WIDTH_DP.dp

internal fun dialogMaxWidthFor(layout: AppWindowLayout): Dp =
    if (layout.isCompact) Dp.Unspecified else TABLET_DIALOG_MAX_WIDTH_DP.dp

internal fun windowWidthClassFor(widthDp: Int): WindowWidthClass = when {
    widthDp >= EXPANDED_WIDTH_BREAKPOINT_DP -> WindowWidthClass.Expanded
    widthDp >= COMPACT_WIDTH_BREAKPOINT_DP -> WindowWidthClass.Medium
    else -> WindowWidthClass.Compact
}

/**
 * 兼容旧调用点：宽度达到 600dp 即使用 Rail。
 *
 * 高度不再决定导航形态（极矮窗口也保留 Rail，避免 112dp 底栏留白吃掉本就不高的内容区）；
 * 高度 < 360dp 通过 [AppWindowLayout.isShortHeight] 交给页面做标题压缩。
 */
@Suppress("UNUSED_PARAMETER")
internal fun usesNavigationRail(widthDp: Int, heightDp: Int): Boolean =
    windowWidthClassFor(widthDp) != WindowWidthClass.Compact

internal fun appWindowLayout(
    widthDp: Int,
    heightDp: Int,
    widthClassOverride: WindowWidthClass? = null,
): AppWindowLayout {
    val widthClass = widthClassOverride ?: windowWidthClassFor(widthDp)
    val useRail = widthClass != WindowWidthClass.Compact
    return AppWindowLayout(
        widthDp = widthDp,
        heightDp = heightDp,
        widthClass = widthClass,
        useRail = useRail,
        twoPane = widthClass == WindowWidthClass.Expanded,
        isShortHeight = heightDp < SHORT_HEIGHT_BREAKPOINT_DP,
        bottomBarClearance = if (useRail) RAIL_BOTTOM_CLEARANCE_DP.dp else COMPACT_BOTTOM_CLEARANCE_DP.dp,
    )
}
