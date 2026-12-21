package com.yunget.app.ui.splash

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathMeasure
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.unit.dp
import com.yunget.app.R
import com.yunget.app.ui.theme.ThemeController
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

/**
 * KSU-style cold-start splash: a neutral system-colored canvas, a centered brand tile and a
 * short (~0.5s) outline-trace + spring settle animation. No gradients, copy or particles —
 * the main screen is composed underneath and revealed with a quick fade.
 */
@Composable
fun ShiyunSplashHost(
    visible: Boolean,
    onFinished: () -> Unit,
    content: @Composable () -> Unit,
) {
    Box(modifier = Modifier.fillMaxSize()) {
        content()
        AnimatedVisibility(
            visible = visible,
            enter = fadeIn(tween(100)),
            exit = fadeOut(tween(280, easing = FastOutSlowInEasing)),
        ) {
            ShiyunSplashScreen(onFinished = onFinished)
        }
    }
}

@Composable
private fun ShiyunSplashScreen(onFinished: () -> Unit) {
    val dark = when (ThemeController.darkMode) {
        2 -> true
        1 -> false
        else -> isSystemInDarkTheme()
    }
    val background = if (dark) Color(0xFF121212) else Color(0xFFFAFAFA)
    val traceColor = if (dark) Color(0xFF5B9BFF) else Color(0xFF2E7EFF)

    val markScale = remember { Animatable(0.82f) }
    val markAlpha = remember { Animatable(0f) }
    val settleY = remember { Animatable(18f) }
    val trace = remember { Animatable(0f) }

    LaunchedEffect(Unit) {
        launch { markAlpha.animateTo(1f, tween(110)) }
        launch { markScale.animateTo(1f, spring(dampingRatio = 0.72f, stiffness = 420f)) }
        launch { settleY.animateTo(0f, spring(dampingRatio = 0.80f, stiffness = 460f)) }
        launch { trace.animateTo(1f, tween(560, easing = FastOutSlowInEasing)) }
        delay(620)
        onFinished()
    }

    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(background),
        contentAlignment = Alignment.Center,
    ) {
        // KSU-style outline trace around the tile
        Canvas(modifier = Modifier.size(148.dp)) {
            val stroke = 2.4.dp.toPx()
            val inset = stroke / 2f
            val rect = Size(size.width - stroke, size.height - stroke)
            val radius = CornerRadius(38.dp.toPx())
            val path = Path().apply {
                addRoundRect(
                    androidx.compose.ui.geometry.RoundRect(
                        left = inset,
                        top = inset,
                        right = inset + rect.width,
                        bottom = inset + rect.height,
                        cornerRadius = radius,
                    )
                )
            }
            val measure = PathMeasure()
            measure.setPath(path, false)
            val total = measure.length
            val drawn = total * trace.value.coerceIn(0f, 1f)
            if (drawn > 0.01f) {
                val segment = Path()
                measure.getSegment(0f, drawn, segment, true)
                drawPath(
                    path = segment,
                    color = traceColor.copy(alpha = (1f - trace.value * 0.45f).coerceIn(0f, 1f)),
                    style = Stroke(width = stroke, cap = StrokeCap.Round),
                )
            } else {
                // keep a faint guide ring before the trace starts
                drawRoundRect(
                    color = traceColor.copy(alpha = 0.10f),
                    topLeft = Offset(inset, inset),
                    size = rect,
                    cornerRadius = radius,
                    style = Stroke(width = stroke),
                )
            }
        }

        Image(
            painter = painterResource(R.drawable.yunget_mark_approved),
            contentDescription = null,
            contentScale = ContentScale.Fit,
            modifier = Modifier
                .size(112.dp)
                .graphicsLayer {
                    alpha = markAlpha.value
                    scaleX = markScale.value
                    scaleY = markScale.value
                    translationY = settleY.value
                }
                .clip(RoundedCornerShape(26.dp)),
        )
    }
}
