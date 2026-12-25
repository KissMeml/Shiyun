package com.yunget.app.ui.screens

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class SettingsAdaptiveLogicTest {
    @Test
    fun categoriesMapOneToOneToGroups() {
        assertEquals(listOf(0, 1, 2, 3, 4), SettingsCategory.entries.map { it.groupIndex })
        SettingsCategory.entries.forEach { category ->
            assertEquals(category, settingsCategoryForGroupIndex(category.groupIndex))
        }
    }

    @Test
    fun outOfRangeGroupFallsBackToFirstCategory() {
        assertEquals(SettingsCategory.DownloadsEngine, settingsCategoryForGroupIndex(-1))
        assertEquals(SettingsCategory.DownloadsEngine, settingsCategoryForGroupIndex(5))
    }

    @Test
    fun categoryTitlesHaveChineseAndEnglish() {
        SettingsCategory.entries.forEach { category ->
            assertTrue(category.zhTitle.isNotBlank())
            assertTrue(category.enTitle.isNotBlank())
        }
    }
}
