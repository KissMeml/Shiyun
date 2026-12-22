// MiuiX-backed compatibility layer for structural / container components.
// Pages keep their existing Material-style call sites while rendering with MiuiX primitives,
// MiuiX colors and MiuiX typography.
@file:Suppress("DEPRECATION", "UNUSED_PARAMETER")

package com.yunget.app.ui.miuix

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.defaultMinSize
import androidx.compose.foundation.layout.displayCutout
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBars
import androidx.compose.foundation.layout.systemBars
import androidx.compose.foundation.layout.union
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.ButtonColors as M3ButtonColors
import androidx.compose.material3.ButtonDefaults as M3ButtonDefaults
import androidx.compose.material3.CardColors as M3CardColors
import androidx.compose.material3.CardDefaults as M3CardDefaults
import androidx.compose.material3.CardElevation as M3CardElevation
import androidx.compose.material3.LocalContentColor as M3LocalContentColor
import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.takeOrElse
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.input.VisualTransformation
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.yunget.app.ui.i18n.ShiyunI18n
import top.yukonga.miuix.kmp.basic.Badge as MiuBadge
import top.yukonga.miuix.kmp.basic.NavigationBar as MiuNavigationBar
import top.yukonga.miuix.kmp.basic.BadgedBox as MiuBadgedBox
import top.yukonga.miuix.kmp.basic.Button as MiuButton
import top.yukonga.miuix.kmp.basic.ButtonColors as MiuButtonColors
import top.yukonga.miuix.kmp.basic.FloatingActionButton as MiuFloatingActionButton
import top.yukonga.miuix.kmp.basic.MiuixScrollBehavior
import top.yukonga.miuix.kmp.basic.PullToRefresh as MiuPullToRefresh
import top.yukonga.miuix.kmp.basic.Scaffold as MiuScaffold
import top.yukonga.miuix.kmp.basic.ScrollBehavior as MiuScrollBehavior
import top.yukonga.miuix.kmp.basic.Slider as MiuSlider
import top.yukonga.miuix.kmp.basic.SnackbarDuration as MiuSnackbarDuration
import top.yukonga.miuix.kmp.basic.SnackbarHost as MiuSnackbarHost
import top.yukonga.miuix.kmp.basic.SnackbarHostState as MiuSnackbarHostState
import top.yukonga.miuix.kmp.basic.SnackbarResult as MiuSnackbarResult
import top.yukonga.miuix.kmp.basic.Surface as MiuSurface
import top.yukonga.miuix.kmp.basic.TopAppBarState as MiuTopAppBarState
import top.yukonga.miuix.kmp.basic.rememberTopAppBarState as miuRememberTopAppBarState
import top.yukonga.miuix.kmp.theme.LocalContentColor as MiuixLocalContentColor
import top.yukonga.miuix.kmp.theme.MiuixTheme

// ---------------------------------------------------------------------------
// Top app bar & scroll behaviour
// ---------------------------------------------------------------------------

typealias TopAppBarScrollBehavior = MiuScrollBehavior
typealias TopAppBarState = MiuTopAppBarState

@Composable
fun rememberTopAppBarState(): TopAppBarState = miuRememberTopAppBarState()

@Immutable
data class TopAppBarColors(
    val containerColor: Color,
    val scrolledContainerColor: Color,
)

object TopAppBarDefaults {
    @Composable
    fun topAppBarColors(
        containerColor: Color = MaterialTheme.colorScheme.background,
        scrolledContainerColor: Color = containerColor,
    ): TopAppBarColors = TopAppBarColors(containerColor, scrolledContainerColor)

    @Composable
    fun pinnedScrollBehavior(state: TopAppBarState = rememberTopAppBarState()): TopAppBarScrollBehavior =
        MiuixScrollBehavior(state = state)

    @Composable
    fun exitUntilCollapsedScrollBehavior(state: TopAppBarState = rememberTopAppBarState()): TopAppBarScrollBehavior =
        MiuixScrollBehavior(state = state)
}

@Composable
private fun MiuixTopBar(
    title: @Composable () -> Unit,
    modifier: Modifier,
    navigationIcon: @Composable () -> Unit,
    actions: @Composable RowScope.() -> Unit,
    scrollBehavior: TopAppBarScrollBehavior?,
    colors: TopAppBarColors,
    windowInsets: WindowInsets,
) {
    val barColor = colors.containerColor.takeOrElse { MiuixTheme.colorScheme.surface }
    SideEffect {
        scrollBehavior?.state?.let { state ->
            if (state.heightOffsetLimit != 0f) state.heightOffsetLimit = 0f
            if (state.heightOffset != 0f) state.heightOffset = 0f
        }
    }
    MiuSurface(
        modifier = modifier.fillMaxWidth(),
        color = barColor,
        contentColor = MiuixTheme.colorScheme.onSurface,
    ) {
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .windowInsetsPadding(windowInsets),
        ) {
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(52.dp),
            ) {
                Box(
                    modifier = Modifier
                        .align(Alignment.CenterStart)
                        .padding(start = 4.dp),
                    contentAlignment = Alignment.Center,
                ) { navigationIcon() }
                Box(
                    modifier = Modifier
                        .align(Alignment.Center)
                        .padding(horizontal = 60.dp),
                    contentAlignment = Alignment.Center,
                ) {
                    CompositionLocalProvider(LocalMiuixTextStyle provides MiuixTheme.textStyles.title3) {
                        title()
                    }
                }
                Row(
                    modifier = Modifier
                        .align(Alignment.CenterEnd)
                        .padding(end = 4.dp),
                    horizontalArrangement = Arrangement.End,
                    verticalAlignment = Alignment.CenterVertically,
                    content = actions,
                )
            }
        }
    }
}

@Composable
fun TopAppBar(
    title: @Composable () -> Unit,
    modifier: Modifier = Modifier,
    navigationIcon: @Composable () -> Unit = {},
    actions: @Composable RowScope.() -> Unit = {},
    scrollBehavior: TopAppBarScrollBehavior? = null,
    colors: TopAppBarColors = TopAppBarDefaults.topAppBarColors(),
    windowInsets: WindowInsets = WindowInsets.statusBars,
) = MiuixTopBar(title, modifier, navigationIcon, actions, scrollBehavior, colors, windowInsets)

@Composable
fun LargeTopAppBar(
    title: @Composable () -> Unit,
    modifier: Modifier = Modifier,
    navigationIcon: @Composable () -> Unit = {},
    actions: @Composable RowScope.() -> Unit = {},
    scrollBehavior: TopAppBarScrollBehavior? = null,
    colors: TopAppBarColors = TopAppBarDefaults.topAppBarColors(),
    windowInsets: WindowInsets = WindowInsets.statusBars,
) = MiuixTopBar(title, modifier, navigationIcon, actions, scrollBehavior, colors, windowInsets)

// ---------------------------------------------------------------------------
// Scaffold
// ---------------------------------------------------------------------------

@Composable
fun Scaffold(
    modifier: Modifier = Modifier,
    topBar: @Composable () -> Unit = {},
    bottomBar: @Composable () -> Unit = {},
    snackbarHost: @Composable () -> Unit = {},
    floatingActionButton: @Composable () -> Unit = {},
    floatingActionButtonPosition: Any? = null,
    containerColor: Color = MaterialTheme.colorScheme.background,
    contentColor: Color = MaterialTheme.colorScheme.onBackground,
    contentWindowInsets: WindowInsets = WindowInsets.systemBars.union(WindowInsets.displayCutout),
    content: @Composable (PaddingValues) -> Unit,
) {
    MiuScaffold(
        modifier = modifier,
        topBar = topBar,
        bottomBar = bottomBar,
        snackbarHost = snackbarHost,
        floatingActionButton = floatingActionButton,
        containerColor = containerColor,
        contentWindowInsets = contentWindowInsets,
        content = content,
    )
}

// ---------------------------------------------------------------------------
// Snackbar
// ---------------------------------------------------------------------------

enum class SnackbarDuration { Short, Long, Indefinite }

enum class SnackbarResult { Dismissed, ActionPerformed }

@Stable
class SnackbarHostState {
    internal val miu = MiuSnackbarHostState()

    suspend fun showSnackbar(
        message: String,
        actionLabel: String? = null,
        withDismissAction: Boolean = false,
        duration: SnackbarDuration = SnackbarDuration.Short,
    ): SnackbarResult {
        val miuDuration = when (duration) {
            SnackbarDuration.Short -> MiuSnackbarDuration.Short
            SnackbarDuration.Long -> MiuSnackbarDuration.Long
            SnackbarDuration.Indefinite -> MiuSnackbarDuration.Indefinite
        }
        val result = miu.showSnackbar(
            message = message,
            actionLabel = actionLabel,
            withDismissAction = withDismissAction,
            duration = miuDuration,
        )
        return if (result == MiuSnackbarResult.ActionPerformed) {
            SnackbarResult.ActionPerformed
        } else {
            SnackbarResult.Dismissed
        }
    }
}

@Composable
fun SnackbarHost(
    hostState: SnackbarHostState,
    modifier: Modifier = Modifier,
    canSwipeToDismiss: Boolean = true,
) {
    // MiuiX SnackbarHost 内部使用 LazyColumn；放进 Dialog 的 verticalScroll 文案区时会被测成
    // 无限最大高度而崩溃。给宿主一个有界高度，既保留手势/动画又避免无限约束。
    MiuSnackbarHost(
        state = hostState.miu,
        modifier = modifier.heightIn(max = 240.dp),
        canSwipeToDismiss = canSwipeToDismiss,
    )
}

// ---------------------------------------------------------------------------
// Card / Button / FAB defaults
// ---------------------------------------------------------------------------

object CardDefaults {
    val shape: Shape get() = RoundedCornerShape(16.dp)

    @Composable
    fun cardColors(
        containerColor: Color = MiuixTheme.colorScheme.surfaceContainer,
        contentColor: Color = MiuixTheme.colorScheme.onSurfaceContainer,
        disabledContainerColor: Color = containerColor,
        disabledContentColor: Color = contentColor,
    ): M3CardColors = M3CardDefaults.cardColors(
        containerColor = containerColor,
        contentColor = contentColor,
        disabledContainerColor = disabledContainerColor,
        disabledContentColor = disabledContentColor,
    )

    @Composable
    fun cardElevation(
        defaultElevation: Dp = 0.dp,
        pressedElevation: Dp = 0.dp,
        focusedElevation: Dp = 0.dp,
        hoveredElevation: Dp = 0.dp,
        draggedElevation: Dp = 0.dp,
        disabledElevation: Dp = 0.dp,
    ): M3CardElevation = M3CardDefaults.cardElevation()
}

object ButtonDefaults {
    val ContentPadding: PaddingValues get() = M3ButtonDefaults.ContentPadding
    val TextButtonContentPadding: PaddingValues get() = M3ButtonDefaults.TextButtonContentPadding
    val shape: Shape @Composable get() = M3ButtonDefaults.shape
    val textShape: Shape @Composable get() = M3ButtonDefaults.textShape
    val outlinedShape: Shape @Composable get() = M3ButtonDefaults.outlinedShape
    val filledTonalShape: Shape @Composable get() = M3ButtonDefaults.filledTonalShape

    @Composable
    fun buttonColors(
        containerColor: Color = MaterialTheme.colorScheme.primary,
        contentColor: Color = MaterialTheme.colorScheme.onPrimary,
        disabledContainerColor: Color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.12f),
        disabledContentColor: Color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.38f),
        color: Color? = null,
    ): M3ButtonColors = M3ButtonColors(
        containerColor = color ?: containerColor,
        contentColor = contentColor,
        disabledContainerColor = disabledContainerColor,
        disabledContentColor = disabledContentColor,
    )

    @Composable
    fun textButtonColors(
        contentColor: Color = MaterialTheme.colorScheme.primary,
        containerColor: Color = Color.Transparent,
        disabledContentColor: Color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.38f),
        disabledContainerColor: Color = Color.Transparent,
    ): M3ButtonColors = M3ButtonColors(
        containerColor = containerColor,
        contentColor = contentColor,
        disabledContainerColor = disabledContainerColor,
        disabledContentColor = disabledContentColor,
    )

    @Composable
    fun filledTonalButtonColors(
        containerColor: Color = MaterialTheme.colorScheme.secondaryContainer,
        contentColor: Color = MaterialTheme.colorScheme.onSecondaryContainer,
        disabledContainerColor: Color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.12f),
        disabledContentColor: Color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.38f),
    ): M3ButtonColors = M3ButtonColors(
        containerColor = containerColor,
        contentColor = contentColor,
        disabledContainerColor = disabledContainerColor,
        disabledContentColor = disabledContentColor,
    )

    @Composable
    fun outlinedButtonColors(
        contentColor: Color = MaterialTheme.colorScheme.primary,
        containerColor: Color = Color.Transparent,
        disabledContentColor: Color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.38f),
        disabledContainerColor: Color = Color.Transparent,
    ): M3ButtonColors = M3ButtonColors(
        containerColor = containerColor,
        contentColor = contentColor,
        disabledContainerColor = disabledContainerColor,
        disabledContentColor = disabledContentColor,
    )

    @Composable
    fun buttonElevation(
        defaultElevation: Dp = 1.dp,
        pressedElevation: Dp = 1.dp,
        focusedElevation: Dp = 1.dp,
        hoveredElevation: Dp = 2.dp,
        disabledElevation: Dp = 0.dp,
    ): Any? = null

    @Composable
    fun filledTonalButtonElevation(
        defaultElevation: Dp = 0.dp,
        pressedElevation: Dp = 0.dp,
        focusedElevation: Dp = 0.dp,
        hoveredElevation: Dp = 0.dp,
        disabledElevation: Dp = 0.dp,
    ): Any? = null

    @Composable
    fun outlinedButtonBorder(enabled: Boolean = true): BorderStroke? = null
}

object FloatingActionButtonDefaults {
    fun elevation(
        defaultElevation: Dp = 4.dp,
        pressedElevation: Dp = 6.dp,
        focusedElevation: Dp = 6.dp,
        hoveredElevation: Dp = 8.dp,
        disabledElevation: Dp = 0.dp,
    ): Dp = defaultElevation
}

@Composable
fun FloatingActionButton(
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    shape: Shape = CircleShape,
    containerColor: Color = MaterialTheme.colorScheme.primaryContainer,
    contentColor: Color = MaterialTheme.colorScheme.onPrimaryContainer,
    elevation: Any? = null,
    content: @Composable () -> Unit,
) {
    Surface(
        onClick = onClick,
        modifier = modifier,
        shape = shape,
        color = containerColor,
        contentColor = contentColor,
        shadowElevation = (elevation as? Dp) ?: 4.dp,
    ) {
        Box(
            modifier = Modifier.defaultMinSize(minWidth = 56.dp, minHeight = 56.dp),
            contentAlignment = Alignment.Center,
        ) { content() }
    }
}

@Composable
fun ExtendedFloatingActionButton(
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    shape: Shape = RoundedCornerShape(16.dp),
    containerColor: Color = MaterialTheme.colorScheme.primaryContainer,
    contentColor: Color = MaterialTheme.colorScheme.onPrimaryContainer,
    elevation: Any? = null,
    icon: @Composable () -> Unit = {},
    text: @Composable () -> Unit = {},
) {
    Surface(
        onClick = onClick,
        modifier = modifier,
        shape = shape,
        color = containerColor,
        contentColor = contentColor,
        shadowElevation = (elevation as? Dp) ?: 3.dp,
    ) {
        Row(
            modifier = Modifier
                .heightIn(min = 48.dp)
                .padding(horizontal = 16.dp, vertical = 12.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            icon()
            text()
        }
    }
}

@Composable
fun SmallFloatingActionButton(
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    shape: Shape = CircleShape,
    containerColor: Color = MaterialTheme.colorScheme.secondaryContainer,
    contentColor: Color = MaterialTheme.colorScheme.onSecondaryContainer,
    elevation: Any? = null,
    content: @Composable () -> Unit,
) {
    Surface(
        onClick = onClick,
        modifier = modifier,
        shape = shape,
        color = containerColor,
        contentColor = contentColor,
        shadowElevation = (elevation as? Dp) ?: 4.dp,
    ) {
        Box(
            modifier = Modifier.size(40.dp),
            contentAlignment = Alignment.Center,
        ) { content() }
    }
}

// ---------------------------------------------------------------------------
// Chips / toggle button / segmented button
// ---------------------------------------------------------------------------

@Immutable
data class FilterChipColors(
    val containerColor: Color,
    val selectedContainerColor: Color,
    val labelColor: Color,
    val selectedLabelColor: Color,
)

object FilterChipDefaults {
    @Composable
    fun filterChipColors(
        containerColor: Color = MiuixTheme.colorScheme.secondaryContainer,
        selectedContainerColor: Color = MaterialTheme.colorScheme.primary,
        labelColor: Color = MiuixTheme.colorScheme.onSurfaceContainer,
        selectedLabelColor: Color = MaterialTheme.colorScheme.onPrimary,
        disabledContainerColor: Color = containerColor,
        disabledSelectedContainerColor: Color = selectedContainerColor,
        disabledLabelColor: Color = labelColor,
        disabledSelectedLabelColor: Color = selectedLabelColor,
    ): FilterChipColors = FilterChipColors(
        containerColor = containerColor,
        selectedContainerColor = selectedContainerColor,
        labelColor = labelColor,
        selectedLabelColor = selectedLabelColor,
    )
}

@Composable
fun FilterChip(
    selected: Boolean,
    onClick: () -> Unit,
    label: @Composable () -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    leadingIcon: @Composable (() -> Unit)? = null,
    trailingIcon: @Composable (() -> Unit)? = null,
    colors: FilterChipColors = FilterChipDefaults.filterChipColors(),
) {
    val bg = if (selected) colors.selectedContainerColor else colors.containerColor
    val fg = if (selected) colors.selectedLabelColor else colors.labelColor
    Surface(
        onClick = onClick,
        modifier = modifier,
        enabled = enabled,
        shape = RoundedCornerShape(50),
        color = bg,
        contentColor = fg,
        border = if (selected) null else BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
    ) {
        CompositionLocalProvider(
            M3LocalContentColor provides fg,
            MiuixLocalContentColor provides fg,
        ) {
            Row(
                modifier = Modifier.padding(horizontal = 12.dp, vertical = 8.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(6.dp),
            ) {
                leadingIcon?.invoke()
                label()
                trailingIcon?.invoke()
            }
        }
    }
}

@Composable
fun AssistChip(
    onClick: () -> Unit,
    label: @Composable () -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    leadingIcon: @Composable (() -> Unit)? = null,
    trailingIcon: @Composable (() -> Unit)? = null,
) {
    val fg = MiuixTheme.colorScheme.onSurfaceContainer
    Surface(
        onClick = onClick,
        modifier = modifier,
        enabled = enabled,
        shape = RoundedCornerShape(50),
        color = MiuixTheme.colorScheme.secondaryContainer,
        contentColor = fg,
    ) {
        CompositionLocalProvider(
            M3LocalContentColor provides fg,
            MiuixLocalContentColor provides fg,
        ) {
            Row(
                modifier = Modifier.padding(horizontal = 12.dp, vertical = 8.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(6.dp),
            ) {
                leadingIcon?.invoke()
                label()
                trailingIcon?.invoke()
            }
        }
    }
}

@Composable
fun ToggleButton(
    checked: Boolean,
    onCheckedChange: (Boolean) -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    shapes: Any? = null,
    colors: Any? = null,
    icon: @Composable (() -> Unit)? = null,
    content: @Composable RowScope.() -> Unit,
) {
    val bg = if (checked) MiuixTheme.colorScheme.primary else MiuixTheme.colorScheme.secondaryContainer
    val fg = if (checked) MiuixTheme.colorScheme.onPrimary else MiuixTheme.colorScheme.onSecondaryContainer
    MiuButton(
        onClick = { onCheckedChange(!checked) },
        modifier = modifier,
        enabled = enabled,
        cornerRadius = 14.dp,
        insideMargin = PaddingValues(horizontal = 14.dp, vertical = 10.dp),
        colors = MiuButtonColors(
            color = bg,
            disabledColor = MiuixTheme.colorScheme.secondaryContainer,
            contentColor = fg,
            disabledContentColor = MiuixTheme.colorScheme.disabledOnSecondaryVariant,
        ),
    ) {
        icon?.invoke()
        content()
    }
}

object ButtonGroupDefaults {
    val connectedLeadingButtonShape: Shape = RoundedCornerShape(topStart = 14.dp, bottomStart = 14.dp)
    val connectedTrailingButtonShape: Shape = RoundedCornerShape(topEnd = 14.dp, bottomEnd = 14.dp)

    @Composable
    fun connectedLeadingButtonShapes(checkedShape: Shape = connectedLeadingButtonShape): Any? = checkedShape

    @Composable
    fun connectedTrailingButtonShapes(checkedShape: Shape = connectedTrailingButtonShape): Any? = checkedShape
}

@Composable
fun ButtonGroup(
    modifier: Modifier = Modifier,
    content: @Composable RowScope.() -> Unit,
) {
    Row(
        modifier = modifier,
        horizontalArrangement = Arrangement.spacedBy(2.dp),
        verticalAlignment = Alignment.CenterVertically,
        content = content,
    )
}

@Immutable
data class SegmentedButtonColors(
    val activeContainerColor: Color,
    val inactiveContainerColor: Color,
    val activeContentColor: Color,
    val inactiveContentColor: Color,
)

object SegmentedButtonDefaults {
    fun itemShape(index: Int, count: Int, baseShape: Shape = RoundedCornerShape(16.dp)): Shape = baseShape

    @Composable
    fun colors(
        activeContainerColor: Color = MaterialTheme.colorScheme.primary,
        inactiveContainerColor: Color = MaterialTheme.colorScheme.surfaceContainerHigh,
        activeContentColor: Color = MaterialTheme.colorScheme.onPrimary,
        inactiveContentColor: Color = MaterialTheme.colorScheme.onSurfaceVariant,
        activeBorderColor: Color = MaterialTheme.colorScheme.outlineVariant,
        inactiveBorderColor: Color = MaterialTheme.colorScheme.outlineVariant,
        disabledActiveContainerColor: Color = activeContainerColor,
        disabledInactiveContainerColor: Color = inactiveContainerColor,
        disabledActiveContentColor: Color = activeContentColor,
        disabledInactiveContentColor: Color = inactiveContentColor,
        disabledActiveBorderColor: Color = activeBorderColor,
        disabledInactiveBorderColor: Color = inactiveBorderColor,
    ): SegmentedButtonColors = SegmentedButtonColors(
        activeContainerColor = activeContainerColor,
        inactiveContainerColor = inactiveContainerColor,
        activeContentColor = activeContentColor,
        inactiveContentColor = inactiveContentColor,
    )
}

@Composable
fun SingleChoiceSegmentedButtonRow(
    modifier: Modifier = Modifier,
    content: @Composable RowScope.() -> Unit,
) {
    Row(
        modifier = modifier,
        horizontalArrangement = Arrangement.spacedBy(4.dp),
        verticalAlignment = Alignment.CenterVertically,
        content = content,
    )
}

@Composable
fun SegmentedButton(
    selected: Boolean,
    onClick: () -> Unit,
    shape: Shape = RoundedCornerShape(16.dp),
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    icon: @Composable () -> Unit = {},
    colors: SegmentedButtonColors = SegmentedButtonDefaults.colors(),
    content: @Composable RowScope.() -> Unit,
) {
    val bg = if (selected) colors.activeContainerColor else colors.inactiveContainerColor
    val fg = if (selected) colors.activeContentColor else colors.inactiveContentColor
    Surface(
        onClick = onClick,
        modifier = modifier,
        enabled = enabled,
        shape = shape,
        color = bg,
        contentColor = fg,
    ) {
        Row(
            modifier = Modifier.padding(horizontal = 12.dp, vertical = 10.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            icon()
            content()
        }
    }
}

// ---------------------------------------------------------------------------
// Tabs
// ---------------------------------------------------------------------------

@Composable
fun PrimaryTabRow(
    selectedTabIndex: Int,
    modifier: Modifier = Modifier,
    content: @Composable RowScope.() -> Unit,
) {
    Row(
        modifier = modifier
            .fillMaxWidth()
            .padding(horizontal = 16.dp, vertical = 6.dp),
        horizontalArrangement = Arrangement.spacedBy(4.dp),
        verticalAlignment = Alignment.CenterVertically,
        content = content,
    )
}

@Composable
fun RowScope.Tab(
    selected: Boolean,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    text: @Composable (() -> Unit)? = null,
    icon: @Composable (() -> Unit)? = null,
) {
    val bg = if (selected) MaterialTheme.colorScheme.primary else Color.Transparent
    val fg = if (selected) MaterialTheme.colorScheme.onPrimary else MiuixTheme.colorScheme.onBackgroundVariant
    Surface(
        onClick = onClick,
        modifier = modifier.weight(1f),
        enabled = enabled,
        shape = RoundedCornerShape(12.dp),
        color = bg,
        contentColor = fg,
        border = if (selected) null else BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.6f)),
    ) {
        Box(
            modifier = Modifier
                .heightIn(min = 42.dp)
                .padding(horizontal = 12.dp),
            contentAlignment = Alignment.Center,
        ) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(6.dp),
            ) {
                icon?.invoke()
                text?.invoke()
            }
        }
    }
}

// ---------------------------------------------------------------------------
// Slider
// ---------------------------------------------------------------------------

@Composable
fun Slider(
    value: Float,
    onValueChange: (Float) -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    valueRange: ClosedFloatingPointRange<Float> = 0f..1f,
    steps: Int = 0,
    onValueChangeFinished: (() -> Unit)? = null,
) {
    MiuSlider(
        value = value,
        onValueChange = onValueChange,
        modifier = modifier,
        enabled = enabled,
        valueRange = valueRange,
        steps = steps,
        onValueChangeFinished = onValueChangeFinished,
    )
}

// ---------------------------------------------------------------------------
// TextField / ListItem / Progress / PullToRefresh / Badge
// ---------------------------------------------------------------------------

object TextFieldDefaults {
    @Composable
    fun colors(
        focusedContainerColor: Color = Color.Transparent,
        unfocusedContainerColor: Color = Color.Transparent,
        disabledContainerColor: Color = Color.Transparent,
        errorContainerColor: Color = Color.Transparent,
        focusedIndicatorColor: Color = Color.Transparent,
        unfocusedIndicatorColor: Color = Color.Transparent,
        disabledIndicatorColor: Color = Color.Transparent,
        errorIndicatorColor: Color = Color.Transparent,
        cursorColor: Color = MaterialTheme.colorScheme.primary,
        errorCursorColor: Color = MaterialTheme.colorScheme.error,
        errorSupportingTextColor: Color = MaterialTheme.colorScheme.error,
        supportingTextColor: Color = MiuixTheme.colorScheme.onSurfaceVariantSummary,
    ): Any? = null
}

@Composable
fun TextField(
    value: String,
    onValueChange: (String) -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    readOnly: Boolean = false,
    textStyle: TextStyle = LocalMiuixTextStyle.current ?: MiuixTheme.textStyles.main,
    label: @Composable (() -> Unit)? = null,
    placeholder: @Composable (() -> Unit)? = null,
    leadingIcon: @Composable (() -> Unit)? = null,
    trailingIcon: @Composable (() -> Unit)? = null,
    prefix: @Composable (() -> Unit)? = null,
    suffix: @Composable (() -> Unit)? = null,
    supportingText: @Composable (() -> Unit)? = null,
    isError: Boolean = false,
    visualTransformation: VisualTransformation = VisualTransformation.None,
    keyboardOptions: KeyboardOptions = KeyboardOptions.Default,
    keyboardActions: KeyboardActions = KeyboardActions.Default,
    singleLine: Boolean = false,
    maxLines: Int = if (singleLine) 1 else Int.MAX_VALUE,
    minLines: Int = 1,
    colors: Any? = null,
    interactionSource: MutableInteractionSource? = null,
    shape: Shape = RoundedCornerShape(16.dp),
) {
    OutlinedTextField(
        value = value,
        onValueChange = onValueChange,
        modifier = modifier,
        enabled = enabled,
        readOnly = readOnly,
        textStyle = textStyle,
        label = label,
        placeholder = placeholder,
        leadingIcon = leadingIcon,
        trailingIcon = trailingIcon,
        prefix = prefix,
        suffix = suffix,
        supportingText = supportingText,
        isError = isError,
        visualTransformation = visualTransformation,
        keyboardOptions = keyboardOptions,
        keyboardActions = keyboardActions,
        singleLine = singleLine,
        maxLines = maxLines,
        minLines = minLines,
        interactionSource = interactionSource,
        shape = shape,
    )
}

object ListItemDefaults {
    @Composable
    fun colors(
        containerColor: Color = Color.Transparent,
        headlineColor: Color = Color.Unspecified,
        supportingColor: Color = Color.Unspecified,
        overlineColor: Color = Color.Unspecified,
        leadingIconColor: Color = Color.Unspecified,
        trailingIconColor: Color = Color.Unspecified,
    ): Any? = null
}

@Composable
fun ListItem(
    headlineContent: @Composable () -> Unit,
    modifier: Modifier = Modifier,
    overlineContent: @Composable (() -> Unit)? = null,
    supportingContent: @Composable (() -> Unit)? = null,
    leadingContent: @Composable (() -> Unit)? = null,
    trailingContent: @Composable (() -> Unit)? = null,
    colors: Any? = null,
    tonalElevation: Dp = 0.dp,
    shadowElevation: Dp = 0.dp,
) {
    Row(
        modifier = modifier,
        verticalAlignment = Alignment.CenterVertically,
    ) {
        leadingContent?.invoke()
        Column(modifier = Modifier.weight(1f)) {
            overlineContent?.invoke()
            headlineContent()
            supportingContent?.invoke()
        }
        trailingContent?.invoke()
    }
}

@Composable
fun LoadingIndicator(
    modifier: Modifier = Modifier,
    color: Color = MaterialTheme.colorScheme.primary,
) {
    CircularProgressIndicator(
        modifier = modifier,
        color = color,
        trackColor = Color.Transparent,
    )
}

@Composable
fun LinearWavyProgressIndicator(
    progress: () -> Float,
    modifier: Modifier = Modifier,
    color: Color = MaterialTheme.colorScheme.primary,
    trackColor: Color = MaterialTheme.colorScheme.surfaceVariant,
    amplitude: () -> Float = { 1f },
    wavelength: Dp = 24.dp,
    waveSpeed: Dp = 24.dp,
    stroke: Any? = null,
    gapSize: Dp = 0.dp,
    stopIndicator: Any? = null,
) {
    LinearProgressIndicator(
        progress = progress,
        modifier = modifier,
        color = color,
        trackColor = trackColor,
    )
}

@Composable
fun LinearWavyProgressIndicator(
    modifier: Modifier = Modifier,
    color: Color = MaterialTheme.colorScheme.primary,
    trackColor: Color = MaterialTheme.colorScheme.surfaceVariant,
    amplitude: () -> Float = { 1f },
    wavelength: Dp = 24.dp,
    waveSpeed: Dp = 24.dp,
    stroke: Any? = null,
    gapSize: Dp = 0.dp,
    stopIndicator: Any? = null,
) {
    LinearProgressIndicator(
        modifier = modifier,
        color = color,
        trackColor = trackColor,
    )
}

@Composable
fun BadgedBox(
    badge: @Composable BoxScope.() -> Unit,
    modifier: Modifier = Modifier,
    content: @Composable BoxScope.() -> Unit,
) {
    MiuBadgedBox(badge = badge, modifier = modifier, content = content)
}

@Composable
fun Badge(
    modifier: Modifier = Modifier,
    containerColor: Color = MaterialTheme.colorScheme.error,
    contentColor: Color = MaterialTheme.colorScheme.onError,
    content: (@Composable RowScope.() -> Unit)? = null,
) {
    MiuBadge(
        modifier = modifier,
        containerColor = containerColor,
        contentColor = contentColor,
        content = content,
    )
}

@Composable
fun PullToRefreshBox(
    isRefreshing: Boolean,
    onRefresh: () -> Unit,
    modifier: Modifier = Modifier,
    state: Any? = null,
    contentAlignment: Alignment = Alignment.TopStart,
    indicator: @Composable BoxScope.() -> Unit = {},
    content: @Composable BoxScope.() -> Unit,
) {
    MiuPullToRefresh(
        isRefreshing = isRefreshing,
        onRefresh = onRefresh,
        modifier = modifier,
        color = MaterialTheme.colorScheme.primary,
        refreshTexts = listOf(
            ShiyunI18n.t("下拉刷新", "Pull to refresh"),
            ShiyunI18n.t("松开刷新", "Release to refresh"),
            ShiyunI18n.t("正在刷新…", "Refreshing…"),
            ShiyunI18n.t("刷新完成", "Refreshed"),
        ),
    ) {
        Box(
            modifier = Modifier.fillMaxSize(),
            contentAlignment = contentAlignment,
        ) {
            content()
        }
    }
}

@Composable
fun rememberPullToRefreshState(): Any = remember { Any() }


// ---------------------------------------------------------------------------
// Navigation bar (developer page etc.)
// ---------------------------------------------------------------------------

@Composable
fun NavigationBar(
    modifier: Modifier = Modifier,
    containerColor: Color = MaterialTheme.colorScheme.background,
    contentColor: Color = MaterialTheme.colorScheme.onBackground,
    tonalElevation: Dp = 0.dp,
    content: @Composable RowScope.() -> Unit,
) {
    MiuNavigationBar(
        modifier = modifier,
        color = containerColor,
        showDivider = false,
        defaultWindowInsetsPadding = true,
        content = content,
    )
}

@Composable
fun RowScope.NavigationBarItem(
    selected: Boolean,
    onClick: () -> Unit,
    icon: @Composable () -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    label: @Composable (() -> Unit)? = null,
    alwaysShowLabel: Boolean = true,
    colors: Any? = null,
) {
    val fg = if (selected) MiuixTheme.colorScheme.primary else MiuixTheme.colorScheme.onBackgroundVariant
    Column(
        modifier = modifier
            .weight(1f)
            .selectable(
                selected = selected,
                onClick = onClick,
                enabled = enabled,
                role = Role.Tab,
            )
            .padding(vertical = 6.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center,
    ) {
        CompositionLocalProvider(
            M3LocalContentColor provides fg,
            MiuixLocalContentColor provides fg,
        ) {
            Box(
                modifier = Modifier
                    .defaultMinSize(minWidth = 56.dp, minHeight = 30.dp)
                    .padding(horizontal = 10.dp, vertical = 4.dp),
                contentAlignment = Alignment.Center,
            ) { icon() }
            if (label != null && (alwaysShowLabel || selected)) {
                Spacer(Modifier.height(2.dp))
                label()
            }
        }
    }
}
