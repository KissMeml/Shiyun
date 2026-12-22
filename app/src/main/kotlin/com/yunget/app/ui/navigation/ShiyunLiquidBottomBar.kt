package com.yunget.app.ui.navigation

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.unit.dp
import top.yukonga.miuix.kmp.blur.Backdrop
import top.yukonga.miuix.kmp.glass.GlassNavigationBar
import top.yukonga.miuix.kmp.glass.GlassNavigationItem
import top.yukonga.miuix.kmp.icon.MiuixIcons
import top.yukonga.miuix.kmp.icon.symbol.AppSettings
import top.yukonga.miuix.kmp.icon.symbol.CloudFill
import top.yukonga.miuix.kmp.icon.symbol.Download
import top.yukonga.miuix.kmp.icon.symbol.Link
import top.yukonga.miuix.kmp.material.isRuntimeShaderSupported
import top.yukonga.miuix.kmp.symbol.toImageVector
import top.yukonga.miuix.kmp.theme.MiuixTheme

/**
 * KSU 同款底部导航：直接使用 MiuiX 0.9.5 的 [GlassNavigationBar]（KernelSU 默认的
 * `BottomBarMiuix` 实现）——纯玻璃胶囊 + 拖动指示器 + 实时 backdrop 模糊，
 * 不再使用自定义 FloatingBottomBar 近似实现。
 */
@Composable
internal fun ShiyunLiquidBottomBar(
    currentTab: MainTab,
    onTabSelected: (MainTab) -> Unit,
    backdrop: Backdrop,
    modifier: Modifier = Modifier,
) {
    val tabs = MainTab.entries
    val configuration = LocalConfiguration.current
    val items = remember(configuration) {
        tabs.map { tab ->
            val icon = when (tab) {
                MainTab.Resolve -> MiuixIcons.Symbol.Link.toImageVector()
                MainTab.Drive -> MiuixIcons.Symbol.CloudFill.toImageVector()
                MainTab.Download -> MiuixIcons.Symbol.Download.toImageVector()
                MainTab.Settings -> MiuixIcons.Symbol.AppSettings.toImageVector()
            }
            GlassNavigationItem(
                icon = icon,
                label = tab.title,
                contentDescription = tab.title,
            )
        }
    }
    val blurEnabled = isRuntimeShaderSupported()
    val primary = MiuixTheme.colorScheme.primary

    Box(
        modifier = modifier.fillMaxWidth(),
        contentAlignment = Alignment.BottomCenter,
    ) {
        GlassNavigationBar(
            items = items,
            selectedIndex = currentTab.ordinal,
            onSelect = { index -> onTabSelected(tabs[index]) },
            backdrop = backdrop.takeIf { blurEnabled },
            modifier = Modifier
                .padding(horizontal = 24.dp)
                .widthIn(max = 400.dp),
            selectedColor = primary,
            unselectedColor = MiuixTheme.colorScheme.onBackground,
            // 与 KSU 在动态取色下的 GlassNavigationBarDefaults 保持一致：极淡主题色指示器。
            indicatorColor = primary.copy(alpha = 0.06f),
            indicatorPressedColor = primary.copy(alpha = 0.16f),
        )
    }
}
