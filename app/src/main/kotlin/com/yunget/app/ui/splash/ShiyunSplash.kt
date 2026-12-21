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
import kotlin.math.roundToInt

/**
 * KSU 风格冷启动开屏：中性底色上，把品牌图标按 2×2 分成 4 块，
 * 4 块从四个角带着旋转与缩放依次滑入、拼成完整图标；动画刻意放慢，
 * 让“分成 4 块 → 拼合 → 完整”过程清晰可见，随后停留并淡入主界面。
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
            exit = fadeOut(tween(300, easing = FastOutSlowInEasing)),
        ) {
            ShiyunSplashScreen(onFinished = onFinished)
        }
    }
}

/** 拼块滑入曲线：全程平滑移动，避免 Too fast 的强 ease-out 让拼块瞬间到位。 */
private val pieceEase = CubicBezierEasing(0.35f, 0.0f, 0.20f, 1f)

private const val SPLASH_ASSEMBLE_MS = 1600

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
                animationSpec = tween(
                    durationMillis = SPLASH_ASSEMBLE_MS,
                    easing = FastOutSlowInEasing,
                ),
            )
        }
        // 拼合完成后留出停留时间，再淡入主界面（总时长约 2.2 秒）。
        delay(1900)
        onFinished()
    }

    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(background),
        contentAlignment = Alignment.Center,
    ) {
        Canvas(modifier = Modifier.size(340.dp)) {
            val p = assemble.value.coerceIn(0f, 1f)
            val inset = 114.dp.toPx()
            val iconSize = (size.width - inset * 2f).coerceAtLeast(1f)
            val tileW = iconSize / 2f
            val tileH = iconSize / 2f
            val dstSize = IntSize(iconSize.roundToInt(), iconSize.roundToInt())
            val dst = IntOffset(inset.roundToInt(), inset.roundToInt())
            val maxTravel = 68.dp.toPx()

            // 左上 → 右上 → 左下 → 右下依次出发，错峰滑入。
            val startDelays = floatArrayOf(0.00f, 0.14f, 0.10f, 0.26f)
            val startRotations = floatArrayOf(-28f, 28f, 24f, -24f)
            val moveDuration = 0.62f

            for (index in 0 until 4) {
                val row = index / 2
                val col = index % 2
                val dx = if (col == 0) -1f else 1f
                val dy = if (row == 0) -1f else 1f

                val local = ((p - startDelays[index]) / moveDuration).coerceIn(0f, 1f)
                val eased = pieceEase.transform(local)
                val remain = 1f - eased

                val offsetX = dx * maxTravel * remain
                val offsetY = dy * maxTravel * remain
                val rotation = startRotations[index] * remain
                val scale = 0.58f + 0.42f * eased

                val left = inset + col * tileW
                val top = inset + row * tileH
                val center = androidx.compose.ui.geometry.Offset(
                    x = left + tileW / 2f,
                    y = top + tileH / 2f,
                )

                withTransform({
                    translate(left = offsetX, top = offsetY)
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
                            alpha = 1f,
                        )
                    }
                }
            }

            // 拼合完成后叠加完整图标，盖住 4 块之间的接缝。
            val settled = ((p - 0.86f) / 0.14f).coerceIn(0f, 1f)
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
