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
 * 构建当前版本的「更新内容」条目：与最新发行说明保持同步（Android 包名、日志、并发、品牌与三端能力）。
 */
internal fun buildCurrentWhatsNewItems(
    onDismiss: () -> Unit,
    onOpenSupport: () -> Unit,
    onOpenAbout: () -> Unit,
    onOpenMigrationCenter: () -> Unit,
): List<WhatsNewEntry> = listOf(
    WhatsNewEntry(
        icon = Icons.Outlined.Shield,
        title = "GitHub 配额与移动云盘修复（1.5.7）",
        description = "三端 GitHub API 改用 ETag 条件请求（304 不扣匿名配额）+ 本地缓存与限流冷却，Android 设置新增 GitHub 个人令牌弹窗；移动云盘分享短链 /m/s/、/s/ 可正确识别，并拦截未识别的网盘分享页直接下载网页。",
    ),
    WhatsNewEntry(
        icon = Icons.Outlined.Bolt,
        title = "TurboDL 0.8.3-beta.2 与网盘修复（1.5.6）",
        description = "三端引擎升级到 0.8.3-beta.2：手动高并发满额直跑、512 路热连接池与 99% 尾段亚秒级收尾；蓝奏云分享文件夹新版解析修复空目录/子目录异常；夸克登录态优先免保存直链；Android 扫码支持从相册选图识别。",
    ),
    WhatsNewEntry(
        icon = Icons.Outlined.SystemUpdate,
        title = "百度大文件下载与限流退让修复（1.5.5）",
        description = "修复百度网盘 >300MB 单文件在限速提示确认后不下载的问题；Windows 与 iOS 补齐同样的限速提示；三端触发 429/503 后按来源记住降并发档位，重启或恢复任务仍按低并发起步，下载成功后恢复。",
    ),
    WhatsNewEntry(
        icon = Icons.Outlined.Palette,
        title = "iOS 设置页全新优化（1.5.4）",
        description = "设置页重新整理为清晰分组并统一彩色图标，补全当前设置摘要与说明；网盘与 GitHub 账号收进「账号与平台」二级页并显示已登录数量，官方公告新增未读角标，同时修正最大同时下载任务数默认显示。",
    ),
    WhatsNewEntry(
        icon = Icons.Outlined.Bolt,
        title = "下载引擎升级 TurboDL 0.8.2（1.5.3）",
        description = "三端升级到 0.8.2 正式版：高并发 HTTPS 增加 TLS 波次节流与预热连接复用，单分片瞬时 403/404 有限恢复，静默尾部批次回收与 HTTP/1.1 keep-alive 失效重连，高并发与大文件长任务更稳。",
    ),
    WhatsNewEntry(
        icon = Icons.Outlined.Shield,
        title = "UC / 夸克登录态校验与 401 提示修复（1.5.2）",
        description = "游客 Cookie 不再被保存成「UC用户 / 夸克用户」假账号：保存前先验证真实登录态，失败会明确提示先完成登录；会话刷新与列表 401 会提示登录已过期，请删除旧假账号后重新登录。",
    ),
    WhatsNewEntry(
        icon = Icons.Outlined.SystemUpdate,
        title = "旋转 / 折叠切换状态保持（1.5.1）",
        description = "统一 Rail 与悬浮底栏外壳结构：手机竖屏↔横屏、折叠屏展开/折叠或分屏宽度变化时，解析页已输入链接、提取码和页面状态不再丢失。",
    ),
    WhatsNewEntry(
        icon = Icons.Outlined.Memory,
        title = "Android 平板大屏适配（1.5.0 正式版）",
        description = "宽屏自动切换左侧导航栏与双栏布局：解析左输入右结果、网盘左账号右目录、下载左列表右实时详情、设置左分类右内容；平板弹窗限宽居中，并支持折叠屏铰链避让、外接键盘 Ctrl+1..4 切页与 Esc 返回。",
    ),
    WhatsNewEntry(
        icon = Icons.Outlined.Tune,
        title = "网盘与分享目录底部遮挡修复",
        description = "网盘目录、夸克/UC/百度/115/123/139/迅雷/光鸭/蓝奏等网盘详情页与分享目录列表增加底部留白，最后一项不再被悬浮底栏遮挡。",
    ),
    WhatsNewEntry(
        icon = Icons.Outlined.Shield,
        title = "Android 包名更换，规避华为误报",
        description = "正式包 applicationId 由 com.shiyun.app 更换为 com.kissmeml.shiyun：旧包名会被华为安装器误报为诈骗应用。旧版用户需卸载旧包后安装本版，重新登录即可；之后可正常覆盖升级。",
    ),
    WhatsNewEntry(
        icon = Icons.Outlined.Notifications,
        title = "下载页与并发策略",
        description = "UC 网盘默认并发提升至 128 线程；分网盘安全上限、全局线程与单盘覆盖按同一套规则生效，直链/多盘下载更稳定。",
    ),
    WhatsNewEntry(
        icon = Icons.Outlined.SystemUpdate,
        title = "全量日志查看与导出一键分享",
        description = "日志默认 VERBOSE 级别，保留 2000 行与 2MB 分类日志文件；应用内可筛选、复制、导出并分享完整日志，方便排查下载/解析异常。",
    ),
    WhatsNewEntry(
        icon = Icons.Outlined.Palette,
        title = "全新卡通图标与官网 / 公告入口",
        description = "三端统一薄荷墨镜云卡通图标；设置页与关于页新增拾云官网入口，应用内可查看官方公告、更新说明与重要通知。",
    ),
    WhatsNewEntry(
        icon = Icons.Outlined.Backup,
        title = "三端同步与下载稳定性修复",
        description = "同步 iOS 下载参数对齐、UC 下载头、iPad 大屏适配与限流自动恢复；Windows 下载页改为响应式进度，暂停按钮不再闪烁或丢点击。",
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
