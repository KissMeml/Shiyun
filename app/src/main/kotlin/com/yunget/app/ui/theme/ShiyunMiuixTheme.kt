package com.yunget.app.ui.theme

import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import top.yukonga.miuix.kmp.theme.MiuixTheme
import top.yukonga.miuix.kmp.theme.darkColorScheme
import top.yukonga.miuix.kmp.theme.lightColorScheme

/**
 * Bridges Shiyun's Material color scheme into MiuiX's HyperOS-style color scheme so
 * MiuiX components follow the user's dynamic/seed color, contrast mode and dark theme.
 */
@Composable
fun ShiyunMiuixTheme(
    dark: Boolean,
    content: @Composable () -> Unit,
) {
    val m = MaterialTheme.colorScheme
    val colors = remember(dark, m) {
        if (dark) {
            darkColorScheme(
                primary = m.primary,
                onPrimary = m.onPrimary,
                primaryVariant = m.primaryContainer,
                onPrimaryVariant = m.onPrimaryContainer,
                primaryContainer = m.primaryContainer,
                onPrimaryContainer = m.onPrimaryContainer,
                secondary = m.secondaryContainer,
                onSecondary = m.onSecondaryContainer,
                secondaryVariant = m.surfaceContainerHigh,
                onSecondaryVariant = m.onSurface,
                secondaryContainer = m.surfaceContainerHigh,
                onSecondaryContainer = m.onSurfaceVariant,
                tertiaryContainer = m.tertiaryContainer,
                onTertiaryContainer = m.onTertiaryContainer,
                error = m.error,
                onError = m.onError,
                errorContainer = m.errorContainer,
                onErrorContainer = m.onErrorContainer,
                background = m.background,
                onBackground = m.onBackground,
                surface = m.surface,
                onSurface = m.onSurface,
                surfaceVariant = m.surfaceVariant,
                surfaceContainer = m.surfaceContainer,
                onSurfaceContainer = m.onSurface,
                surfaceContainerHigh = m.surfaceContainerHigh,
                surfaceContainerHighest = m.surfaceContainerHighest,
                outline = m.outlineVariant,
                dividerLine = m.outlineVariant,
            )
        } else {
            lightColorScheme(
                primary = m.primary,
                onPrimary = m.onPrimary,
                primaryVariant = m.primaryContainer,
                onPrimaryVariant = m.onPrimaryContainer,
                primaryContainer = m.primaryContainer,
                onPrimaryContainer = m.onPrimaryContainer,
                secondary = m.secondaryContainer,
                onSecondary = m.onSecondaryContainer,
                secondaryVariant = m.surfaceContainerHigh,
                onSecondaryVariant = m.onSurface,
                secondaryContainer = m.surfaceContainerHigh,
                onSecondaryContainer = m.onSurfaceVariant,
                tertiaryContainer = m.tertiaryContainer,
                onTertiaryContainer = m.onTertiaryContainer,
                error = m.error,
                onError = m.onError,
                errorContainer = m.errorContainer,
                onErrorContainer = m.onErrorContainer,
                background = m.background,
                onBackground = m.onBackground,
                surface = m.surface,
                onSurface = m.onSurface,
                surfaceVariant = m.surfaceVariant,
                surfaceContainer = m.surfaceContainer,
                onSurfaceContainer = m.onSurface,
                surfaceContainerHigh = m.surfaceContainerHigh,
                surfaceContainerHighest = m.surfaceContainerHighest,
                outline = m.outlineVariant,
                dividerLine = m.outlineVariant,
            )
        }
    }
    MiuixTheme(colors = colors, content = content)
}
