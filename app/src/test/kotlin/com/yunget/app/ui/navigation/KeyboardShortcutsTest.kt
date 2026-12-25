package com.yunget.app.ui.navigation

import android.view.KeyEvent
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class KeyboardShortcutsTest {
    @Test
    fun ctrlDigitsSwitchMainTabs() {
        assertEquals(MainShortcut.TabResolve, mainShortcutForKeyEvent(KeyEvent.KEYCODE_1, ctrlPressed = true, isTextEditing = false))
        assertEquals(MainShortcut.TabDrive, mainShortcutForKeyEvent(KeyEvent.KEYCODE_2, ctrlPressed = true, isTextEditing = false))
        assertEquals(MainShortcut.TabDownload, mainShortcutForKeyEvent(KeyEvent.KEYCODE_3, ctrlPressed = true, isTextEditing = false))
        assertEquals(MainShortcut.TabSettings, mainShortcutForKeyEvent(KeyEvent.KEYCODE_4, ctrlPressed = true, isTextEditing = false))
    }

    @Test
    fun ctrlNumpadDigitsAlsoSwitchTabs() {
        assertEquals(MainShortcut.TabResolve, mainShortcutForKeyEvent(KeyEvent.KEYCODE_NUMPAD_1, ctrlPressed = true, isTextEditing = false))
        assertEquals(MainShortcut.TabSettings, mainShortcutForKeyEvent(KeyEvent.KEYCODE_NUMPAD_4, ctrlPressed = true, isTextEditing = false))
    }

    @Test
    fun plainDigitsAndUnknownComboDoNothing() {
        assertNull(mainShortcutForKeyEvent(KeyEvent.KEYCODE_1, ctrlPressed = false, isTextEditing = false))
        assertNull(mainShortcutForKeyEvent(KeyEvent.KEYCODE_5, ctrlPressed = true, isTextEditing = false))
        assertNull(mainShortcutForKeyEvent(KeyEvent.KEYCODE_A, ctrlPressed = true, isTextEditing = false))
    }

    @Test
    fun escapeIsIgnoredWhileEditingText() {
        assertEquals(MainShortcut.Escape, mainShortcutForKeyEvent(KeyEvent.KEYCODE_ESCAPE, ctrlPressed = false, isTextEditing = false))
        assertNull(mainShortcutForKeyEvent(KeyEvent.KEYCODE_ESCAPE, ctrlPressed = false, isTextEditing = true))
        assertNull(mainShortcutForKeyEvent(KeyEvent.KEYCODE_1, ctrlPressed = true, isTextEditing = true))
    }
}
