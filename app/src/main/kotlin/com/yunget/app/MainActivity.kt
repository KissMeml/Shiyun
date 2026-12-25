package com.yunget.app

import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Color
import android.graphics.drawable.ColorDrawable
import android.os.Build
import android.os.Bundle
import android.database.ContentObserver
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.view.KeyEvent
import android.view.WindowInsets
import android.view.inputmethod.InputMethodManager
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.material3.windowsizeclass.ExperimentalMaterial3WindowSizeClassApi
import androidx.compose.material3.windowsizeclass.calculateWindowSizeClass
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import com.yunget.app.ui.MainScreen
import com.yunget.app.ui.navigation.MainShortcut
import com.yunget.app.ui.navigation.mainShortcutForKeyEvent
import com.yunget.app.ui.splash.ShiyunSplashHost
import com.yunget.app.ui.screens.SafetyNoticeDialog
import com.yunget.app.ui.theme.ComposeEmptyActivityTheme
import com.yunget.app.ui.theme.ThemeController
import com.yunget.app.ui.theme.AppMotionDurationScale
import androidx.compose.ui.platform.createLifecycleAwareWindowRecomposer
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.lifecycleScope
import androidx.lifecycle.repeatOnLifecycle
import androidx.window.layout.FoldingFeature
import androidx.window.layout.WindowInfoTracker
import androidx.window.layout.WindowLayoutInfo
import com.yunget.app.ui.components.RemoteImageLoader
import com.yunget.app.ui.navigation.HingeOrientation
import com.yunget.app.ui.navigation.WindowHinge
import com.yunget.app.ui.navigation.windowHingeFromPixels
import com.yunget.app.util.CacheHygiene
import com.yunget.app.util.DeepLinks
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.launch

class MainActivity : ComponentActivity() {
    private val motionScale = AppMotionDurationScale()
    /** 硬件键盘快捷键事件：由 MainScreen 收集后切换 Tab / 关闭可关闭覆盖层。 */
    private val shortcutEvents = MutableSharedFlow<MainShortcut>(extraBufferCapacity = 8)
    /** 折叠屏铰链状态：仅在 STARTED 期间由 WindowInfoTracker 收集，停止时自动取消。 */
    private val windowHinge = mutableStateOf(WindowHinge.None)
    private val animationObserver = object : ContentObserver(Handler(Looper.getMainLooper())) {
        override fun onChange(selfChange: Boolean) { updateSystemMotionScale() }
    }

    private fun updateSystemMotionScale() {
        motionScale.systemScale = runCatching {
            Settings.Global.getFloat(
                contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f,
            )
        }.getOrDefault(1f)
    }

    /**
     * 从深链接 / 系统分享 / 选中文本解析拿到的待处理内容。
     *
     * 用 Compose 状态而不是普通字段：它在 `setContent` **之前** 赋值，
     * 组合后 MainScreen 读到的就是首次 intent 的内容；
     * 应用已在前台时 `onNewIntent` 再赋值，MainScreen 会因为状态变化而重组并消费。
     *
     * 消费后必须置 null（见 MainScreen 的回调），否则每次重组都会重新解析一遍。
     */
    private val pendingLink = mutableStateOf<String?>(null)

    // ★ 通知权限不再在启动时申请/引导：统一收到引导页第 3 页（见 ui/screens/OnboardingPermissionPage.kt），
    //   之后只有设置页里的手动入口（「通知栏下载进度」）会再申请，避免每次启动都弹窗打扰。
    @OptIn(ExperimentalMaterial3WindowSizeClassApi::class)
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        ThemeController.init(this)
        updateSystemMotionScale()
        runCatching {
            contentResolver.registerContentObserver(
                Settings.Global.getUriFor(Settings.Global.ANIMATOR_DURATION_SCALE), false, animationObserver,
            )
        }
        // 只在**首次创建**时消费 intent：
        // 屏幕旋转 / 深色模式切换 / 进程重建都会重新走 onCreate，
        // 那时 savedInstanceState 非空，再解析一次会让用户莫名其妙被弹回解析页。
        if (savedInstanceState == null) {
            handleDeepLink(intent)
            // 延后 5 秒在后台 IO 线程静默回收陈旧更新缓存与导出日志，不阻塞首帧渲染
            val appCtx = applicationContext
            CoroutineScope(SupervisorJob() + Dispatchers.IO).launch {
                delay(5_000L)
                runCatching { CacheHygiene.pruneCacheDir(appCtx.cacheDir) }
            }
        }
        // Neutral splash ground (matches KSU-style overlay) prevents a flash before the first Compose frame.
        val splashDark = when (ThemeController.darkMode) {
            2 -> true
            1 -> false
            else -> (resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES
        }
        window.setBackgroundDrawable(ColorDrawable(Color.parseColor(if (splashDark) "#121212" else "#FAFAFA")))
        val recomposer = window.decorView.createLifecycleAwareWindowRecomposer(
            coroutineContext = motionScale,
            lifecycle = lifecycle,
        )
        // 折叠屏铰链：窗口布局变化时更新状态；非折叠设备只会收到空 displayFeatures。
        lifecycleScope.launch {
            repeatOnLifecycle(Lifecycle.State.STARTED) {
                WindowInfoTracker.getOrCreate(this@MainActivity)
                    .windowLayoutInfo(this@MainActivity)
                    .collect { info -> windowHinge.value = hingeFromWindowLayoutInfo(info) }
            }
        }
        setContent(parent = recomposer) {
            var splashVisible by rememberSaveable { mutableStateOf(savedInstanceState == null) }
            ShiyunSplashHost(
                visible = splashVisible,
                onFinished = { splashVisible = false },
            ) {
                ComposeEmptyActivityTheme {
                    // 平板/折叠屏/自由窗口：按窗口尺寸计算断点，配置或窗口大小变化时自动更新。
                    val windowSizeClass = calculateWindowSizeClass(this@MainActivity)
                    MainScreen(
                        incomingLink = pendingLink.value,
                        onIncomingLinkConsumed = { pendingLink.value = null },
                        windowSizeClass = windowSizeClass,
                        shortcutEvents = shortcutEvents,
                        windowHinge = windowHinge.value,
                    )
                    // 首次启动的安全提示（确认过就写标记，之后不再弹，见 SafetyNoticeDialog）
                    SafetyNoticeDialog()
                }
            }
        }
    }

    /** 把 WindowLayoutInfo 里第一个 separating 的 FoldingFeature 映射成 dp 坐标的 WindowHinge。 */
    private fun hingeFromWindowLayoutInfo(info: WindowLayoutInfo): WindowHinge {
        val folding = info.displayFeatures
            .filterIsInstance<FoldingFeature>()
            .firstOrNull { it.isSeparating }
            ?: return WindowHinge.None
        val orientation = when (folding.orientation) {
            FoldingFeature.Orientation.VERTICAL -> HingeOrientation.Vertical
            FoldingFeature.Orientation.HORIZONTAL -> HingeOrientation.Horizontal
            else -> return WindowHinge.None
        }
        val bounds = folding.bounds
        val vertical = orientation == HingeOrientation.Vertical
        val configuration = resources.configuration
        return windowHingeFromPixels(
            orientation = orientation,
            startPx = if (vertical) bounds.left else bounds.top,
            endPx = if (vertical) bounds.right else bounds.bottom,
            density = resources.displayMetrics.density,
            separating = true,
            widthDp = configuration.screenWidthDp,
            heightDp = configuration.screenHeightDp,
        )
    }

    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
        if (event.action == KeyEvent.ACTION_DOWN && event.repeatCount == 0) {
            val shortcut = mainShortcutForKeyEvent(
                keyCode = event.keyCode,
                ctrlPressed = event.isCtrlPressed && !event.isAltPressed && !event.isShiftPressed,
                isTextEditing = isTextEditing(),
            )
            if (shortcut != null) {
                shortcutEvents.tryEmit(shortcut)
                return true
            }
        }
        return super.dispatchKeyEvent(event)
    }

    /** 文本输入中不劫持快捷键：IME 正在接受文本或软键盘可见都视为编辑态。 */
    private fun isTextEditing(): Boolean {
        val imm = getSystemService(Context.INPUT_METHOD_SERVICE) as? InputMethodManager
        if (imm?.isAcceptingText == true) return true
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            return window.decorView.rootWindowInsets?.isVisible(WindowInsets.Type.ime()) == true
        }
        return false
    }

    override fun onTrimMemory(level: Int) {
        super.onTrimMemory(level)
        RemoteImageLoader.trimMemory(level)
    }

    override fun onDestroy() {
        runCatching { contentResolver.unregisterContentObserver(animationObserver) }
        super.onDestroy()
    }

    /**
     * 应用已在前台时再点链接：`launchMode` 决定系统把 intent 送到这里
     * （而不是再起一个实例），赋值后由 MainScreen 消费。
     */
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleDeepLink(intent)
    }

    /**
     * 从 intent 三要素里取出待解析文本。
     *
     * 覆盖三类入口：
     *  - `VIEW`：浏览器点开网盘分享链接（12 个 activity-alias 各自过滤域名）；
     *  - `SEND`：其它应用「分享 → 拾云」；
     *  - `PROCESS_TEXT`：选中文本后的系统菜单「拾云」。
     *
     * 磁力链接单独处理（见 [DeepLinks.textFrom] 的注释）：它只能交给下载引擎，
     * 走解析链路会被当成"无法识别"。
     */
    private fun handleDeepLink(intent: Intent?) {
        val text = DeepLinks.textFrom(
            action = intent?.action,
            data = intent?.dataString,
            extraText = when (intent?.action) {
                Intent.ACTION_SEND -> intent.getStringExtra(Intent.EXTRA_TEXT)
                Intent.ACTION_PROCESS_TEXT ->
                    intent.getCharSequenceExtra(Intent.EXTRA_PROCESS_TEXT)?.toString()
                else -> null
            },
        ) ?: return
        pendingLink.value = text
    }
}
