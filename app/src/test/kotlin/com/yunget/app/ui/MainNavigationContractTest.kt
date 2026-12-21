package com.yunget.app.ui

import java.io.File
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * 主界面 Tab 切换与设置子页面的结构回归。
 *
 * 主 Tab 现在采用直接切换（不再使用 HorizontalPager 的弹簧翻页动画），
 * 通过 SaveableStateProvider 保留各页状态；引擎页必须在设置列表之前直接返回，
 * 不能作为同层 Scaffold 叠在设置页后面。
 */
class MainNavigationContractTest {
    private val mainScreen = File("src/main/kotlin/com/yunget/app/ui/MainScreen.kt").readText()
    private val settingsScreen = File("src/main/kotlin/com/yunget/app/ui/screens/SettingsScreen.kt").readText()

    @Test
    fun tabContentSwitchesDirectlyWithoutPagerAnimation() {
        assertTrue(
            "主 Tab 应直接按 currentTab 渲染并保留各页状态",
            mainScreen.contains("val tab = currentTab") && mainScreen.contains("SaveableStateProvider(tab)"),
        )
        assertFalse(
            "主 Tab 切换不应再使用 HorizontalPager 翻页动画",
            mainScreen.contains("HorizontalPager(") || mainScreen.contains("tabPager.animateScrollToPage"),
        )
        assertFalse(
            "主 Tab 切换不应再保留旧的 pager 同步逻辑",
            mainScreen.contains("tabPager.settledPage") || mainScreen.contains("LaunchedEffect(tabPager.currentPage)"),
        )
    }

    @Test
    fun engineScreenReplacesSettingsBeforeMainList() {
        val engineGuard = settingsScreen.indexOf("if (showDownloadEngine)")
        val activeConnections = settingsScreen.indexOf("val activeConns = activeConnectionsProvider()")
        assertTrue("应存在引擎页入口", engineGuard >= 0)
        assertTrue("引擎页判断必须位于设置列表创建之前", engineGuard < activeConnections)
        assertTrue(
            "引擎页显示后应直接结束设置页组合",
            settingsScreen.substring(engineGuard, activeConnections).contains("return"),
        )
    }

    @Test
    fun engineAdvancedReplacesTheListInBothSettingsStyles() {
        val classicSettings = File("src/main/kotlin/com/yunget/app/ui/classic/SettingsScreen.kt").readText()
        for (screen in listOf(settingsScreen, classicSettings)) {
            val listStart = screen.indexOf(".nestedScroll(scrollBehavior.nestedScrollConnection)")
            val advancedGuard = screen.indexOf("if (showEngineAdvanced)")
            assertTrue("高级参数应在设置列表之前打开", advancedGuard in 0 until listStart)
            assertTrue(
                "高级参数页显示时应结束设置列表的组合",
                screen.substring(advancedGuard, listStart).contains("return"),
            )
        }
    }
}
