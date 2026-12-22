package com.yunget.app.ui.components

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Backup
import androidx.compose.material.icons.outlined.Bolt
import androidx.compose.material.icons.outlined.Build
import androidx.compose.material.icons.outlined.ChevronRight
import androidx.compose.material.icons.outlined.FavoriteBorder
import androidx.compose.material.icons.outlined.Memory
import androidx.compose.material.icons.outlined.Notifications
import androidx.compose.material.icons.outlined.Palette
import androidx.compose.material.icons.outlined.Shield
import androidx.compose.material.icons.outlined.SystemUpdate
import androidx.compose.material.icons.outlined.Tune
import com.yunget.app.ui.miuix.BottomSheetDefaults
import androidx.compose.material3.ExperimentalMaterial3Api
import com.yunget.app.ui.miuix.HorizontalDivider
import com.yunget.app.ui.miuix.Icon
import androidx.compose.material3.MaterialTheme
import com.yunget.app.ui.miuix.ModalBottomSheet
import com.yunget.app.ui.miuix.Surface
import com.yunget.app.ui.miuix.Text
import com.yunget.app.ui.miuix.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

data class WhatsNewEntry(
    val icon: ImageVector,
    val title: String,
    val description: String,
    val onClick: (() -> Unit)? = null,
)

/**
 * 构建 1.0.22 正式版更新条目列表（Android 底部栏恢复为 KernelSU 悬浮液态玻璃 FloatingBottomBar）。
 */
internal fun buildCurrentWhatsNewItems(
    onDismiss: () -> Unit,
    onOpenSupport: () -> Unit,
    onOpenAbout: () -> Unit,
    onOpenMigrationCenter: () -> Unit,
): List<WhatsNewEntry> = listOf(
    WhatsNewEntry(
        icon = Icons.Outlined.Bolt,
        title = "iOS 原生 HLS 下载引擎",
        description = "新增 HlsDownloader：解析 m3u8 主/媒体列表并选择最高带宽，4 并发下载分片，支持 AES-128 解密、fMP4/TS 合并与 MP4 重封装。",
    ),
    WhatsNewEntry(
        icon = Icons.Outlined.Shield,
        title = "磁力 / BT 明确提示",
        description = "iOS 暂不支持磁力与 BT 下载时会明确提示前往 Android 或 Windows，不再静默失败或产生模糊报错。",
    ),
    WhatsNewEntry(
        icon = Icons.Outlined.SystemUpdate,
        title = "打开应用自动检测更新",
        description = "Android、Windows 与 iOS 启动（或回到前台）时自动检查 GitHub 最新正式版，发现新版本直接弹窗提示更新。",
    ),
    WhatsNewEntry(
        icon = Icons.Outlined.Bolt,
        title = "Android 四拼块慢速开屏",
        description = "图标按 2×2 拆成 4 块，从四角带旋转与缩放依次滑入拼合；动画放慢到约 2.2 秒，拼接过程清晰可见。",
    ),
    WhatsNewEntry(
        icon = Icons.Outlined.Palette,
        title = "Android 页面切换与玻璃栏优化",
        description = "移除 Tab 切换的弹簧翻页与标题滑入动画，切换即时完成；底部悬浮栏更透明并加强背景模糊。",
    ),
    WhatsNewEntry(
        icon = Icons.Outlined.SystemUpdate,
        title = "修复更新弹窗不出现",
        description = "修正自动检查在 ON_RESUME 时取消进行中请求的问题；除“仅手动检查”外每次打开应用都会检查，发现新版本直接弹窗。",
    ),
    WhatsNewEntry(
        icon = Icons.Outlined.Palette,
        title = "按钮与选中态颜色统一",
        description = "下载中/已完成等 Tab、筛选 Chip、分段按钮、描边按钮与图标按钮统一使用主题强调色表示选中与主操作，未选中态加描边区分。",
    ),
    WhatsNewEntry(
        icon = Icons.Outlined.Palette,
        title = "底部玻璃栏真正透出内容",
        description = "页面内容改为延伸到悬浮底栏下方，液态玻璃实时采样并模糊背后的列表；选中项使用主题色淡染，各页底部留白同步加大。",
    ),
    WhatsNewEntry(
        icon = Icons.Outlined.Palette,
        title = "底部栏改用 KSU 同款实现",
        description = "Android 底部导航直接使用 MiuiX GlassNavigationBar（KernelSU 默认 BottomBarMiuix），支持拖动指示器、玻璃胶囊与实时背景模糊。",
    ),
    WhatsNewEntry(
        icon = Icons.Outlined.Palette,
        title = "底部栏严格对齐 KSU 悬浮模式",
        description = "按 KernelSU 开启悬浮底栏时的 FloatingBottomBar 原实现还原：40% 玻璃底、4dp 模糊、胶囊拖动指示器与 lens 折射。",
    ),
    WhatsNewEntry(
        icon = Icons.Outlined.Memory,
        title = "三端 1.0.22 正式版",
        description = "Android 底栏与 KernelSU 悬浮液态玻璃实现一致；三端保持自动更新与统一配色。",
    ),
    WhatsNewEntry(
        icon = Icons.Outlined.Palette,
        title = "关于拾云与开源致谢",
        description = "查看版本、项目仓库、开源协议与第三方组件（TurboDL、MiuiX、Backdrop）致谢。",
        onClick = {
            onDismiss()
            onOpenAbout()
        },
    ),
    WhatsNewEntry(
        icon = Icons.Outlined.FavoriteBorder,
        title = "支持开发与求星标",
        description = "如果拾云对你有帮助，欢迎前往 GitHub 仓库点亮星标或反馈问题。",
        onClick = {
            onDismiss()
            onOpenSupport()
        },
    ),
)

/**
 * 清爽无套娃卡片的底部「更新内容」弹窗（YunUI 统一设计规范）。
 * 顶部固定标题与版本号，中间独立滚动列表，仅可跳转条目带右侧箭头，底部单颗柔和圆角关闭按钮。
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ShiyunWhatsNewSheet(
    versionName: String,
    versionCode: Int,
    onDismiss: () -> Unit,
    onOpenSupport: () -> Unit,
    onOpenAbout: () -> Unit,
    onOpenMigrationCenter: () -> Unit,
) {
    val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
    val items = buildCurrentWhatsNewItems(
        onDismiss = onDismiss,
        onOpenSupport = onOpenSupport,
        onOpenAbout = onOpenAbout,
        onOpenMigrationCenter = onOpenMigrationCenter,
    )

    ModalBottomSheet(
        onDismissRequest = onDismiss,
        sheetState = sheetState,
        shape = RoundedCornerShape(topStart = 24.dp, topEnd = 24.dp),
        containerColor = MaterialTheme.colorScheme.surfaceContainerLow,
        dragHandle = { BottomSheetDefaults.DragHandle() },
    ) {
        ShiyunWhatsNewSheetBody(
            versionName = versionName,
            versionCode = versionCode,
            items = items,
            onDismiss = onDismiss,
        )
    }
}

@Composable
internal fun ShiyunWhatsNewSheetBody(
    versionName: String,
    versionCode: Int,
    items: List<WhatsNewEntry>,
    onDismiss: () -> Unit,
) {
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .navigationBarsPadding()
            .padding(bottom = 16.dp),
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 22.dp, vertical = 6.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween,
        ) {
            Text(
                text = "更新内容",
                fontSize = 22.sp,
                fontWeight = FontWeight.Bold,
                color = MaterialTheme.colorScheme.onSurface,
            )
            Text(
                text = "v$versionName · $versionCode",
                fontSize = 14.sp,
                fontWeight = FontWeight.Medium,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
        }

        Spacer(Modifier.height(6.dp))
        HorizontalDivider(
            modifier = Modifier.padding(horizontal = 20.dp),
            color = MaterialTheme.colorScheme.outlineVariant,
        )

        Column(
            modifier = Modifier
                .fillMaxWidth()
                .weight(1f, fill = false)
                .verticalScroll(rememberScrollState()),
        ) {
            items.forEachIndexed { index, entry ->
                WhatsNewRow(entry)
                if (index < items.lastIndex) {
                    HorizontalDivider(
                        modifier = Modifier.padding(start = 56.dp, end = 20.dp),
                        color = MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.65f),
                    )
                }
            }
        }

        HorizontalDivider(
            modifier = Modifier.padding(horizontal = 20.dp),
            color = MaterialTheme.colorScheme.outlineVariant,
        )
        Spacer(Modifier.height(8.dp))
        Text(
            text = "共 ${items.size} 项更新 · 上下滑动查看全部内容",
            fontSize = 12.sp,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            modifier = Modifier.padding(horizontal = 22.dp),
        )
        Spacer(Modifier.height(10.dp))
        Surface(
            onClick = onDismiss,
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 20.dp)
                .heightIn(min = 48.dp),
            shape = RoundedCornerShape(12.dp),
            color = MaterialTheme.colorScheme.surfaceContainerHigh,
        ) {
            Row(
                modifier = Modifier.fillMaxWidth().padding(vertical = 12.dp),
                horizontalArrangement = Arrangement.Center,
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Text(
                    text = "关闭",
                    fontSize = 15.sp,
                    fontWeight = FontWeight.Medium,
                    color = MaterialTheme.colorScheme.onSurface,
                )
            }
        }
    }
}

@Composable
private fun WhatsNewRow(entry: WhatsNewEntry) {
    val rowModifier = if (entry.onClick != null) {
        Modifier
            .fillMaxWidth()
            .clickable(onClick = entry.onClick)
            .padding(horizontal = 22.dp, vertical = 13.dp)
    } else {
        Modifier
            .fillMaxWidth()
            .padding(horizontal = 22.dp, vertical = 13.dp)
    }
    Row(
        modifier = rowModifier,
        verticalAlignment = Alignment.Top,
        horizontalArrangement = Arrangement.spacedBy(14.dp),
    ) {
        Icon(
            imageVector = entry.icon,
            contentDescription = null,
            modifier = Modifier.padding(top = 2.dp).size(22.dp),
            tint = MaterialTheme.colorScheme.onSurfaceVariant,
        )
        Column(
            modifier = Modifier.weight(1f),
            verticalArrangement = Arrangement.spacedBy(4.dp),
        ) {
            Text(
                text = entry.title,
                fontSize = 15.5.sp,
                fontWeight = FontWeight.SemiBold,
                color = MaterialTheme.colorScheme.onSurface,
            )
            Text(
                text = entry.description,
                fontSize = 13.5.sp,
                lineHeight = 19.sp,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
        }
        if (entry.onClick != null) {
            Icon(
                imageVector = Icons.Outlined.ChevronRight,
                contentDescription = null,
                modifier = Modifier.padding(top = 2.dp).size(20.dp),
                tint = MaterialTheme.colorScheme.onSurfaceVariant,
            )
        }
    }
}
