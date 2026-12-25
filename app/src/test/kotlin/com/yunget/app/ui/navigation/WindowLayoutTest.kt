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

    @Test
    fun nonSeparatingOrInvalidHingeFallsBackToNone() {
        assertEquals(WindowHinge.None, windowHingeFor(HingeOrientation.Vertical, 400, 420, false, 1280, 800))
        assertEquals(WindowHinge.None, windowHingeFor(null, 400, 420, true, 1280, 800))
        assertEquals(WindowHinge.None, windowHingeFor(HingeOrientation.Vertical, 420, 420, true, 1280, 800))
        assertEquals(WindowHinge.None, windowHingeFor(HingeOrientation.Vertical, 400, 420, true, 390, 800))
    }

    @Test
    fun verticalHingeIsClampedAndConvertedFromPixels() {
        val hinge = windowHingeFor(HingeOrientation.Vertical, 400, 420, true, 1280, 800)
        assertTrue(hinge.isPresent)
        assertTrue(hinge.isVertical)
        assertFalse(hinge.isHorizontal)
        assertEquals(20, hinge.widthDp)

        val px = windowHingeFromPixels(
            orientation = HingeOrientation.Vertical,
            startPx = 800,
            endPx = 840,
            density = 2f,
            separating = true,
            widthDp = 1280,
            heightDp = 800,
        )
        assertEquals(400, px.startDp)
        assertEquals(420, px.endDp)
    }

    @Test
    fun horizontalHingeIsReportedButLeavesTwoPaneSplitAlone() {
        val hinge = windowHingeFor(HingeOrientation.Horizontal, 380, 400, true, 1280, 800)
        assertTrue(hinge.isHorizontal)
        assertEquals(20, hinge.heightDp)
        val layout = appWindowLayout(1280, 800, hinge = hinge)
        val spec = twoPaneHingeSpec(layout, preferredLeftWidth = 340.dp)
        assertEquals(340.dp, spec.leftWidth)
        assertFalse(spec.addSpacer)
        assertEquals(0.dp, spec.spacerBeforeDivider)
    }

    @Test
    fun verticalHingeMovesSplitToHingeLeftEdge() {
        val hinge = windowHingeFor(HingeOrientation.Vertical, 400, 420, true, 1280, 800)
        val layout = appWindowLayout(1280, 800, hinge = hinge)
        val spec = twoPaneHingeSpec(
            layout = layout,
            preferredLeftWidth = 340.dp,
            minLeftWidth = 280.dp,
            maxLeftWidth = 420.dp,
        )
        // 12dp inset + 388dp left = hinge start 400; existing spacing (12+1+12) already passes hinge end 420.
        assertEquals(388.dp, spec.leftWidth)
        assertFalse(spec.addSpacer)
    }

    @Test
    fun verticalHingeAddsGapWhenBaseSpacingEndsBeforeHinge() {
        val hinge = windowHingeFor(HingeOrientation.Vertical, 400, 440, true, 1280, 800)
        val layout = appWindowLayout(1280, 800, hinge = hinge)
        val spec = twoPaneHingeSpec(
            layout = layout,
            preferredLeftWidth = 280.dp,
            minLeftWidth = 240.dp,
            maxLeftWidth = 360.dp,
        )
        assertEquals(360.dp, spec.leftWidth)
        // rightStart = 12 + 360 + 25 = 397; desired = 440 - 397 = 43; spacer = 43 - 12 = 31.
        assertTrue(spec.addSpacer)
        assertEquals(31.dp, spec.spacerBeforeDivider)
    }

    @Test
    fun hingeRelativeToContentShiftsCoordinatesAndWidth() {
        val hinge = windowHingeFor(HingeOrientation.Vertical, 640, 660, true, 1280, 800)
        val layout = appWindowLayout(1280, 800, hinge = hinge)
        val content = layout.relativeToContent(80)
        assertEquals(1200, content.widthDp)
        assertEquals(560, content.hinge.startDp)
        assertEquals(580, content.hinge.endDp)
        assertTrue(content.hinge.isVertical)
        // 没有铰链时不换算坐标，保持原对象，避免不必要的重组。
        val noHinge = appWindowLayout(1280, 800)
        assertEquals(noHinge, noHinge.relativeToContent(80))
        assertEquals(WindowHinge.None, noHinge.relativeToContent(80).hinge)
    }

    @Test
    fun hingeTooCloseOrLeavingTooLittleRightSpaceFallsBackToPreferredWidth() {
        val nearLeft = appWindowLayout(
            1280,
            800,
            hinge = windowHingeFor(HingeOrientation.Vertical, 150, 170, true, 1280, 800),
        )
        val nearSpec = twoPaneHingeSpec(nearLeft, preferredLeftWidth = 340.dp, minLeftWidth = 220.dp)
        assertEquals(340.dp, nearSpec.leftWidth)
        assertFalse(nearSpec.addSpacer)

        val littleRight = appWindowLayout(
            900,
            800,
            hinge = windowHingeFor(HingeOrientation.Vertical, 600, 620, true, 900, 800),
        )
        val rightSpec = twoPaneHingeSpec(littleRight, preferredLeftWidth = 340.dp, minLeftWidth = 220.dp)
        assertEquals(340.dp, rightSpec.leftWidth)
        assertFalse(rightSpec.addSpacer)
    }
}
