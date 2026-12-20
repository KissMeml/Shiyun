package com.yunget.app.ui.navigation

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.asPaddingValues
import androidx.compose.foundation.layout.defaultMinSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.navigationBars
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.yunget.app.ui.navigation.glass.FloatingBottomBar
import com.yunget.app.ui.navigation.glass.FloatingBottomBarItem
import top.yukonga.miuix.kmp.blur.Backdrop
import top.yukonga.miuix.kmp.material.isRuntimeShaderSupported
import top.yukonga.miuix.kmp.theme.LocalContentColor as MiuixLocalContentColor

/**
 * KSU-style floating liquid glass bottom bar powered by MiuiX 0.9.5 blur/glass primitives.
 * Uses MiuiX's default palette via MiuixTheme; degrades to a translucent pill without shader blur
 * on devices below Android 13.
 */
@Composable
internal fun ShiyunLiquidBottomBar(
    currentTab: MainTab,
    onTabSelected: (MainTab) -> Unit,
    backdrop: Backdrop,
    modifier: Modifier = Modifier,
) {
    val tabs = MainTab.entries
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
            isBlurEnabled = isRuntimeShaderSupported(),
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
                        imageVector = if (selected) tab.selectedIcon else tab.unselectedIcon,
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
