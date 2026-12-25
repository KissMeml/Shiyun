package com.yunget.app.ui.screens

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class DriveTwoPaneLogicTest {
    @Test
    fun providerTargetsMapToSingleColumnScreens() {
        assertEquals(0, driveProviderTarget(null))
        assertEquals(0, driveProviderTarget("feijipan"))
        assertEquals(1, driveProviderTarget("quark"))
        assertEquals(2, driveProviderTarget("uc"))
        assertEquals(3, driveProviderTarget("xunlei"))
        assertEquals(4, driveProviderTarget("baidu"))
        assertEquals(5, driveProviderTarget("c139"))
        assertEquals(6, driveProviderTarget("pan123"))
        assertEquals(7, driveProviderTarget("pan115"))
        assertEquals(8, driveProviderTarget("guangya"))
        assertEquals(9, driveProviderTarget("ilanzou"))
        assertEquals(10, driveProviderTarget("lanzou"))
    }

    @Test
    fun internalProviderIdsCoverTenBrowserTargets() {
        assertEquals(10, internalDriveProviderIds.size)
        assertEquals((1..10).toList(), internalDriveProviderIds.map(::driveProviderTarget))
    }

    @Test
    fun selectionStaysOnValidProviderAndFallsBackToFirstSelectable() {
        assertEquals("uc", reconcileDriveProviderSelection("uc", listOf("quark", "uc")))
        assertEquals("quark", reconcileDriveProviderSelection("baidu", listOf("quark", "uc")))
        assertEquals("quark", reconcileDriveProviderSelection(null, listOf("quark", "uc")))
        assertNull(reconcileDriveProviderSelection("quark", emptyList()))
    }
}
