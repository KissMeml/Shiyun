package com.yunget.app.ui.navigation

import androidx.compose.ui.unit.dp
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class WindowLayoutTest {
    @Test
    fun phoneStaysCompactWithFloatingBottomBar() {
        val layout = appWindowLayout(412, 915)
        assertEquals(WindowWidthClass.Compact, layout.widthClass)
        assertFalse(layout.useRail)
        assertFalse(layout.twoPane)
        assertFalse(layout.isShortHeight)
        assertEquals(112.dp, layout.bottomBarClearance)
    }

    @Test
    fun widthBreakpointsMatchPlan() {
        assertEquals(WindowWidthClass.Compact, windowWidthClassFor(599))
        assertEquals(WindowWidthClass.Medium, windowWidthClassFor(600))
        assertEquals(WindowWidthClass.Medium, windowWidthClassFor(839))
        assertEquals(WindowWidthClass.Expanded, windowWidthClassFor(840))
    }

    @Test
    fun mediumUsesRailButStaysSinglePane() {
        val layout = appWindowLayout(800, 1280)
        assertEquals(WindowWidthClass.Medium, layout.widthClass)
        assertTrue(layout.useRail)
        assertFalse(layout.twoPane)
        assertEquals(24.dp, layout.bottomBarClearance)
    }

    @Test
    fun expandedUsesRailAndTwoPane() {
        val layout = appWindowLayout(1280, 800)
        assertEquals(WindowWidthClass.Expanded, layout.widthClass)
        assertTrue(layout.useRail)
        assertTrue(layout.twoPane)
        assertEquals(24.dp, layout.bottomBarClearance)
    }

    @Test
    fun shortWideWindowKeepsRailAndDropsLargeTitle() {
        val layout = appWindowLayout(840, 320)
        assertEquals(WindowWidthClass.Expanded, layout.widthClass)
        assertTrue(layout.useRail)
        assertTrue(layout.twoPane)
        assertTrue(layout.isShortHeight)
        assertEquals(24.dp, layout.bottomBarClearance)
    }

    @Test
    fun shortCompactWindowStillReservesBottomBarClearance() {
        val layout = appWindowLayout(412, 320)
        assertEquals(WindowWidthClass.Compact, layout.widthClass)
        assertFalse(layout.useRail)
        assertTrue(layout.isShortHeight)
        assertEquals(112.dp, layout.bottomBarClearance)
    }

    @Test
    fun pageAndDialogMaxWidthsOnlyApplyOutsideCompact() {
        val compact = appWindowLayout(412, 915)
        val medium = appWindowLayout(800, 1280)
        val expanded = appWindowLayout(1280, 800)
        assertEquals(androidx.compose.ui.unit.Dp.Unspecified, pageContentMaxWidthFor(compact))
        assertEquals(androidx.compose.ui.unit.Dp.Unspecified, dialogMaxWidthFor(compact))
        assertEquals(860.dp, pageContentMaxWidthFor(medium))
        assertEquals(600.dp, dialogMaxWidthFor(medium))
        assertEquals(860.dp, pageContentMaxWidthFor(expanded))
        assertEquals(600.dp, dialogMaxWidthFor(expanded))
    }

    @Test
    fun windowSizeClassOverrideDrivesWidthClass() {
        val layout = appWindowLayout(700, 900, widthClassOverride = WindowWidthClass.Expanded)
        assertEquals(WindowWidthClass.Expanded, layout.widthClass)
        assertTrue(layout.useRail)
        assertTrue(layout.twoPane)
        assertEquals(24.dp, layout.bottomBarClearance)
    }

    @Test fun phoneUsesBottomNavigation() { assertFalse(usesNavigationRail(412, 915)) }
    @Test fun portraitTabletUsesRail() { assertTrue(usesNavigationRail(800, 1280)) }
    @Test fun landscapePhoneWithEnoughRoomUsesRail() { assertTrue(usesNavigationRail(840, 412)) }
    @Test fun shortMultiWindowStillUsesRailByWidth() { assertTrue(usesNavigationRail(840, 320)) }
}
