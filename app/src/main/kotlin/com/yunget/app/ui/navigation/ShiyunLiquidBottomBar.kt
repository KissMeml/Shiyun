package com.yunget.app.ui.navigation

import android.os.Build

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.asPaddingValues
import androidx.compose.foundation.layout.defaultMinSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.navigationBars
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.yunget.app.ui.miuix.Icon
import com.yunget.app.ui.miuix.Text
import com.yunget.app.ui.navigation.glass.FloatingBottomBar
import com.yunget.app.ui.navigation.glass.FloatingBottomBarItem
import top.yukonga.miuix.kmp.blur.Backdrop
import top.yukonga.miuix.kmp.icon.MiuixIcons
import top.yukonga.miuix.kmp.icon.symbol.AppSettings
import top.yukonga.miuix.kmp.icon.symbol.CloudFill
import top.yukonga.miuix.kmp.icon.symbol.Download
import top.yukonga.miuix.kmp.icon.symbol.Link
import top.yukonga.miuix.kmp.material.isRuntimeShaderSupported
import top.yukonga.miuix.kmp.symbol.toImageVector
import top.yukonga.miuix.kmp.theme.LocalContentColor as MiuixLocalContentColor

/**
 * KernelSU 同款悬浮液态玻璃底栏：对应 KernelSU `BottomBarMiuix` 在
 * `enable_floating_bottom_bar=true` 时使用的 `FloatingBottomBar` 实现
 * （IosLiquidGlassNavigationBar：胶囊拖动指示器 + lens 折射 + 实时 backdrop 模糊）。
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
    val icons = remember(configuration) {
        tabs.associateWith { tab ->
            when (tab) {
                MainTab.Resolve -> MiuixIcons.Symbol.Link.toImageVector()
                MainTab.Drive -> MiuixIcons.Symbol.CloudFill.toImageVector()
                MainTab.Download -> MiuixIcons.Symbol.Download.toImageVector()
                MainTab.Settings -> MiuixIcons.Symbol.AppSettings.toImageVector()
            }
        }
    }
    val navBarInset = WindowInsets.navigationBars.asPaddingValues().calculateBottomPadding()
    val bottomPadding = if (navBarInset != 0.dp) 8.dp + navBarInset else 28.dp

    Box(
        modifier = modifier.fillMaxWidth(),
        contentAlignment = Alignment.BottomCenter,
    ) {
        FloatingBottomBar(
            modifier = Modifier.padding(start = 28.dp, end = 28.dp, bottom = bottomPadding),
            selectedIndex = currentTab.ordinal,
            onSelected = { index -> onTabSelected(tabs[index]) },
            backdrop = backdrop,
            tabsCount = tabs.size,
            isBlurEnabled = Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU && isRuntimeShaderSupported(),
        ) { activateTab ->
            tabs.forEachIndexed { index, tab ->
                val selected = currentTab.ordinal == index
                FloatingBottomBarItem(
                    selected = selected,
                    onClick = { activateTab(index) },
                    modifier = Modifier.defaultMinSize(minWidth = 76.dp),
                ) {
                    val contentColor = MiuixLocalContentColor.current
                    Icon(
                        imageVector = icons.getValue(tab),
                        contentDescription = tab.title,
                        tint = contentColor,
                        modifier = Modifier.size(24.dp),
                    )
                    Text(
                        text = tab.title,
                        color = contentColor,
                        fontSize = 11.sp,
                        lineHeight = 14.sp,
                        maxLines = 1,
                        softWrap = false,
                        overflow = TextOverflow.Visible,
                    )
                }
            }
        }
    }
}
