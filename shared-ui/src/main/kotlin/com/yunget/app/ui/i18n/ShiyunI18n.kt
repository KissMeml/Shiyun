package com.yunget.app.ui.i18n

import java.util.Locale

/**
 * Minimal bilingual helper for Shiyun's shared Android UI.
 * English is selected when the system language starts with "en"; otherwise Chinese.
 */
object ShiyunI18n {
    val isEnglish: Boolean
        get() = Locale.getDefault().language.equals("en", ignoreCase = true)

    fun t(zh: String, en: String): String = if (isEnglish) en else zh
}

fun tr(zh: String, en: String): String = ShiyunI18n.t(zh, en)
