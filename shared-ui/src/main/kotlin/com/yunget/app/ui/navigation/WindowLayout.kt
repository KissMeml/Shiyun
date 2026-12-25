package com.yunget.app.ui.navigation

import androidx.compose.runtime.Composable
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.compositionLocalOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import kotlin.math.roundToInt

/**
 * 窗口宽度断点（以窗口宽度为准，不是设备物理尺寸）。
 *
 * - Compact：< 600dp（手机竖屏、分屏 1/3）——保持现有悬浮玻璃底栏与单列布局；
 * - Medium：600–839dp（小平板竖屏、折叠屏展开、分屏 1/2）——左侧 NavigationRail + 单列；
 * - Expanded：>= 840dp（平板横屏、自由窗口宽窗）——左侧 NavigationRail + 双栏页面。
 */
enum class WindowWidthClass { Compact, Medium, Expanded }

enum class HingeOrientation { Vertical, Horizontal }

/**
 * 折叠屏铰链/弯折区域（dp，坐标系默认是窗口坐标；进入 MainAppShell 内容区后改为内容坐标）。
 *
 * 只有 separating 的 [FoldingFeature] 才视为需要避让的铰链；普通折叠屏完全展开（FLAT）
 * 或设备没有折叠特性时保持 [None]，所有布局表现与平板一致。
 */
@Immutable
data class WindowHinge(
    val orientation: HingeOrientation? = null,
    val startDp: Int = 0,
    val endDp: Int = 0,
    val separating: Boolean = false,
) {
    val isPresent: Boolean get() = separating && orientation != null && endDp > startDp
    val isVertical: Boolean get() = isPresent && orientation == HingeOrientation.Vertical
    val isHorizontal: Boolean get() = isPresent && orientation == HingeOrientation.Horizontal
    val widthDp: Int get() = (endDp - startDp).coerceAtLeast(0)
    val heightDp: Int get() = widthDp
    val centerDp: Int get() = (startDp + endDp) / 2

    companion object {
        val None = WindowHinge()
    }
}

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
    /** 折叠屏铰链；默认 [WindowHinge.None]。在 Rail 内容区内会换算成内容坐标。 */
    val hinge: WindowHinge = WindowHinge.None,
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
internal const val TWO_PANE_MIN_RIGHT_WIDTH_DP = 320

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
 * 独立 Activity（例如扫码页）没有 MainActivity 的 WindowSizeClass 时，用 Configuration 推导。
 * MainScreen 仍以 calculateWindowSizeClass 为准；Preview / 测试宿主默认拿到 Compact。
 */
@Composable
fun rememberAppWindowLayoutFromConfiguration(): AppWindowLayout {
    val configuration = LocalConfiguration.current
    return remember(configuration.screenWidthDp, configuration.screenHeightDp) {
        appWindowLayout(configuration.screenWidthDp, configuration.screenHeightDp)
    }
}

/** 把像素坐标的折叠特征换算成 dp 窗口坐标；非 separating / 尺寸非法时回退 [WindowHinge.None]。 */
internal fun windowHingeFromPixels(
    orientation: HingeOrientation?,
    startPx: Int,
    endPx: Int,
    density: Float,
    separating: Boolean,
    widthDp: Int,
    heightDp: Int,
): WindowHinge {
    if (orientation == null || !separating || density <= 0f) return WindowHinge.None
    return windowHingeFor(
        orientation = orientation,
        startDp = (startPx / density).roundToInt(),
        endDp = (endPx / density).roundToInt(),
        separating = true,
        widthDp = widthDp,
        heightDp = heightDp,
    )
}

internal fun windowHingeFor(
    orientation: HingeOrientation?,
    startDp: Int,
    endDp: Int,
    separating: Boolean,
    widthDp: Int,
    heightDp: Int,
): WindowHinge {
    if (orientation == null || !separating) return WindowHinge.None
    val limit = if (orientation == HingeOrientation.Vertical) widthDp else heightDp
    val start = startDp.coerceIn(0, limit)
    val end = endDp.coerceIn(0, limit)
    if (end <= start) return WindowHinge.None
    return WindowHinge(orientation = orientation, startDp = start, endDp = end, separating = true)
}

/**
 * 把窗口坐标的铰链换算到 Rail 右侧的内容区坐标；同时把 widthDp 更新为内容区宽度，
 * 供双栏页面判断铰链右侧是否仍有足够空间（不改变断点/双栏判定）。
 */
internal fun AppWindowLayout.relativeToContent(startDp: Int): AppWindowLayout {
    if (startDp <= 0 || !hinge.isVertical) return this
    val contentWidth = (widthDp - startDp).coerceAtLeast(0)
    val shifted = hinge.shiftVerticalHinge(-startDp, contentWidth)
    return copy(widthDp = contentWidth, hinge = shifted)
}

private fun WindowHinge.shiftVerticalHinge(offsetDp: Int, maxWidthDp: Int): WindowHinge {
    if (!isVertical) return this
    val start = (startDp + offsetDp).coerceIn(0, maxWidthDp)
    val end = (endDp + offsetDp).coerceIn(0, maxWidthDp)
    if (end <= start) return WindowHinge.None
    return copy(startDp = start, endDp = end)
}

/**
 * 双栏页面在垂直铰链下的左栏宽度与分隔线前额外间距。
 *
 * - 没有铰链 / 非 Expanded / 水平铰链：原样返回 preferredLeftWidth，无额外间距；
 * - 垂直铰链落在内容区且右侧仍有 >= [minRightWidth]：把左栏收/放到铰链左缘，
 *   再在分隔线前补足到铰链右缘所需间距，让右栏从铰链右侧开始；
 * - 铰链离左缘太近或右侧空间不足：放弃避让，保持原有双栏。
 *
 * Row 自身的 horizontalArrangement.spacedBy(spacing) 会吃掉一部分间距，因此额外
 * Spacer 的宽度已扣除一节 spacing；调用方把 Spacer 放在左栏与 VerticalDivider 之间。
 */
@Immutable
data class TwoPaneHingeSpec(
    val leftWidth: Dp,
    val spacerBeforeDivider: Dp,
    val addSpacer: Boolean,
)

internal fun twoPaneHingeSpec(
    layout: AppWindowLayout,
    preferredLeftWidth: Dp,
    minLeftWidth: Dp = 220.dp,
    maxLeftWidth: Dp = 420.dp,
    rowStartInset: Dp = 12.dp,
    spacing: Dp = 12.dp,
    dividerWidth: Dp = 1.dp,
    minRightWidth: Dp = TWO_PANE_MIN_RIGHT_WIDTH_DP.dp,
): TwoPaneHingeSpec {
    val hinge = layout.hinge
    if (!layout.twoPane || !hinge.isVertical || maxLeftWidth < minLeftWidth) {
        return TwoPaneHingeSpec(preferredLeftWidth, 0.dp, false)
    }
    if (layout.widthDp - hinge.endDp < minRightWidth.value) {
        return TwoPaneHingeSpec(preferredLeftWidth, 0.dp, false)
    }
    val availableEnd = hinge.startDp - rowStartInset.value
    if (availableEnd < minLeftWidth.value) {
        return TwoPaneHingeSpec(preferredLeftWidth, 0.dp, false)
    }
    // 让左栏尽量止于铰链左缘；铰链落在左栏原本范围内则收窄，落在其右侧则撑满（不超过 max）。
    val leftWidth = availableEnd.coerceIn(minLeftWidth.value, maxLeftWidth.value).dp
    val baseGap = spacing * 2 + dividerWidth
    val rightStart = rowStartInset.value + leftWidth.value + baseGap.value
    val desiredGap = hinge.endDp - rightStart
    if (desiredGap <= 0f) {
        return TwoPaneHingeSpec(leftWidth, 0.dp, false)
    }
    val spacer = (desiredGap - spacing.value).coerceAtLeast(0f).dp
    return TwoPaneHingeSpec(leftWidth, spacer, true)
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
    hinge: WindowHinge = WindowHinge.None,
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
        hinge = hinge,
    )
}
