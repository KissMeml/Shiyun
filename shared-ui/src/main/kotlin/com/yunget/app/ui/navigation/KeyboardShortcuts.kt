package com.yunget.app.ui.navigation

import android.view.KeyEvent

/** 主界面硬件键盘快捷键：Ctrl+1..4 切 Tab，Esc 关闭可关闭的详情/覆盖层。 */
enum class MainShortcut {
    TabResolve,
    TabDrive,
    TabDownload,
    TabSettings,
    Escape,
}

/**
 * 纯映射逻辑，便于单测。
 *
 * - 文本编辑中（IME 接受文本 / 软件键盘可见）不处理任何快捷键；
 * - Ctrl + 1..4（含小键盘）切到解析 / 网盘 / 下载 / 设置；
 * - Esc 仅在非文本编辑状态下返回 [MainShortcut.Escape]，由 MainScreen 决定关闭哪个可安全关闭的层。
 */
internal fun mainShortcutForKeyEvent(
    keyCode: Int,
    ctrlPressed: Boolean,
    isTextEditing: Boolean,
): MainShortcut? {
    if (isTextEditing) return null
    if (ctrlPressed) {
        return when (keyCode) {
            KeyEvent.KEYCODE_1, KeyEvent.KEYCODE_NUMPAD_1 -> MainShortcut.TabResolve
            KeyEvent.KEYCODE_2, KeyEvent.KEYCODE_NUMPAD_2 -> MainShortcut.TabDrive
            KeyEvent.KEYCODE_3, KeyEvent.KEYCODE_NUMPAD_3 -> MainShortcut.TabDownload
            KeyEvent.KEYCODE_4, KeyEvent.KEYCODE_NUMPAD_4 -> MainShortcut.TabSettings
            else -> null
        }
    }
    return if (keyCode == KeyEvent.KEYCODE_ESCAPE) MainShortcut.Escape else null
}
