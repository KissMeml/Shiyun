package com.yunget.app.ui.splash

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.CubicBezierEasing
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.drawscope.clipRect
import androidx.compose.ui.graphics.drawscope.withTransform
import androidx.compose.ui.res.imageResource
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.dp
import com.yunget.app.R
import com.yunget.app.ui.theme.ThemeController
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlin.math.abs
import kotlin.math.roundToInt

/**
 * KSU 风格冷启动开屏：中性底色上，把品牌图标拆成 3×3 拼块，
 * 各拼块从不同方向带着轻微旋转滑入并拼合完整，随后短暂停留并淡入主界面。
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
            enter = fadeIn(tween(80)),
            exit = fadeOut(tween(240, easing = FastOutSlowInEasing)),
        ) {
            ShiyunSplashScreen(onFinished = onFinished)
        }
    }
}

private val tileEase = CubicBezierEasing(0.16f, 0.9f, 0.24f, 1f)

@Composable
private fun ShiyunSplashScreen(onFinished: () -> Unit) {
    val dark = when (ThemeController.darkMode) {
        2 -> true
        1 -> false
        else -> isSystemInDarkTheme()
    }
    val background = if (dark) Color(0xFF121212) else Color(0xFFFAFAFA)
    val mark = ImageBitmap.imageResource(R.drawable.shiyun_mark_approved)
    val assemble = remember { Animatable(0f) }

    LaunchedEffect(Unit) {
        launch {
            assemble.animateTo(
                targetValue = 1f,
                animationSpec = tween(durationMillis = 680, easing = FastOutSlowInEasing),
            )
        }
        delay(820)
        onFinished()
    }

    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(background),
        contentAlignment = Alignment.Center,
    ) {
        Canvas(modifier = Modifier.size(200.dp)) {
            val p = assemble.value.coerceIn(0f, 1f)
            val grid = 3
            val inset = 44.dp.toPx()
            val iconSize = (size.width - inset * 2f).coerceAtLeast(1f)
            val tileW = iconSize / grid
            val tileH = iconSize / grid
            val dstSize = IntSize(iconSize.roundToInt(), iconSize.roundToInt())
            val dst = IntOffset(inset.roundToInt(), inset.roundToInt())
            val maxTravel = 34.dp.toPx()

            for (row in 0 until grid) {
                for (col in 0 until grid) {
                    val dx = col - 1
                    val dy = row - 1
                    val isCenter = dx == 0 && dy == 0
                    // 外圈拼块先出发、中心块最后补上，形成明显的“拼接合拢”节奏。
                    val ring = abs(dx) + abs(dy) // 0..2
                    val jitter = ((row * 5 + col * 3) % 3) * 0.035f
                    val start = (1f - ring / 2f) * 0.16f + jitter
                    val duration = 0.68f
                    val local = ((p - start) / duration).coerceIn(0f, 1f)
                    val eased = tileEase.transform(local)
                    val remain = 1f - eased

                    val offsetX = if (isCenter) 0f else dx * maxTravel * (0.80f + 0.18f * ring)
                    val offsetY = if (isCenter) 0f else dy * maxTravel * (0.80f + 0.18f * ring)
                    val rotation = when {
                        isCenter -> 22f * remain
                        else -> ((dx * 9f) + (dy * -7f)) * remain
                    }
                    val scale = if (isCenter) 0.55f + 0.45f * eased else 0.78f + 0.22f * eased
                    val alpha = (local / 0.28f).coerceIn(0f, 1f)

                    val left = inset + col * tileW
                    val top = inset + row * tileH
                    val center = androidx.compose.ui.geometry.Offset(
                        x = left + tileW / 2f,
                        y = top + tileH / 2f,
                    )

                    withTransform({
                        translate(left = offsetX * remain, top = offsetY * remain)
                        rotate(degrees = rotation, pivot = center)
                        scale(scaleX = scale, scaleY = scale, pivot = center)
                    }) {
                        clipRect(
                            left = left,
                            top = top,
                            right = left + tileW + 0.5f,
                            bottom = top + tileH + 0.5f,
                        ) {
                            drawImage(
                                image = mark,
                                dstOffset = dst,
                                dstSize = dstSize,
                                alpha = alpha,
                            )
                        }
                    }
                }
            }

            // 拼合完成后叠加完整图标，盖住拼块边界可能出现的 1px 接缝。
            val settled = ((p - 0.80f) / 0.20f).coerceIn(0f, 1f)
            if (settled > 0f) {
                drawImage(
                    image = mark,
                    dstOffset = dst,
                    dstSize = dstSize,
                    alpha = settled,
                )
            }
        }
    }
}
