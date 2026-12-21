package com.yunget.app.ui.theme

import androidx.compose.material3.ColorScheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme as materialDarkColorScheme
import androidx.compose.material3.lightColorScheme as materialLightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import top.yukonga.miuix.kmp.theme.MiuixTheme
import top.yukonga.miuix.kmp.theme.darkColorScheme
import top.yukonga.miuix.kmp.theme.lightColorScheme

/**
 * Shiyun now uses MiuiX's default HyperOS palette instead of Material You dynamic/seed colors.
 * The Material3 scheme for any remaining legacy components is derived from the same MiuiX colors.
 */
@Composable
fun ShiyunMiuixTheme(
    dark: Boolean,
    content: @Composable () -> Unit,
) {
    val colors = remember(dark) {
        if (dark) darkColorScheme() else lightColorScheme()
    }
    MiuixTheme(colors = colors, content = content)
}

@Composable
fun rememberMiuixMaterialColorScheme(dark: Boolean): ColorScheme {
    val c = MiuixTheme.colorScheme
    return remember(dark) {
        val base = if (dark) materialDarkColorScheme() else materialLightColorScheme()
        base.copy(
            primary = c.primary,
            onPrimary = c.onPrimary,
            primaryContainer = c.primaryContainer,
            onPrimaryContainer = c.onPrimaryContainer,
            secondary = c.secondary,
            onSecondary = c.onSecondary,
            secondaryContainer = c.secondaryContainer,
            onSecondaryContainer = c.onSecondaryContainer,
            tertiary = c.primaryContainer,
            onTertiary = c.onPrimaryContainer,
            tertiaryContainer = c.tertiaryContainer,
            onTertiaryContainer = c.onTertiaryContainer,
            error = c.error,
            onError = c.onError,
            errorContainer = c.errorContainer,
            onErrorContainer = c.onErrorContainer,
            // MiuiX page ground is #F7F7F7 (c.surface) while cards use white c.surfaceContainer;
            // using c.background (white) here would make cards invisible on the page.
            background = c.surface,
            onBackground = c.onBackground,
            surface = c.surface,
            onSurface = c.onSurface,
            surfaceVariant = c.surfaceVariant,
            onSurfaceVariant = c.onBackgroundVariant,
            outline = c.outline,
            outlineVariant = c.dividerLine,
            surfaceContainerLowest = c.background,
            surfaceContainerLow = c.surfaceVariant,
            surfaceContainer = c.surfaceContainer,
            surfaceContainerHigh = c.surfaceContainerHigh,
            surfaceContainerHighest = c.surfaceContainerHighest,
            surfaceDim = c.surface,
            surfaceBright = c.surfaceContainerHighest,
        )
    }
}
