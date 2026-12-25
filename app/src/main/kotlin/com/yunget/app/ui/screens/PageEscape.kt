package com.yunget.app.ui.screens

import androidx.activity.compose.BackHandler
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue

/**
 * 页面级返回处理：系统返回键与硬件键盘 Esc 共用同一套逻辑。
 *
 * [escapeRequest] 由 MainScreen 在收到 Esc 时递增；首次组合记住当前值，避免切 Tab / 旋转后
 * 把上一次的请求误当成新事件。文本编辑态已在 MainActivity 过滤，这里不会和输入法冲突。
 */
@Composable
internal fun PageBackHandler(
    enabled: Boolean,
    escapeRequest: Int,
    onBack: () -> Unit,
) {
    BackHandler(enabled = enabled, onBack = onBack)
    var handledEscapeRequest by remember { mutableStateOf(escapeRequest) }
    LaunchedEffect(escapeRequest) {
        if (escapeRequest != handledEscapeRequest) {
            handledEscapeRequest = escapeRequest
            if (enabled) onBack()
        }
    }
}
