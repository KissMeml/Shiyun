package com.yunget.app.ui.navigation

import android.os.Build
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.navigationBars
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.material3.Icon
import androidx.compose.material3.LocalContentColor
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.kyant.backdrop.Backdrop
import com.yunget.app.ui.navigation.liquid.LiquidBottomTab
import com.yunget.app.ui.navigation.liquid.LiquidBottomTabs
import top.yukonga.miuix.kmp.basic.FloatingNavigationBar
import top.yukonga.miuix.kmp.basic.FloatingNavigationBarMode
import top.yukonga.miuix.kmp.basic.NavigationItem
import top.yukonga.miuix.kmp.theme.MiuixTheme

/**
 * KSU-style floating liquid-glass bottom bar (Backdrop blur + lens + highlight) for Android 12+,
 * with a MiuiX FloatingNavigationBar fallback for older devices.
 */
@Composable
internal fun ShiyunLiquidBottomBar(
    currentTab: MainTab,
    onTabSelected: (MainTab) -> Unit,
    backdrop: Backdrop?,
    modifier: Modifier = Modifier,
) {
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && backdrop != null) {
        Box(
            modifier = modifier
                .fillMaxWidth()
                .windowInsetsPadding(WindowInsets.navigationBars.only(WindowInsetsSides.Bottom))
                .padding(start = 28.dp, end = 28.dp, bottom = 10.dp)
        ) {
            CompositionLocalProvider(LocalContentColor provides MiuixTheme.colorScheme.onSurface) {
                LiquidBottomTabs(
                    selectedTabIndex = { currentTab.ordinal },
                    onTabSelected = { index -> onTabSelected(MainTab.entries[index]) },
                    backdrop = backdrop,
                    tabsCount = MainTab.entries.size,
                    modifier = Modifier.fillMaxWidth(),
                ) {
                    MainTab.entries.forEach { tab ->
                        val selected = tab == currentTab
                        LiquidBottomTab(onClick = { if (tab != currentTab) onTabSelected(tab) }) {
                            Icon(
                                imageVector = if (selected) tab.selectedIcon else tab.unselectedIcon,
                                contentDescription = tab.title,
                                tint = LocalContentColor.current,
                                modifier = Modifier.size(23.dp),
                            )
                            Text(
                                text = tab.title,
                                color = LocalContentColor.current,
                                fontSize = 11.sp,
                                fontWeight = if (selected) FontWeight.SemiBold else FontWeight.Normal,
                                maxLines = 1,
                                softWrap = false,
                            )
                        }
                    }
                }
            }
        }
    } else {
        val items = MainTab.entries.map { tab ->
            NavigationItem(
                label = tab.title,
                icon = if (tab == currentTab) tab.selectedIcon else tab.unselectedIcon,
            )
        }
        FloatingNavigationBar(
            items = items,
            selected = currentTab.ordinal,
            onClick = { onTabSelected(MainTab.entries[it]) },
            modifier = modifier.padding(horizontal = 24.dp),
            color = MiuixTheme.colorScheme.surfaceContainer.copy(alpha = 0.94f),
            cornerRadius = 32.dp,
            defaultWindowInsetsPadding = true,
            mode = FloatingNavigationBarMode.IconAndText,
        )
    }
}
