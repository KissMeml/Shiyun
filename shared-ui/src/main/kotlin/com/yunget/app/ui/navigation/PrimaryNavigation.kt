package com.yunget.app.ui.navigation

import androidx.compose.animation.core.FiniteAnimationSpec
import androidx.compose.animation.core.spring
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import com.yunget.app.ui.miuix.VerticalDivider
import top.yukonga.miuix.kmp.basic.NavigationBar as MiuNavigationBar
import top.yukonga.miuix.kmp.basic.NavigationBarItem as MiuNavigationBarItem
import top.yukonga.miuix.kmp.basic.NavigationRail as MiuNavigationRail
import top.yukonga.miuix.kmp.basic.NavigationRailItem as MiuNavigationRailItem

/**
 * 底部导航栏（竖屏）：MiuiX NavigationBar。
 */
@Composable
internal fun SharedBottomBar(
    currentTab: MainTab,
    onTabSelected: (MainTab) -> Unit,
    classic: Boolean = false,
    selectionAnimation: FiniteAnimationSpec<Float> = spring(),
) {
    MiuNavigationBar(
        modifier = Modifier.fillMaxWidth(),
        color = MaterialTheme.colorScheme.background,
        showDivider = false,
        defaultWindowInsetsPadding = false,
    ) {
        MainTab.values().forEach { tab ->
            MiuNavigationBarItem(
                selected = currentTab == tab,
                onClick = { onTabSelected(tab) },
                icon = if (currentTab == tab) tab.selectedIcon else tab.unselectedIcon,
                label = tab.title,
            )
        }
    }
}

/**
 * 侧边导航栏（横屏）：MiuiX NavigationRail。
 */
@Composable
internal fun SharedNavigationRail(
    currentTab: MainTab,
    onTabSelected: (MainTab) -> Unit,
    classic: Boolean = false,
    selectionAnimation: FiniteAnimationSpec<Float> = spring(),
) {
    Row(modifier = Modifier.fillMaxHeight()) {
        MiuNavigationRail(
            modifier = Modifier.fillMaxHeight(),
            color = MaterialTheme.colorScheme.background,
            showDivider = false,
            defaultWindowInsetsPadding = false,
        ) {
            MainTab.values().forEach { tab ->
                MiuNavigationRailItem(
                    selected = currentTab == tab,
                    onClick = { onTabSelected(tab) },
                    icon = if (currentTab == tab) tab.selectedIcon else tab.unselectedIcon,
                    label = tab.title,
                )
            }
        }
        if (!classic) {
            VerticalDivider(
                color = MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.72f)
            )
        }
    }
}
