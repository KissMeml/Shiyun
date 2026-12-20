package com.yunget.app.ui.splash

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.yunget.app.R
import com.yunget.app.ui.i18n.ShiyunI18n
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

/**
 * Overlay host for the cold-start splash animation. Content is composed immediately so the
 * main screen is ready underneath while the brand animation plays, then the splash fades out.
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
            enter = fadeIn(tween(160)),
            exit = fadeOut(tween(380, easing = FastOutSlowInEasing)),
        ) {
            ShiyunSplashScreen(onFinished = onFinished)
        }
    }
}

@Composable
private fun ShiyunSplashScreen(onFinished: () -> Unit) {
    val logoScale = remember { Animatable(0.72f) }
    val logoAlpha = remember { Animatable(0f) }
    val textAlpha = remember { Animatable(0f) }
    val textShift = remember { Animatable(18f) }
    val ringScale = remember { Animatable(0.55f) }
    val ringAlpha = remember { Animatable(0.65f) }
    val infinite = rememberInfiniteTransition(label = "splashAmbient")
    val drift by infinite.animateFloat(
        initialValue = 0f,
        targetValue = 1f,
        animationSpec = infiniteRepeatable(
            animation = tween(3600, easing = FastOutSlowInEasing),
            repeatMode = RepeatMode.Reverse,
        ),
        label = "splashDrift",
    )
    val sweep by infinite.animateFloat(
        initialValue = 0f,
        targetValue = 1f,
        animationSpec = infiniteRepeatable(
            animation = tween(1100, easing = LinearEasing),
            repeatMode = RepeatMode.Restart,
        ),
        label = "splashSweep",
    )

    LaunchedEffect(Unit) {
        launch { logoAlpha.animateTo(1f, tween(240)) }
        launch { ringScale.animateTo(1f, spring(dampingRatio = 0.72f, stiffness = 220f)) }
        launch { logoScale.animateTo(1f, spring(dampingRatio = 0.58f, stiffness = 260f)) }
        launch {
            delay(180)
            textAlpha.animateTo(1f, tween(360))
        }
        launch {
            delay(180)
            textShift.animateTo(0f, spring(dampingRatio = 0.78f, stiffness = 240f))
        }
        delay(520)
        launch { ringAlpha.animateTo(0f, tween(520)) }
        delay(820)
        onFinished()
    }

    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(
                Brush.linearGradient(
                    colors = listOf(
                        Color(0xFF0A2B24),
                        Color(0xFF145846),
                        Color(0xFF1F7A5C),
                    ),
                    start = Offset.Zero,
                    end = Offset(1400f, 2200f),
                )
            )
    ) {
        Canvas(modifier = Modifier.fillMaxSize()) {
            val minSide = size.minDimension
            drawCircle(
                color = Color(0x30B8F5D8),
                radius = minSide * 0.42f,
                center = Offset(size.width * (0.18f + 0.08f * drift), size.height * 0.20f),
            )
            drawCircle(
                color = Color(0x22F4C76B),
                radius = minSide * 0.32f,
                center = Offset(size.width * (0.86f - 0.08f * drift), size.height * 0.72f),
            )
            drawCircle(
                color = Color(0x1FFFFFFF),
                radius = minSide * 0.56f,
                center = Offset(size.width * 0.5f, size.height * 0.46f),
            )
        }

        Column(
            modifier = Modifier.align(Alignment.Center),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            Box(contentAlignment = Alignment.Center) {
                Canvas(modifier = Modifier.size(174.dp).graphicsLayer {
                    scaleX = ringScale.value
                    scaleY = ringScale.value
                    alpha = ringAlpha.value
                }) {
                    drawCircle(color = Color(0x66E9FFF4), style = androidx.compose.ui.graphics.drawscope.Stroke(width = 2.dp.toPx()))
                    drawCircle(color = Color(0x22FFFFFF), style = androidx.compose.ui.graphics.drawscope.Stroke(width = 1.dp.toPx()))
                }
                Box(
                    modifier = Modifier
                        .size(126.dp)
                        .graphicsLayer {
                            scaleX = logoScale.value
                            scaleY = logoScale.value
                            alpha = logoAlpha.value
                        }
                        .clip(RoundedCornerShape(34.dp))
                        .background(Color(0xFFFDFBF5))
                        .padding(12.dp),
                    contentAlignment = Alignment.Center,
                ) {
                    Image(
                        painter = painterResource(R.drawable.yunget_mark_approved),
                        contentDescription = null,
                        contentScale = ContentScale.Fit,
                        modifier = Modifier.fillMaxSize(),
                    )
                }
            }
            Spacer(Modifier.height(26.dp))
            Text(
                text = "拾云",
                color = Color(0xFFFDFBF5),
                fontSize = 36.sp,
                fontWeight = FontWeight.Bold,
                letterSpacing = 8.sp,
                modifier = Modifier.graphicsLayer {
                    alpha = textAlpha.value
                    translationY = textShift.value
                },
            )
            Spacer(Modifier.height(4.dp))
            Text(
                text = "SHIYUN",
                color = Color(0xCCFDFBF5),
                fontSize = 12.sp,
                fontWeight = FontWeight.Medium,
                letterSpacing = 7.sp,
                modifier = Modifier.graphicsLayer { alpha = textAlpha.value },
            )
            Spacer(Modifier.height(12.dp))
            Text(
                text = ShiyunI18n.t("把云端链接，取到本地", "Bring cloud links home"),
                color = Color(0xBFF3FBF7),
                fontSize = 13.sp,
                modifier = Modifier.graphicsLayer { alpha = textAlpha.value },
            )
        }

        Box(
            modifier = Modifier
                .align(Alignment.BottomCenter)
                .padding(bottom = 62.dp)
                .width(112.dp)
                .height(3.dp)
                .clip(RoundedCornerShape(2.dp))
                .background(Color(0x33FFFFFF))
        ) {
            Box(
                modifier = Modifier
                    .fillMaxHeight()
                    .fillMaxWidth(0.34f)
                    .offset(x = (sweep * 112f).dp)
                    .clip(RoundedCornerShape(2.dp))
                    .background(Color(0xFFE9FFF4))
            )
        }
    }
}
