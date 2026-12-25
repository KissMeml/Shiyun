package com.yunget.app.ui.screens

import androidx.lifecycle.compose.collectAsStateWithLifecycle

import com.yunget.app.ui.i18n.tr

import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.Settings
import androidx.activity.compose.BackHandler
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.SizeTransform
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.animation.expandVertically
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.shrinkVertically
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.background
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.clickable
import androidx.compose.foundation.combinedClickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.text.selection.SelectionContainer
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.Add
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.outlined.CheckCircle
import androidx.compose.material.icons.outlined.Checklist
import androidx.compose.material.icons.outlined.ContentCopy
import androidx.compose.material.icons.outlined.ContentPaste
import androidx.compose.material.icons.outlined.Delete
import androidx.compose.material.icons.outlined.Download
import androidx.compose.material.icons.outlined.ErrorOutline
import androidx.compose.material.icons.outlined.ExpandMore
import androidx.compose.material.icons.outlined.Folder
import androidx.compose.material.icons.outlined.FolderOpen
import androidx.compose.material.icons.outlined.MoreVert
import androidx.compose.material.icons.outlined.OpenInNew
import androidx.compose.material.icons.outlined.Pause
import androidx.compose.material.icons.outlined.PlayArrow
import androidx.compose.material.icons.outlined.Refresh
import androidx.compose.material.icons.outlined.Search
import androidx.compose.material.icons.outlined.SystemUpdate
import androidx.compose.material.icons.outlined.Edit
import androidx.compose.material.icons.outlined.VerifiedUser
import com.yunget.app.ui.miuix.AlertDialog
import com.yunget.app.ui.miuix.Button
import com.yunget.app.ui.miuix.ButtonDefaults
import com.yunget.app.ui.miuix.Checkbox
import com.yunget.app.ui.miuix.DropdownMenu
import com.yunget.app.ui.miuix.DropdownMenuItem
import androidx.compose.material3.ExperimentalMaterial3Api
import com.yunget.app.ui.miuix.FilterChip
import com.yunget.app.ui.miuix.FilledTonalButton
import com.yunget.app.ui.miuix.FilledIconButton
import com.yunget.app.ui.miuix.HorizontalDivider
import com.yunget.app.ui.miuix.Icon
import com.yunget.app.ui.miuix.IconButton
import com.yunget.app.ui.miuix.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import com.yunget.app.ui.miuix.ModalBottomSheet
import com.yunget.app.ui.miuix.OutlinedButton
import com.yunget.app.ui.miuix.OutlinedTextField
import com.yunget.app.ui.miuix.Surface
import com.yunget.app.ui.miuix.Text
import com.yunget.app.ui.miuix.TextButton
import com.yunget.app.ui.miuix.TopAppBarScrollBehavior
import com.yunget.app.ui.miuix.VerticalDivider
import com.yunget.app.ui.miuix.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.runtime.snapshotFlow
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.luminance
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.input.nestedscroll.nestedScroll
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import com.yunget.app.data.db.DownloadTaskEntity
import com.yunget.app.data.download.DownloadDiagnostics
import com.yunget.app.data.download.DownloadPlatform
import com.yunget.app.data.download.DownloadStats
import com.yunget.app.data.download.FileHashChecker
import com.yunget.app.data.download.FileHashes
import com.yunget.app.data.download.TaskTransferPolicies
import com.yunget.app.data.update.UpdateChecker
import com.yunget.app.ui.SnackbarController
import com.yunget.app.ui.components.FileNameText
import com.yunget.app.ui.components.SpeedChart
import com.yunget.app.ui.components.ShiyunLoading
import com.yunget.app.ui.items.DownloadLiveStatistics
import com.yunget.app.ui.items.DownloadTaskActions
import com.yunget.app.ui.items.DownloadTaskItem
import com.yunget.app.ui.items.DownloadTaskListItem
import com.yunget.app.ui.items.DownloadTaskStatus
import com.yunget.app.ui.items.formatDownloadSize
import com.yunget.app.ui.items.formatDownloadSpeed
import com.yunget.app.ui.items.downloadPrimaryActionKind
import com.yunget.app.ui.items.downloadSourceHost
import com.yunget.app.ui.items.toDownloadListItem
import com.yunget.app.ui.navigation.LocalBottomBarClearance
import com.yunget.app.ui.navigation.LocalWindowLayout
import com.yunget.app.ui.navigation.twoPaneHingeSpec
import com.yunget.app.ui.theme.LocalUiMetrics
import com.yunget.app.ui.theme.effectsDefault
import com.yunget.app.ui.theme.effectsFast
import com.yunget.app.ui.theme.spatialDefault
import com.yunget.app.ui.theme.spatialFast
import com.yunget.app.ui.viewmodel.DownloadViewModel
import java.io.File
import java.util.Locale
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.flowOn
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch

internal fun shouldSwitchToActiveDownloadTab(requestId: Int, handledRequestId: Int): Boolean =
    requestId > handledRequestId

private val EmptyDownloadSpeedSeries = MutableStateFlow<Map<Long, List<Long>>>(emptyMap())

/** 平板双栏左栏的筛选：全部 / 未完成 / 已完成（失败与暂停都在未完成里）。 */
internal enum class DownloadListFilter(val zhLabel: String, val enLabel: String) {
    All("全部", "All"),
    Active("进行中", "Active"),
    Completed("已完成", "Completed"),
}

internal fun matchesDownloadSearch(item: DownloadTaskListItem, query: String): Boolean {
    val kw = query.trim().lowercase()
    if (kw.isBlank()) return true
    return item.fileName.lowercase().contains(kw) ||
        item.platform.lowercase().contains(kw) ||
        item.sourceHost.lowercase().contains(kw)
}

internal fun filterDownloadTasks(
    items: List<DownloadTaskListItem>,
    filter: DownloadListFilter,
    query: String,
): List<DownloadTaskListItem> = items.filter { item ->
    val matchesFilter = when (filter) {
        DownloadListFilter.All -> true
        DownloadListFilter.Active -> !item.isCompleted
        DownloadListFilter.Completed -> item.isCompleted
    }
    matchesFilter && matchesDownloadSearch(item, query)
}

/** 任务删除/筛选/完成后选中项失效时，回退到当前可见列表的第一项。 */
internal fun reconcileSelectedDownloadTask(selectedId: Long?, visibleIds: List<Long>): Long? =
    selectedId?.takeIf { it in visibleIds } ?: visibleIds.firstOrNull()

/** 页面只观察列表结构；任务进度、实时速度和曲线各自在使用处订阅。 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun DownloadScreen(
    scrollBehavior: TopAppBarScrollBehavior,
    viewModel: DownloadViewModel,
    modifier: Modifier = Modifier,
    activeTabRequest: Int = 0,
    onSelectionModeChanged: (Boolean) -> Unit = {},
    /** MainScreen 硬件键盘 Esc 递增的请求号；关闭弹窗/多选/详情。 */
    escapeRequest: Int = 0,
) {
    if (com.yunget.app.ui.theme.LocalAppUiStyle.current == com.yunget.app.ui.theme.AppUiStyle.CLASSIC) {
        com.yunget.app.ui.classic.DownloadScreen(
            scrollBehavior = scrollBehavior,
            viewModel = viewModel,
            modifier = modifier,
            activeTabRequest = activeTabRequest,
            onSelectionModeChanged = onSelectionModeChanged,
            escapeRequest = escapeRequest,
        )
        return
    }

    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    val twoPane = LocalWindowLayout.current.twoPane
    val listFlow = remember(viewModel) {
        viewModel.tasks.map { tasks -> tasks.map { it.toDownloadListItem() } }.distinctUntilChanged()
    }
    val listItems by listFlow.collectAsStateWithLifecycle(initialValue = viewModel.tasks.value.map { it.toDownloadListItem() })
    var showAddDialog by rememberSaveable { mutableStateOf(false) }
    var localActiveTabRequest by rememberSaveable { mutableStateOf(0) }
    var pendingDeleteId by rememberSaveable { mutableStateOf<Long?>(null) }
    var detailId by rememberSaveable { mutableStateOf<Long?>(null) }
    var hashTargetId by rememberSaveable { mutableStateOf<Long?>(null) }
    var showDeleteAllConfirm by rememberSaveable { mutableStateOf(false) }
    var handledEscapeRequest by remember { mutableStateOf(escapeRequest) }
    LaunchedEffect(escapeRequest) {
        if (escapeRequest == handledEscapeRequest) return@LaunchedEffect
        handledEscapeRequest = escapeRequest
        when {
            showAddDialog -> showAddDialog = false
            pendingDeleteId != null -> pendingDeleteId = null
            hashTargetId != null -> hashTargetId = null
            showDeleteAllConfirm -> showDeleteAllConfirm = false
            !twoPane && detailId != null -> detailId = null
        }
    }
    val permissionLauncher = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        if (granted) showAddDialog = true
        else SnackbarController.show(tr("需要存储权限才能保存到下载目录", "Storage permission is required to save to the download folder"))
    }
    // Android 9 及更早的系统仍需先申请公共下载目录写权限。
    val requestAddDownload: () -> Unit = {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q ||
            ContextCompat.checkSelfPermission(context, Manifest.permission.WRITE_EXTERNAL_STORAGE) ==
            PackageManager.PERMISSION_GRANTED
        ) showAddDialog = true
        else permissionLauncher.launch(Manifest.permission.WRITE_EXTERNAL_STORAGE)
    }
    val onPause: (Long) -> Unit = remember(viewModel) { { viewModel.pause(it) } }
    val onResume: (Long) -> Unit = remember(viewModel) { { viewModel.resume(it) } }
    // 在操作发生时取最新实体，避免使用列表缓存的旧保存路径。
    val onOpen: (Long) -> Unit = remember(viewModel, context) {
        { id ->
            val task = viewModel.tasks.value.firstOrNull { it.id == id }
            if (task != null) openSavedFile(context, task.savePath, task.fileName)
        }
    }
    val onInstall: (Long) -> Unit = remember(viewModel, context, scope) {
        { id ->
            val task = viewModel.tasks.value.firstOrNull { it.id == id }
            if (task != null) {
                val expectedSha256 = TaskTransferPolicies.expectedSha256(task.transferPolicyJson)
                installApk(context, scope, task.savePath, task.fileName, expectedSha256)
            }
        }
    }
    val onDetails: (Long) -> Unit = { detailId = it }
    val onCheckHash: (Long) -> Unit = { hashTargetId = it }
    val onRemove: (Long) -> Unit = {
        // 双栏模式下 detailId 镜像当前选中项；删除确认取消时仍要能恢复详情，
        // 所以只在单列弹窗模式里立即关闭详情。
        if (!twoPane) detailId = null
        pendingDeleteId = it
    }
    val onRenameTask: (Long, String) -> Unit = remember(viewModel) {
        { taskId, newName ->
            viewModel.renameCompletedTask(taskId, newName) { res ->
                res.onSuccess { updated -> SnackbarController.show(tr("已重命名为 $updated", "Renamed to $updated")) }
                    .onFailure { err -> SnackbarController.show(tr("重命名失败：${err.message ?: "未知错误"}", "Rename failed: ${err.message ?: "Unknown error"}")) }
            }
        }
    }
    val onCancelWaitTask: (Long) -> Unit = remember(viewModel) {
        { taskId ->
            viewModel.cancelWaitAndRetry(taskId)
            SnackbarController.show(tr("已取消等待，立即重试", "Wait cancelled, retrying now"))
        }
    }
    val onReplaceTaskLink: (Long, String) -> Unit = remember(viewModel) {
        { taskId, newUrl ->
            viewModel.replaceTaskUrlInPlace(taskId, newUrl) { res ->
                res.onSuccess { SnackbarController.show(tr("已原位换链并从断点续传", "Link replaced and resumed from checkpoint")) }
                    .onFailure { err -> SnackbarController.show(tr("换链失败：${err.message ?: "请检查链接"}", "Link replacement failed: ${err.message ?: "Check the link"}")) }
            }
        }
    }

    DownloadPageContent(
        listItems = listItems,
        tasks = viewModel.tasks,
        stats = viewModel.stats,
        onAdd = requestAddDownload,
        onPause = onPause,
        onResume = onResume,
        onOpen = onOpen,
        onInstall = onInstall,
        onDetails = onDetails,
        onCheckHash = onCheckHash,
        onRemove = onRemove,
        onPauseAll = { viewModel.pauseAll() },
        onResumeAll = { viewModel.resumeAll() },
        onRetryFailed = {
            val count = viewModel.retryFailed()
            if (count > 0) SnackbarController.show(tr("已重新启动 $count 个失败任务", "Restarted $count failed tasks"))
        },
        onDeleteAll = { showDeleteAllConfirm = true },
        onBatchRemove = viewModel::removeBatch,
        onOpenDownloadFolder = { openDownloadFolder(context) },
        modifier = modifier.nestedScroll(scrollBehavior.nestedScrollConnection),
        activeTabRequest = activeTabRequest + localActiveTabRequest,
        onSelectionModeChanged = onSelectionModeChanged,
        escapeRequest = escapeRequest,
        speedSeries = viewModel.speedSeries,
        initialSelectedTaskId = detailId,
        onSelectedTaskChanged = { if (twoPane) detailId = it },
        onRename = onRenameTask,
        onFinishRecording = viewModel::finishRecording,
        terminalDiagnostics = viewModel::terminalDiagnostics,
        retryCooldownUntil = viewModel::retryCooldownUntil,
        onCancelWait = onCancelWaitTask,
        onReplaceLink = onReplaceTaskLink,
    )
    if (showAddDialog) {
        AddDownloadDialog(
            onDismiss = { showAddDialog = false },
            onConfirmBatch = { entries ->
                showAddDialog = false
                entries.forEach { (url, name) -> viewModel.enqueue(url, name) }
                if (entries.size > 1) {
                    SnackbarController.show(tr("已批量添加 ${entries.size} 个下载任务", "Added ${entries.size} download tasks"))
                }
                localActiveTabRequest++
            },
        )
    }
    if (!twoPane) {
        detailId?.let { id ->
            DownloadTaskDetails(
                id, viewModel.tasks, viewModel.stats, viewModel.speedSeries,
                onDismiss = { detailId = null },
                onPause = onPause, onResume = onResume, onOpen = onOpen,
                onInstall = onInstall, onRemove = onRemove,
                onRename = onRenameTask,
                onFinishRecording = viewModel::finishRecording,
                terminalDiagnostics = viewModel::terminalDiagnostics,
                retryCooldownUntil = viewModel::retryCooldownUntil,
                onCancelWait = onCancelWaitTask,
                onReplaceLink = onReplaceTaskLink,
            )
        }
    }
    hashTargetId?.let { id ->
        val target = viewModel.tasks.value.firstOrNull { it.id == id }
        if (target != null && target.savePath.isNotBlank()) {
            FileHashCheckDialog(
                fileName = target.fileName,
                savePath = target.savePath,
                onDismiss = { hashTargetId = null },
            )
        } else {
            LaunchedEffect(id) { hashTargetId = null }
        }
    }
    pendingDeleteId?.let { id ->
        DeleteTaskDialogHost(
            id = id,
            tasks = viewModel.tasks,
            onDismiss = { pendingDeleteId = null },
            onConfirm = { deleteLocal -> pendingDeleteId = null; viewModel.remove(id, deleteLocal) },
        )
    }
    if (showDeleteAllConfirm) {
        DeleteAllConfirmDialog(
            taskCount = listItems.size,
            hasCompletedFile = listItems.any { it.isCompleted && it.hasSavedFile },
            onDismiss = { showDeleteAllConfirm = false },
            onConfirm = { deleteLocal -> showDeleteAllConfirm = false; viewModel.removeAll(deleteLocal) },
        )
    }
}

/** 生产页和截图 Preview 共享此结构；只接收状态与回调，不依赖 ViewModel 或 Room。 */
@Composable
private fun DownloadPageContent(
    listItems: List<DownloadTaskListItem>,
    tasks: StateFlow<List<DownloadTaskEntity>>,
    stats: StateFlow<Map<Long, DownloadStats>>,
    onAdd: () -> Unit,
    onPause: (Long) -> Unit,
    onResume: (Long) -> Unit,
    onOpen: (Long) -> Unit,
    onInstall: (Long) -> Unit,
    onDetails: (Long) -> Unit,
    onRemove: (Long) -> Unit,
    onPauseAll: () -> Unit,
    onResumeAll: () -> Unit,
    onRetryFailed: () -> Unit = {},
    onDeleteAll: () -> Unit,
    onBatchRemove: (List<Long>, Boolean) -> Unit = { _, _ -> },
    onOpenDownloadFolder: () -> Unit = {},
    modifier: Modifier = Modifier,
    initialCompletedTab: Boolean = false,
    activeTabRequest: Int = 0,
    onCheckHash: (Long) -> Unit = {},
    onSelectionModeChanged: (Boolean) -> Unit = {},
    escapeRequest: Int = 0,
    speedSeries: StateFlow<Map<Long, List<Long>>> = EmptyDownloadSpeedSeries,
    initialSelectedTaskId: Long? = null,
    onSelectedTaskChanged: (Long?) -> Unit = {},
    onRename: (Long, String) -> Unit = { _, _ -> },
    onFinishRecording: (Long) -> Unit = {},
    terminalDiagnostics: (Long) -> DownloadDiagnostics? = { null },
    retryCooldownUntil: (Long) -> Long? = { null },
    onCancelWait: (Long) -> Unit = {},
    onReplaceLink: (Long, String) -> Unit = { _, _ -> },
) {
    val ui = LocalUiMetrics.current
    val haptic = LocalHapticFeedback.current
    val twoPane = LocalWindowLayout.current.twoPane
    var handledActiveTabRequest by rememberSaveable { mutableStateOf(0) }
    val pendingActiveSwitch = shouldSwitchToActiveDownloadTab(activeTabRequest, handledActiveTabRequest)
    val pagerState = rememberPagerState(
        initialPage = if (pendingActiveSwitch) 0 else if (initialCompletedTab) 1 else 0,
        pageCount = { 2 },
    )
    val scope = rememberCoroutineScope()
    // 同一快照只建一次索引，任务卡片和目录进度按 ID 读取。
    val tasksById = remember(tasks, scope) {
        tasks.map { list -> list.associateBy { it.id } }
            .flowOn(Dispatchers.Default)
            .stateIn(scope, SharingStarted.WhileSubscribed(), tasks.value.associateBy { it.id })
    }
    var completedTab by rememberSaveable { mutableStateOf(if (pendingActiveSwitch) false else initialCompletedTab) }
    var listFilter by rememberSaveable { mutableStateOf(DownloadListFilter.All) }
    var selectedTaskId by rememberSaveable { mutableStateOf(initialSelectedTaskId) }
    var collapsedFolders by rememberSaveable { mutableStateOf(emptyList<String>()) }
    var selectionMode by rememberSaveable { mutableStateOf(false) }
    var selectedIds by rememberSaveable { mutableStateOf(emptyList<Long>()) }
    var showBatchDeleteConfirm by rememberSaveable { mutableStateOf(false) }
    var showSearch by rememberSaveable { mutableStateOf(false) }
    var searchQuery by rememberSaveable { mutableStateOf("") }
    val filteredListItems = remember(listItems, searchQuery) {
        val kw = searchQuery.trim().lowercase()
        if (kw.isBlank()) listItems
        else listItems.filter { it.fileName.lowercase().contains(kw) }
    }
    // 双栏左栏：搜索范围包含文件名、来源平台与来源主机；筛选在搜索之后再分「全部/进行中/已完成」。
    val twoPaneSearchItems = remember(listItems, searchQuery) {
        listItems.filter { matchesDownloadSearch(it, searchQuery) }
    }
    val twoPaneVisibleItems = remember(twoPaneSearchItems, listFilter) {
        when (listFilter) {
            DownloadListFilter.All -> twoPaneSearchItems
            DownloadListFilter.Active -> twoPaneSearchItems.filter { !it.isCompleted }
            DownloadListFilter.Completed -> twoPaneSearchItems.filter { it.isCompleted }
        }
    }
    val twoPaneAllCount = twoPaneSearchItems.size
    val twoPaneCompletedCount = twoPaneSearchItems.count { it.isCompleted }
    val twoPaneActiveCount = twoPaneAllCount - twoPaneCompletedCount
    val twoPaneVisibleIds = remember(twoPaneVisibleItems) { twoPaneVisibleItems.map { it.id } }
    val selectedSet = remember(selectedIds) { selectedIds.toSet() }
    val currentTabIds = remember(filteredListItems, completedTab) {
        filteredListItems.filter { it.isCompleted == completedTab }.map { it.id }
    }
    val selectionScopeIds = if (twoPane) twoPaneVisibleIds else currentTabIds
    var handledEscapeRequest by remember { mutableStateOf(escapeRequest) }
    LaunchedEffect(escapeRequest) {
        if (escapeRequest == handledEscapeRequest) return@LaunchedEffect
        handledEscapeRequest = escapeRequest
        when {
            showBatchDeleteConfirm -> showBatchDeleteConfirm = false
            selectionMode -> {
                selectionMode = false
                selectedIds = emptyList()
            }
            !twoPane && showSearch -> {
                showSearch = false
                searchQuery = ""
            }
        }
    }
    BackHandler(enabled = !twoPane && showSearch && !selectionMode) {
        showSearch = false
        searchQuery = ""
    }
    BackHandler(enabled = selectionMode) {
        selectionMode = false
        selectedIds = emptyList()
    }
    val currentOnSelectionModeChanged by rememberUpdatedState(onSelectionModeChanged)
    LaunchedEffect(selectionMode) {
        currentOnSelectionModeChanged(selectionMode)
    }
    LaunchedEffect(listItems) {
        val valid = listItems.map { it.id }.toSet()
        val pruned = selectedIds.filter { it in valid }
        if (pruned.size != selectedIds.size) {
            selectedIds = pruned
        }
        if (selectionMode && listItems.isEmpty()) {
            selectionMode = false
        }
    }
    LaunchedEffect(twoPane, selectionScopeIds) {
        if (twoPane) {
            val valid = selectionScopeIds.toSet()
            val pruned = selectedIds.filter { it in valid }
            if (pruned.size != selectedIds.size) {
                selectedIds = pruned
            }
            if (selectionMode && selectionScopeIds.isEmpty()) {
                selectionMode = false
            }
        }
    }
    // 单列弹窗里的任务与双栏选中项互相同步：旋转/拖宽时保持同一个任务，不跳回第一项。
    LaunchedEffect(twoPane, initialSelectedTaskId) {
        if (initialSelectedTaskId != null && (!twoPane || selectedTaskId == null)) {
            selectedTaskId = initialSelectedTaskId
        }
    }
    // 删除/完成/切换筛选后选中项失效时，自动选中当前可见列表的第一项。
    // listItems 为空可能是任务尚未从 Room 加载（进程重建），此时保留还原的选中项，
    // 等数据到达后再校验，避免刚恢复的选中任务被空列表重置成第一项。
    LaunchedEffect(twoPane, twoPaneVisibleIds, listItems) {
        if (twoPane) {
            val next = when {
                twoPaneVisibleIds.isNotEmpty() -> reconcileSelectedDownloadTask(selectedTaskId, twoPaneVisibleIds)
                listItems.isNotEmpty() -> null
                else -> selectedTaskId
            }
            if (next != selectedTaskId) {
                selectedTaskId = next
            }
        }
    }
    LaunchedEffect(twoPane, selectedTaskId) {
        if (twoPane) onSelectedTaskChanged(selectedTaskId)
    }
    val activeListState = rememberLazyListState()
    val completedListState = rememberLazyListState()
    val twoPaneListState = rememberLazyListState()
    // 双栏搜索框常驻；回到单列时若仍有搜索词，自动展开单列搜索框，避免列表被“看不见的条件”过滤。
    LaunchedEffect(twoPane) {
        if (!twoPane && searchQuery.isNotEmpty()) {
            showSearch = true
        }
    }
    LaunchedEffect(listFilter) {
        if (twoPane) twoPaneListState.scrollToItem(0)
    }
    LaunchedEffect(searchQuery) {
        if (showSearch || twoPane) {
            activeListState.scrollToItem(0)
            completedListState.scrollToItem(0)
            twoPaneListState.scrollToItem(0)
        }
    }
    val completedCount = filteredListItems.count { it.isCompleted }
    val activeCount = filteredListItems.size - completedCount
    LaunchedEffect(activeTabRequest) {
        if (shouldSwitchToActiveDownloadTab(activeTabRequest, handledActiveTabRequest)) {
            handledActiveTabRequest = activeTabRequest
            completedTab = false
            listFilter = DownloadListFilter.Active
            if (pagerState.currentPage != 0 || pagerState.targetPage != 0) {
                pagerState.scrollToPage(0)
            }
        }
    }
    LaunchedEffect(pagerState) {
        snapshotFlow { pagerState.currentPage }.collect { page ->
            completedTab = page == 1
        }
    }
    Surface(modifier = modifier.fillMaxSize(), color = MaterialTheme.colorScheme.background) {
        if (twoPane) {
            DownloadTwoPaneContent(
                listItems = twoPaneVisibleItems,
                allCount = twoPaneAllCount,
                activeCount = twoPaneActiveCount,
                completedCount = twoPaneCompletedCount,
                filter = listFilter,
                onFilterChange = { listFilter = it },
                searchQuery = searchQuery,
                onSearchQueryChange = { searchQuery = it },
                selectionMode = selectionMode,
                selectedIds = selectedSet,
                onExitSelection = {
                    selectionMode = false
                    selectedIds = emptyList()
                },
                onStartSelectionMode = {
                    haptic.performHapticFeedback(HapticFeedbackType.Confirm)
                    selectionMode = true
                    selectedIds = emptyList()
                },
                onEnterSelection = { id ->
                    haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                    selectionMode = true
                    if (id !in selectedIds) selectedIds = selectedIds + id
                },
                onToggleSelect = { id ->
                    selectedIds = if (id in selectedIds) selectedIds - id else selectedIds + id
                },
                onToggleSelectAll = {
                    val allSelected = selectionScopeIds.isNotEmpty() && selectionScopeIds.all { it in selectedSet }
                    selectedIds = if (allSelected) {
                        selectedIds.filterNot { it in selectionScopeIds }
                    } else {
                        (selectedIds + selectionScopeIds).distinct()
                    }
                },
                selectedTaskId = selectedTaskId,
                onSelectTask = { selectedTaskId = it },
                collapsedFolders = collapsedFolders,
                onToggleFolder = { folder ->
                    collapsedFolders = if (folder in collapsedFolders) {
                        collapsedFolders - folder
                    } else {
                        collapsedFolders + folder
                    }
                },
                listState = twoPaneListState,
                tasks = tasks,
                tasksById = tasksById,
                stats = stats,
                speedSeries = speedSeries,
                onAdd = onAdd,
                onPause = onPause,
                onResume = onResume,
                onOpen = onOpen,
                onInstall = onInstall,
                onRemove = onRemove,
                onCheckHash = onCheckHash,
                onOpenDownloadFolder = onOpenDownloadFolder,
                onPauseAll = onPauseAll,
                onResumeAll = onResumeAll,
                onRetryFailed = onRetryFailed,
                onDeleteAll = onDeleteAll,
                onShowBatchDelete = { showBatchDeleteConfirm = true },
                onRename = onRename,
                onFinishRecording = onFinishRecording,
                terminalDiagnostics = terminalDiagnostics,
                retryCooldownUntil = retryCooldownUntil,
                onCancelWait = onCancelWait,
                onReplaceLink = onReplaceLink,
                modifier = Modifier.fillMaxSize(),
            )
        } else {
        Column(Modifier.fillMaxSize()) {
            if (selectionMode) {
                DownloadSelectionHeader(
                    selectedCount = selectedIds.size,
                    allSelected = currentTabIds.isNotEmpty() && currentTabIds.all { it in selectedSet },
                    canSelectAll = currentTabIds.isNotEmpty(),
                    onExit = {
                        selectionMode = false
                        selectedIds = emptyList()
                    },
                    onToggleSelectAll = {
                        val allSelected = currentTabIds.isNotEmpty() && currentTabIds.all { it in selectedSet }
                        selectedIds = if (allSelected) {
                            selectedIds.filterNot { it in currentTabIds }
                        } else {
                            (selectedIds + currentTabIds).distinct()
                        }
                    },
                )
            } else {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = ui.space(14.dp), vertical = ui.space(4.dp)),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(12.dp),
                ) {
                    DownloadTabs(
                        completedTab = completedTab,
                        activeCount = activeCount,
                        completedCount = completedCount,
                        onSelect = { completed ->
                            haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                            scope.launch {
                                // Miuix 规范：两页切换使用约 300ms 的缓入缓出，而不是弹簧。
                                pagerState.animateScrollToPage(
                                    page = if (completed) 1 else 0,
                                    animationSpec = tween(300, easing = FastOutSlowInEasing),
                                )
                            }
                        },
                        modifier = Modifier.weight(1f),
                    )
                    top.yukonga.miuix.kmp.basic.FloatingActionButton(
                        onClick = {
                            haptic.performHapticFeedback(HapticFeedbackType.Confirm)
                            onAdd()
                        },
                        modifier = Modifier.size(48.dp),
                        minWidth = 48.dp,
                        minHeight = 48.dp,
                    ) {
                        Icon(
                            Icons.Filled.Add,
                            contentDescription = tr("添加下载任务", "Add download"),
                            tint = top.yukonga.miuix.kmp.theme.MiuixTheme.colorScheme.onPrimary,
                        )
                    }
                }
                HorizontalDivider(color = MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.55f))
                AnimatedVisibility(
                    visible = showSearch,
                    enter = fadeIn(effectsDefault()) + expandVertically(spatialDefault()),
                    exit = fadeOut(effectsFast()) + shrinkVertically(spatialFast()),
                ) {
                    DownloadSearchField(
                        value = searchQuery,
                        onValueChange = { searchQuery = it },
                        onClose = {
                            showSearch = false
                            searchQuery = ""
                        },
                        showCloseWhenEmpty = true,
                        placeholder = tr("按文件名搜索下载任务…", "Search downloads by file name…"),
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(horizontal = ui.space(14.dp), vertical = ui.space(4.dp)),
                    )
                }
            }
            HorizontalPager(
                state = pagerState,
                modifier = Modifier.weight(1f).fillMaxWidth(),
                key = { it },
                overscrollEffect = null,
            ) {
                val pageCompleted = it == 1
                DownloadTaskPage(
                    listItems = filteredListItems,
                    showSearch = showSearch,
                    onSearch = {
                        showSearch = !showSearch
                        if (!showSearch) searchQuery = ""
                    },
                    onFolder = onOpenDownloadFolder,
                    completedTab = pageCompleted,
                    listState = if (pageCompleted) completedListState else activeListState,
                    collapsedFolders = collapsedFolders,
                    tasksById = tasksById,
                    stats = stats,
                    activeCount = activeCount,
                    completedCount = completedCount,
                    selectionMode = selectionMode,
                    selectedIds = selectedSet,
                    onEnterSelection = { id ->
                        haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                        selectionMode = true
                        if (id !in selectedIds) selectedIds = selectedIds + id
                    },
                    onStartSelectionMode = {
                        haptic.performHapticFeedback(HapticFeedbackType.Confirm)
                        selectionMode = true
                        selectedIds = emptyList()
                    },
                    onToggleSelect = { id ->
                        selectedIds = if (id in selectedIds) selectedIds - id else selectedIds + id
                    },
                    onToggleFolder = { folder ->
                        collapsedFolders = if (folder in collapsedFolders) {
                            collapsedFolders - folder
                        } else {
                            collapsedFolders + folder
                        }
                    },
                    onSwitchTab = {
                        scope.launch {
                            pagerState.animateScrollToPage(
                                page = if (pageCompleted) 0 else 1,
                                animationSpec = tween(300, easing = FastOutSlowInEasing),
                            )
                        }
                    },
                    onAdd = onAdd,
                    onPause = onPause,
                    onResume = onResume,
                    onOpen = onOpen,
                    onInstall = onInstall,
                    onDetails = onDetails,
                    onCheckHash = onCheckHash,
                    onRemove = onRemove,
                    onPauseAll = onPauseAll,
                    onResumeAll = onResumeAll,
                    onRetryFailed = onRetryFailed,
                    onDeleteAll = onDeleteAll,
                )
            }
            AnimatedVisibility(
                visible = selectionMode,
                enter = fadeIn(effectsDefault()) + expandVertically(spatialDefault()),
                exit = fadeOut(effectsFast()) + shrinkVertically(spatialFast()),
            ) {
                val selectedItems = listItems.filter { it.id in selectedSet }
                val activeSelected = selectedItems.filter { it.isActive }.map { it.id }
                val pausedSelected = selectedItems.filter { it.status == DownloadTaskEntity.STATUS_PAUSED }.map { it.id }
                val failedSelected = selectedItems.filter { it.status == DownloadTaskEntity.STATUS_FAILED }.map { it.id }
                DownloadMultiSelectBottomBar(
                    selectedCount = selectedItems.size,
                    activeCount = activeSelected.size,
                    pausedCount = pausedSelected.size,
                    failedCount = failedSelected.size,
                    onBatchPause = { activeSelected.forEach(onPause) },
                    onBatchResume = { pausedSelected.forEach(onResume) },
                    onBatchRetry = { failedSelected.forEach(onResume) },
                    onBatchDelete = { showBatchDeleteConfirm = true },
                )
            }
        }
        }
    }
    if (showBatchDeleteConfirm && selectedIds.isNotEmpty()) {
        val selectedItems = listItems.filter { it.id in selectedSet }
        val hasCompletedFile = selectedItems.any { it.isCompleted && it.hasSavedFile }
        BatchDeleteConfirmDialog(
            count = selectedItems.size,
            hasCompletedFile = hasCompletedFile,
            onDismiss = { showBatchDeleteConfirm = false },
            onConfirm = { deleteLocal ->
                showBatchDeleteConfirm = false
                onBatchRemove(selectedIds.toList(), deleteLocal)
                selectionMode = false
                selectedIds = emptyList()
            },
        )
    }
}

@Composable
private fun DownloadSelectionHeader(
    selectedCount: Int,
    allSelected: Boolean,
    canSelectAll: Boolean,
    onExit: () -> Unit,
    onToggleSelectAll: () -> Unit,
) {
    val ui = LocalUiMetrics.current
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = ui.space(8.dp), vertical = ui.space(4.dp)),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(4.dp),
    ) {
        IconButton(
            onClick = onExit,
            modifier = Modifier.size(48.dp),
        ) {
            Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = tr("退出多选", "Exit multi-select"))
        }
        Column(modifier = Modifier.weight(1f)) {
            Text(
                text = tr("已选 $selectedCount 项", "$selectedCount selected"),
                style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.Medium,
            )
            Text(
                text = if (allSelected) tr("当前列表已全选", "All items on this list selected") else tr("点击或勾选任务进行批量操作", "Tap or check tasks for batch actions"),
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
        }
        TextButton(
            enabled = canSelectAll,
            onClick = onToggleSelectAll,
        ) {
            Text(if (allSelected) tr("取消全选", "Deselect all") else tr("全选", "Select all"))
        }
    }
}

@Composable
private fun DownloadSearchField(
    value: String,
    onValueChange: (String) -> Unit,
    onClose: (() -> Unit)?,
    modifier: Modifier = Modifier,
    showCloseWhenEmpty: Boolean = true,
    placeholder: String = tr("搜索文件名、来源或链接", "Search name, source or link"),
) {
    val showTrailing = showCloseWhenEmpty || value.isNotEmpty()
    val trailingIcon: (@Composable () -> Unit)? = if (showTrailing) {
        {
            IconButton(onClick = {
                if (value.isEmpty()) onClose?.invoke() else onValueChange("")
            }) {
                Icon(
                    Icons.Filled.Close,
                    contentDescription = if (value.isEmpty()) tr("关闭搜索", "Close search") else tr("清空搜索", "Clear search"),
                )
            }
        }
    } else {
        null
    }
    OutlinedTextField(
        value = value,
        onValueChange = onValueChange,
        modifier = modifier,
        placeholder = { Text(placeholder) },
        leadingIcon = { Icon(Icons.Outlined.Search, contentDescription = null) },
        trailingIcon = trailingIcon,
        singleLine = true,
        shape = RoundedCornerShape(14.dp),
    )
}

@Composable
private fun DownloadTaskPage(
    showSearch: Boolean,
    onSearch: () -> Unit,
    onFolder: () -> Unit,
    listItems: List<DownloadTaskListItem>,
    completedTab: Boolean,
    listState: androidx.compose.foundation.lazy.LazyListState,
    collapsedFolders: List<String>,
    tasksById: StateFlow<Map<Long, DownloadTaskEntity>>,
    stats: StateFlow<Map<Long, DownloadStats>>,
    activeCount: Int,
    completedCount: Int,
    selectionMode: Boolean,
    selectedIds: Set<Long>,
    onEnterSelection: (Long) -> Unit,
    onStartSelectionMode: () -> Unit,
    onToggleSelect: (Long) -> Unit,
    onToggleFolder: (String) -> Unit,
    onSwitchTab: () -> Unit,
    onAdd: () -> Unit,
    onPause: (Long) -> Unit,
    onResume: (Long) -> Unit,
    onOpen: (Long) -> Unit,
    onInstall: (Long) -> Unit,
    onDetails: (Long) -> Unit,
    onRemove: (Long) -> Unit,
    onPauseAll: () -> Unit,
    onResumeAll: () -> Unit,
    onRetryFailed: () -> Unit = {},
    onDeleteAll: () -> Unit,
    onCheckHash: (Long) -> Unit = {},
) {
    val ui = LocalUiMetrics.current
    val bottomClearance = LocalBottomBarClearance.current
    val (rootTasks, folderGroups) = remember(listItems, completedTab) {
        val visible = listItems.filter { it.isCompleted == completedTab }
        val (folders, roots) = visible.partition { it.fileName.contains('/') }
        roots to folders.groupBy { it.fileName.substringBefore('/') }
    }
    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        state = listState,
        contentPadding = PaddingValues(
            start = ui.space(14.dp), end = ui.space(14.dp),
            top = ui.space(4.dp), bottom = ui.space(bottomClearance),
        ),
        verticalArrangement = Arrangement.spacedBy(if (completedTab) ui.space(8.dp) else ui.space(10.dp)),
    ) {
        if (!selectionMode || listItems.isNotEmpty()) {
            item(key = "download_overview", contentType = "overview") {
                DownloadOverview(
                    showSearch = showSearch, onSearch = onSearch, onFolder = onFolder,
                    listItems = listItems,
                    completedTab = completedTab,
                    stats = stats,
                    selectionMode = selectionMode,
                    onStartSelectionMode = onStartSelectionMode,
                    onPauseAll = onPauseAll,
                    onResumeAll = onResumeAll,
                    onRetryFailed = onRetryFailed,
                    onDeleteAll = onDeleteAll,
                )
            }
        }
        if (rootTasks.isEmpty() && folderGroups.isEmpty()) {
            item(key = "download_empty", contentType = "empty") {
                EmptyDownloadState(
                    completedTab = completedTab,
                    hasOtherTasks = if (completedTab) activeCount > 0 else completedCount > 0,
                    onSwitchTab = onSwitchTab,
                    onAdd = onAdd,
                )
            }
        }
        items(rootTasks, key = { "download:${it.id}" }, contentType = { "task" }) { task ->
            SelectableDownloadTaskWrapper(
                selectionMode = selectionMode,
                selected = task.id in selectedIds,
                onDetailsClick = { onDetails(task.id) },
                onEnterSelection = { onEnterSelection(task.id) },
                onToggleSelect = { onToggleSelect(task.id) },
                modifier = Modifier.animateItem(
                    fadeInSpec = null, fadeOutSpec = null, placementSpec = spatialDefault(),
                ),
            ) {
                DownloadTaskItem(
                    item = task, tasksById = tasksById, stats = stats,
                    onPause = onPause, onResume = onResume, onOpen = onOpen,
                    onInstall = onInstall, onDetails = onDetails, onRemove = onRemove,
                    onCheckHash = onCheckHash,
                )
            }
        }
        folderGroups.forEach { (folder, children) ->
            val expanded = folder !in collapsedFolders
            item(key = "folder:$folder", contentType = "folder") {
                DownloadFolderHeader(
                    folder = folder, children = children, tasksById = tasksById, expanded = expanded,
                    onToggle = { onToggleFolder(folder) },
                    modifier = Modifier.animateItem(
                        fadeInSpec = null, fadeOutSpec = null, placementSpec = spatialDefault(),
                    ),
                )
            }
            if (expanded) {
                // 子任务独立懒加载；展开大目录也不一次性组合全部任务。
                items(children, key = { "download:${it.id}" }, contentType = { "task" }) { task ->
                    SelectableDownloadTaskWrapper(
                        selectionMode = selectionMode,
                        selected = task.id in selectedIds,
                        onDetailsClick = { onDetails(task.id) },
                    onEnterSelection = { onEnterSelection(task.id) },
                        onToggleSelect = { onToggleSelect(task.id) },
                        modifier = Modifier.animateItem(
                            fadeInSpec = null, fadeOutSpec = null, placementSpec = spatialDefault(),
                        ),
                    ) {
                        DownloadTaskItem(
                            item = task, tasksById = tasksById, stats = stats,
                            onPause = onPause, onResume = onResume, onOpen = onOpen,
                            onInstall = onInstall, onDetails = onDetails, onRemove = onRemove,
                            inFolder = true,
                            onCheckHash = onCheckHash,
                        )
                    }
                }
            }
        }
    }
}

@OptIn(ExperimentalFoundationApi::class)
@Composable
private fun SelectableDownloadTaskWrapper(
    selectionMode: Boolean,
    selected: Boolean,
    onDetailsClick: () -> Unit,
    onEnterSelection: () -> Unit,
    onToggleSelect: () -> Unit,
    modifier: Modifier = Modifier,
    content: @Composable () -> Unit,
) {
    Row(
        modifier = modifier
            .fillMaxWidth()
            .combinedClickable(
                onClick = { if (selectionMode) onToggleSelect() else onDetailsClick() },
                onClickLabel = if (selectionMode) tr("切换选择", "Toggle selection") else tr("查看任务详情", "View task details"),
                onLongClick = { if (!selectionMode) onEnterSelection() else onToggleSelect() },
            ),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        AnimatedVisibility(visible = selectionMode) {
            Checkbox(
                checked = selected,
                onCheckedChange = { onToggleSelect() },
                modifier = Modifier.padding(end = 4.dp),
            )
        }
        Box(modifier = Modifier.weight(1f)) {
            content()
            if (selectionMode) {
                // 多选态拦截子项内部按钮点击，整张卡片单击直接切换勾选状态
                Box(
                    modifier = Modifier
                        .matchParentSize()
                        .clickable(onClick = onToggleSelect),
                )
            }
        }
    }
}

// ---------------------------------------------------------------------------
// 平板 Expanded 双栏：左任务列表 + 右任务详情
// ---------------------------------------------------------------------------

@Composable
private fun DownloadTwoPaneContent(
    listItems: List<DownloadTaskListItem>,
    allCount: Int,
    activeCount: Int,
    completedCount: Int,
    filter: DownloadListFilter,
    onFilterChange: (DownloadListFilter) -> Unit,
    searchQuery: String,
    onSearchQueryChange: (String) -> Unit,
    selectionMode: Boolean,
    selectedIds: Set<Long>,
    onExitSelection: () -> Unit,
    onStartSelectionMode: () -> Unit,
    onEnterSelection: (Long) -> Unit,
    onToggleSelect: (Long) -> Unit,
    onToggleSelectAll: () -> Unit,
    selectedTaskId: Long?,
    onSelectTask: (Long) -> Unit,
    collapsedFolders: List<String>,
    onToggleFolder: (String) -> Unit,
    listState: androidx.compose.foundation.lazy.LazyListState,
    tasks: StateFlow<List<DownloadTaskEntity>>,
    tasksById: StateFlow<Map<Long, DownloadTaskEntity>>,
    stats: StateFlow<Map<Long, DownloadStats>>,
    speedSeries: StateFlow<Map<Long, List<Long>>>,
    onAdd: () -> Unit,
    onPause: (Long) -> Unit,
    onResume: (Long) -> Unit,
    onOpen: (Long) -> Unit,
    onInstall: (Long) -> Unit,
    onRemove: (Long) -> Unit,
    onCheckHash: (Long) -> Unit,
    onOpenDownloadFolder: () -> Unit,
    onPauseAll: () -> Unit,
    onResumeAll: () -> Unit,
    onRetryFailed: () -> Unit,
    onDeleteAll: () -> Unit,
    onShowBatchDelete: () -> Unit,
    onRename: (Long, String) -> Unit,
    onFinishRecording: (Long) -> Unit,
    terminalDiagnostics: (Long) -> DownloadDiagnostics?,
    retryCooldownUntil: (Long) -> Long?,
    onCancelWait: (Long) -> Unit,
    onReplaceLink: (Long, String) -> Unit,
    modifier: Modifier = Modifier,
) {
    val ui = LocalUiMetrics.current
    val layout = LocalWindowLayout.current
    val hingeSpec = twoPaneHingeSpec(
        layout = layout,
        preferredLeftWidth = 340.dp,
        minLeftWidth = 280.dp,
        maxLeftWidth = 400.dp,
    )
    val dark = MaterialTheme.colorScheme.background.luminance() < 0.5f
    val paneColor = if (dark) MaterialTheme.colorScheme.surfaceContainerLow else MaterialTheme.colorScheme.surfaceContainerLowest
    val dividerColor = MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.55f)
    val selectedItems = listItems.filter { it.id in selectedIds }
    val activeSelected = selectedItems.filter { it.isActive }.map { it.id }
    val pausedSelected = selectedItems.filter { it.status == DownloadTaskEntity.STATUS_PAUSED }.map { it.id }
    val failedSelected = selectedItems.filter { it.status == DownloadTaskEntity.STATUS_FAILED }.map { it.id }
    val allSelected = listItems.isNotEmpty() && listItems.all { it.id in selectedIds }
    Row(
        modifier = modifier.padding(horizontal = ui.space(12.dp), vertical = ui.space(8.dp)),
        horizontalArrangement = Arrangement.spacedBy(ui.space(12.dp)),
    ) {
        Surface(
            modifier = Modifier.width(hingeSpec.leftWidth).fillMaxHeight(),
            shape = RoundedCornerShape(20.dp),
            color = paneColor,
            border = BorderStroke(1.dp, dividerColor),
        ) {
            Column(Modifier.fillMaxSize()) {
                if (selectionMode) {
                    DownloadSelectionHeader(
                        selectedCount = selectedIds.size,
                        allSelected = allSelected,
                        canSelectAll = listItems.isNotEmpty(),
                        onExit = onExitSelection,
                        onToggleSelectAll = onToggleSelectAll,
                    )
                    HorizontalDivider(color = dividerColor)
                } else {
                    DownloadTwoPaneHeader(
                        allCount = allCount,
                        activeCount = activeCount,
                        completedCount = completedCount,
                        filter = filter,
                        onFilterChange = onFilterChange,
                        searchQuery = searchQuery,
                        onSearchQueryChange = onSearchQueryChange,
                        listItems = listItems,
                        onAdd = onAdd,
                        onStartSelectionMode = onStartSelectionMode,
                        onPauseAll = onPauseAll,
                        onResumeAll = onResumeAll,
                        onRetryFailed = onRetryFailed,
                        onDeleteAll = onDeleteAll,
                    )
                }
                Box(Modifier.weight(1f).fillMaxWidth()) {
                    DownloadTwoPaneTaskList(
                        listItems = listItems,
                        filter = filter,
                        listState = listState,
                        collapsedFolders = collapsedFolders,
                        tasksById = tasksById,
                        stats = stats,
                        selectionMode = selectionMode,
                        selectedIds = selectedIds,
                        selectedTaskId = selectedTaskId,
                        onSelectTask = onSelectTask,
                        onEnterSelection = onEnterSelection,
                        onToggleSelect = onToggleSelect,
                        onToggleFolder = onToggleFolder,
                        onSwitchFilter = {
                            onFilterChange(
                                if (filter == DownloadListFilter.Completed) DownloadListFilter.Active else DownloadListFilter.Completed
                            )
                        },
                        hasOtherTasks = if (filter == DownloadListFilter.Completed) activeCount > 0 else completedCount > 0,
                        onAdd = onAdd,
                        onPause = onPause,
                        onResume = onResume,
                        onOpen = onOpen,
                        onInstall = onInstall,
                        onRemove = onRemove,
                        onCheckHash = onCheckHash,
                    )
                }
                if (selectionMode) {
                    DownloadMultiSelectBottomBar(
                        selectedCount = selectedItems.size,
                        activeCount = activeSelected.size,
                        pausedCount = pausedSelected.size,
                        failedCount = failedSelected.size,
                        onBatchPause = { activeSelected.forEach(onPause) },
                        onBatchResume = { pausedSelected.forEach(onResume) },
                        onBatchRetry = { failedSelected.forEach(onResume) },
                        onBatchDelete = onShowBatchDelete,
                    )
                }
            }
        }
        if (hingeSpec.addSpacer) {
            Spacer(Modifier.width(hingeSpec.spacerBeforeDivider))
        }
        VerticalDivider(modifier = Modifier.fillMaxHeight(), color = dividerColor)
        DownloadTaskDetailPane(
            selectedTaskId = selectedTaskId,
            tasks = tasks,
            stats = stats,
            speedSeries = speedSeries,
            onPause = onPause,
            onResume = onResume,
            onOpen = onOpen,
            onInstall = onInstall,
            onRemove = onRemove,
            onOpenDownloadFolder = onOpenDownloadFolder,
            onRename = onRename,
            onFinishRecording = onFinishRecording,
            terminalDiagnostics = terminalDiagnostics,
            retryCooldownUntil = retryCooldownUntil,
            onCancelWait = onCancelWait,
            onReplaceLink = onReplaceLink,
            modifier = Modifier.weight(1f).fillMaxHeight(),
        )
    }
}

@Composable
private fun DownloadTwoPaneHeader(
    allCount: Int,
    activeCount: Int,
    completedCount: Int,
    filter: DownloadListFilter,
    onFilterChange: (DownloadListFilter) -> Unit,
    searchQuery: String,
    onSearchQueryChange: (String) -> Unit,
    listItems: List<DownloadTaskListItem>,
    onAdd: () -> Unit,
    onStartSelectionMode: () -> Unit,
    onPauseAll: () -> Unit,
    onResumeAll: () -> Unit,
    onRetryFailed: () -> Unit,
    onDeleteAll: () -> Unit,
) {
    var showActions by remember { mutableStateOf(false) }
    val downloading = listItems.count { it.status == DownloadTaskEntity.STATUS_DOWNLOADING }
    val pending = listItems.count { it.status == DownloadTaskEntity.STATUS_PENDING }
    val paused = listItems.count { it.status == DownloadTaskEntity.STATUS_PAUSED }
    val failed = listItems.count { it.status == DownloadTaskEntity.STATUS_FAILED }
    val hasItems = listItems.isNotEmpty()
    Column(Modifier.fillMaxWidth()) {
        Row(
            modifier = Modifier.fillMaxWidth().padding(start = 12.dp, end = 12.dp, top = 12.dp),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            DownloadFilterChip(
                filter = DownloadListFilter.All,
                current = filter,
                count = allCount,
                onClick = onFilterChange,
                modifier = Modifier.weight(1f),
            )
            DownloadFilterChip(
                filter = DownloadListFilter.Active,
                current = filter,
                count = activeCount,
                onClick = onFilterChange,
                modifier = Modifier.weight(1f),
            )
            DownloadFilterChip(
                filter = DownloadListFilter.Completed,
                current = filter,
                count = completedCount,
                onClick = onFilterChange,
                modifier = Modifier.weight(1f),
            )
        }
        Row(
            modifier = Modifier.fillMaxWidth().padding(horizontal = 12.dp, vertical = 8.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(4.dp),
        ) {
            DownloadSearchField(
                value = searchQuery,
                onValueChange = onSearchQueryChange,
                onClose = null,
                showCloseWhenEmpty = false,
                modifier = Modifier.weight(1f),
            )
            FilledIconButton(
                onClick = onAdd,
                modifier = Modifier.size(44.dp),
            ) {
                Icon(
                    Icons.Filled.Add,
                    contentDescription = tr("添加下载任务", "Add download"),
                    modifier = Modifier.size(20.dp),
                )
            }
            Box {
                IconButton(
                    onClick = { showActions = true },
                    modifier = Modifier.size(44.dp),
                ) {
                    Icon(
                        Icons.Outlined.MoreVert,
                        contentDescription = tr("批量操作", "Batch actions"),
                        tint = MaterialTheme.colorScheme.onSurfaceVariant,
                    )
                }
                DropdownMenu(expanded = showActions, onDismissRequest = { showActions = false }) {
                    if (hasItems) {
                        DropdownMenuItem(
                            text = { Text(tr("多选批量操作", "Batch actions")) },
                            onClick = {
                                showActions = false
                                onStartSelectionMode()
                            },
                        )
                    }
                    if (downloading + pending > 0) {
                        DropdownMenuItem(
                            text = { Text(tr("全部暂停", "Pause all")) },
                            onClick = {
                                showActions = false
                                onPauseAll()
                            },
                        )
                    }
                    if (failed > 0) {
                        DropdownMenuItem(
                            text = { Text(tr("仅重试失败任务 ($failed)", "Retry failed only ($failed)")) },
                            onClick = {
                                showActions = false
                                onRetryFailed()
                            },
                        )
                    }
                    if (paused + failed > 0) {
                        DropdownMenuItem(
                            text = { Text(tr("全部开始", "Start all")) },
                            onClick = {
                                showActions = false
                                onResumeAll()
                            },
                        )
                    }
                    DropdownMenuItem(
                        text = { Text(tr("删除全部任务", "Delete all tasks")) },
                        onClick = {
                            showActions = false
                            onDeleteAll()
                        },
                    )
                }
            }
        }
        HorizontalDivider(color = MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.55f))
    }
}

@Composable
private fun DownloadFilterChip(
    filter: DownloadListFilter,
    current: DownloadListFilter,
    count: Int,
    onClick: (DownloadListFilter) -> Unit,
    modifier: Modifier = Modifier,
) {
    FilterChip(
        selected = filter == current,
        onClick = { onClick(filter) },
        modifier = modifier,
        label = {
            Text(
                text = "${tr(filter.zhLabel, filter.enLabel)} $count",
                maxLines = 1,
                softWrap = false,
                overflow = TextOverflow.Ellipsis,
                style = MaterialTheme.typography.labelMedium,
            )
        },
    )
}

@OptIn(ExperimentalFoundationApi::class)
@Composable
private fun DownloadTwoPaneTaskList(
    listItems: List<DownloadTaskListItem>,
    filter: DownloadListFilter,
    listState: androidx.compose.foundation.lazy.LazyListState,
    collapsedFolders: List<String>,
    tasksById: StateFlow<Map<Long, DownloadTaskEntity>>,
    stats: StateFlow<Map<Long, DownloadStats>>,
    selectionMode: Boolean,
    selectedIds: Set<Long>,
    selectedTaskId: Long?,
    onSelectTask: (Long) -> Unit,
    onEnterSelection: (Long) -> Unit,
    onToggleSelect: (Long) -> Unit,
    onToggleFolder: (String) -> Unit,
    onSwitchFilter: () -> Unit,
    hasOtherTasks: Boolean,
    onAdd: () -> Unit,
    onPause: (Long) -> Unit,
    onResume: (Long) -> Unit,
    onOpen: (Long) -> Unit,
    onInstall: (Long) -> Unit,
    onRemove: (Long) -> Unit,
    onCheckHash: (Long) -> Unit,
) {
    val ui = LocalUiMetrics.current
    val bottomClearance = LocalBottomBarClearance.current
    val (rootTasks, folderGroups) = remember(listItems) {
        val (folders, roots) = listItems.partition { it.fileName.contains('/') }
        roots to folders.groupBy { it.fileName.substringBefore('/') }
    }
    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        state = listState,
        contentPadding = PaddingValues(
            start = ui.space(12.dp), end = ui.space(12.dp),
            top = ui.space(4.dp), bottom = ui.space(bottomClearance),
        ),
        verticalArrangement = Arrangement.spacedBy(ui.space(10.dp)),
    ) {
        if (rootTasks.isEmpty() && folderGroups.isEmpty()) {
            item(key = "two_pane_empty", contentType = "empty") {
                EmptyDownloadState(
                    completedTab = filter == DownloadListFilter.Completed,
                    hasOtherTasks = hasOtherTasks,
                    onSwitchTab = onSwitchFilter,
                    onAdd = onAdd,
                )
            }
        }
        items(rootTasks, key = { "download:${it.id}" }, contentType = { "task" }) { task ->
            SelectableDownloadTaskWrapper(
                selectionMode = selectionMode,
                selected = task.id in selectedIds,
                onDetailsClick = { onSelectTask(task.id) },
                onEnterSelection = { onEnterSelection(task.id) },
                onToggleSelect = { onToggleSelect(task.id) },
                modifier = Modifier.animateItem(
                    fadeInSpec = null, fadeOutSpec = null, placementSpec = spatialDefault(),
                ),
            ) {
                DownloadTaskItem(
                    item = task, tasksById = tasksById, stats = stats,
                    onPause = onPause, onResume = onResume, onOpen = onOpen,
                    onInstall = onInstall, onDetails = onSelectTask, onRemove = onRemove,
                    onCheckHash = onCheckHash,
                    selected = task.id == selectedTaskId,
                )
            }
        }
        folderGroups.forEach { (folder, children) ->
            val expanded = folder !in collapsedFolders
            item(key = "folder:$folder", contentType = "folder") {
                DownloadFolderHeader(
                    folder = folder, children = children, tasksById = tasksById, expanded = expanded,
                    onToggle = { onToggleFolder(folder) },
                    modifier = Modifier.animateItem(
                        fadeInSpec = null, fadeOutSpec = null, placementSpec = spatialDefault(),
                    ),
                )
            }
            if (expanded) {
                items(children, key = { "download:${it.id}" }, contentType = { "task" }) { task ->
                    SelectableDownloadTaskWrapper(
                        selectionMode = selectionMode,
                        selected = task.id in selectedIds,
                        onDetailsClick = { onSelectTask(task.id) },
                        onEnterSelection = { onEnterSelection(task.id) },
                        onToggleSelect = { onToggleSelect(task.id) },
                        modifier = Modifier.animateItem(
                            fadeInSpec = null, fadeOutSpec = null, placementSpec = spatialDefault(),
                        ),
                    ) {
                        DownloadTaskItem(
                            item = task, tasksById = tasksById, stats = stats,
                            onPause = onPause, onResume = onResume, onOpen = onOpen,
                            onInstall = onInstall, onDetails = onSelectTask, onRemove = onRemove,
                            inFolder = true,
                            onCheckHash = onCheckHash,
                            selected = task.id == selectedTaskId,
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun DownloadTaskDetailPane(
    selectedTaskId: Long?,
    tasks: StateFlow<List<DownloadTaskEntity>>,
    stats: StateFlow<Map<Long, DownloadStats>>,
    speedSeries: StateFlow<Map<Long, List<Long>>>,
    onPause: (Long) -> Unit,
    onResume: (Long) -> Unit,
    onOpen: (Long) -> Unit,
    onInstall: (Long) -> Unit,
    onRemove: (Long) -> Unit,
    onOpenDownloadFolder: () -> Unit,
    onRename: (Long, String) -> Unit,
    onFinishRecording: (Long) -> Unit,
    terminalDiagnostics: (Long) -> DownloadDiagnostics?,
    retryCooldownUntil: (Long) -> Long?,
    onCancelWait: (Long) -> Unit,
    onReplaceLink: (Long, String) -> Unit,
    modifier: Modifier = Modifier,
) {
    val taskFlow = remember(tasks, selectedTaskId) {
        tasks.map { list -> selectedTaskId?.let { id -> list.firstOrNull { it.id == id } } }.distinctUntilChanged()
    }
    val task by taskFlow.collectAsStateWithLifecycle(
        initialValue = selectedTaskId?.let { id -> tasks.value.firstOrNull { it.id == id } },
    )
    val dark = MaterialTheme.colorScheme.background.luminance() < 0.5f
    val paneColor = if (dark) MaterialTheme.colorScheme.surfaceContainerLow else MaterialTheme.colorScheme.surfaceContainerLowest
    Surface(
        modifier = modifier,
        shape = RoundedCornerShape(20.dp),
        color = paneColor,
        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.55f)),
    ) {
        val current = task
        if (current == null) {
            DownloadDetailPlaceholder()
        } else {
            DownloadTaskDetailPaneBody(
                current = current,
                stats = stats,
                speedSeries = speedSeries,
                onPause = onPause,
                onResume = onResume,
                onOpen = onOpen,
                onInstall = onInstall,
                onRemove = onRemove,
                onOpenDownloadFolder = onOpenDownloadFolder,
                onRename = onRename,
                onFinishRecording = onFinishRecording,
                terminalDiagnostics = terminalDiagnostics,
                retryCooldownUntil = retryCooldownUntil,
                onCancelWait = onCancelWait,
                onReplaceLink = onReplaceLink,
            )
        }
    }
}

@Composable
private fun DownloadDetailPlaceholder() {
    Column(
        modifier = Modifier.fillMaxSize().padding(24.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center,
    ) {
        Icon(
            Icons.Outlined.Download,
            contentDescription = null,
            tint = MaterialTheme.colorScheme.primary,
            modifier = Modifier.size(40.dp),
        )
        Spacer(Modifier.height(12.dp))
        Text(
            text = tr("选择一个下载任务查看详情", "Select a download to view details"),
            style = MaterialTheme.typography.titleMedium,
        )
        Spacer(Modifier.height(4.dp))
        Text(
            text = tr("在左侧列表中点选任务，可查看实时进度、连接数、保存位置与快捷操作。", "Pick a task on the left to see live progress, connections, save location and quick actions."),
            style = MaterialTheme.typography.bodyMedium,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            textAlign = TextAlign.Center,
        )
    }
}

@Composable
private fun DownloadTaskDetailPaneBody(
    current: DownloadTaskEntity,
    stats: StateFlow<Map<Long, DownloadStats>>,
    speedSeries: StateFlow<Map<Long, List<Long>>>,
    onPause: (Long) -> Unit,
    onResume: (Long) -> Unit,
    onOpen: (Long) -> Unit,
    onInstall: (Long) -> Unit,
    onRemove: (Long) -> Unit,
    onOpenDownloadFolder: () -> Unit,
    onRename: (Long, String) -> Unit,
    onFinishRecording: (Long) -> Unit,
    terminalDiagnostics: (Long) -> DownloadDiagnostics?,
    retryCooldownUntil: (Long) -> Long?,
    onCancelWait: (Long) -> Unit,
    onReplaceLink: (Long, String) -> Unit,
) {
    val ui = LocalUiMetrics.current
    val dark = MaterialTheme.colorScheme.background.luminance() < 0.5f
    val cardColor = if (dark) MaterialTheme.colorScheme.surfaceContainerHigh else MaterialTheme.colorScheme.surfaceContainerLow
    val dividerColor = MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.55f)
    var showHashDialog by rememberSaveable(current.id) { mutableStateOf(false) }
    var showRenameDialog by rememberSaveable(current.id) { mutableStateOf(false) }
    var showReplaceLinkDialog by rememberSaveable(current.id) { mutableStateOf(false) }
    val recordingFlow = remember(stats, current.id) {
        stats.map { it[current.id]?.liveRecording == true }.distinctUntilChanged()
    }
    val recording by recordingFlow.collectAsStateWithLifecycle(initialValue = false)
    val sourceHost = remember(current.url) { downloadSourceHost(current.url) }
    val sourceLine = listOfNotNull(
        current.platform.takeIf { it.isNotBlank() }?.let(::downloadPlatformLabel),
        sourceHost.takeIf { it.isNotBlank() }?.let { tr("直链 $it", "Direct $it") },
    ).joinToString(" · ")
    Column(
        modifier = Modifier.fillMaxSize().verticalScroll(rememberScrollState())
            .padding(horizontal = ui.space(20.dp), vertical = ui.space(18.dp)),
        verticalArrangement = Arrangement.spacedBy(ui.space(16.dp)),
    ) {
        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Text(
                text = current.fileName,
                style = MaterialTheme.typography.headlineSmall,
                fontWeight = FontWeight.SemiBold,
                maxLines = 3,
                overflow = TextOverflow.Ellipsis,
            )
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                val pipelineStatusLabel = downloadPipelineStatusLabel(current)
                if (pipelineStatusLabel != null) {
                    DownloadDetailStatus(current.status, pipelineStatusLabel)
                } else {
                    DownloadTaskStatus(current.status)
                }
                if (sourceLine.isNotBlank()) {
                    Text(
                        text = sourceLine,
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                    )
                }
            }
        }
        DownloadDetailProgressCard(current, stats)
        DownloadConnectionInfoGrid(current, stats)
        DownloadDetailActions(
            current = current,
            onPause = onPause,
            onResume = onResume,
            onOpen = onOpen,
            onInstall = onInstall,
            onRemove = onRemove,
            onOpenDownloadFolder = onOpenDownloadFolder,
        )
        if (current.errorMsg.isNotBlank()) {
            Surface(
                shape = RoundedCornerShape(14.dp),
                color = MaterialTheme.colorScheme.errorContainer,
                border = BorderStroke(1.dp, MaterialTheme.colorScheme.error.copy(alpha = 0.35f)),
            ) {
                Column(
                    modifier = Modifier.fillMaxWidth().padding(14.dp),
                    verticalArrangement = Arrangement.spacedBy(6.dp),
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(6.dp),
                    ) {
                        Icon(
                            Icons.Outlined.ErrorOutline,
                            contentDescription = null,
                            tint = MaterialTheme.colorScheme.error,
                            modifier = Modifier.size(18.dp),
                        )
                        Text(
                            text = tr("错误信息", "Error"),
                            style = MaterialTheme.typography.labelLarge,
                            color = MaterialTheme.colorScheme.error,
                        )
                    }
                    SelectionContainer {
                        Text(
                            text = current.errorMsg,
                            style = MaterialTheme.typography.bodyMedium,
                            color = MaterialTheme.colorScheme.onErrorContainer,
                        )
                    }
                }
            }
        }
        Surface(
            shape = RoundedCornerShape(16.dp),
            color = cardColor,
            border = BorderStroke(1.dp, dividerColor),
        ) {
            Column(
                modifier = Modifier.fillMaxWidth().padding(16.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                Text(
                    text = tr("任务详情", "Task details"),
                    style = MaterialTheme.typography.titleMedium,
                    fontWeight = FontWeight.SemiBold,
                )
                DownloadDetailField(
                    tr("保存位置", "Save location"),
                    current.savePath.ifBlank { tr("完成后保存到设置的下载目录", "Saved to the configured download folder on completion") },
                )
                DownloadDetailField(tr("下载地址", "Download URL"), current.url)
                if (current.platform.isNotBlank()) {
                    DownloadDetailField(tr("来源", "Source"), downloadPlatformLabel(current.platform))
                }
                if (current.transferPolicyJson != "{}") {
                    val policyLabel = remember(current.transferPolicyJson) { TaskTransferPolicies.label(current.transferPolicyJson) }
                    DownloadDetailField(tr("传输参数", "Transfer parameters"), policyLabel)
                }
                if (current.avgSpeed > 0) {
                    DownloadDetailField(tr("平均速度", "Average speed"), formatDownloadSpeed(current.avgSpeed))
                }
                DownloadDiagnosticsRows(current.id, stats, terminalDiagnostics(current.id))
                if (recording && current.status == DownloadTaskEntity.STATUS_DOWNLOADING) {
                    TextButton(onClick = { onFinishRecording(current.id) }) {
                        Text(tr("结束录制并保存", "Finish recording & save"))
                    }
                }
                DownloadSpeedHistory(current.id, speedSeries)
                if (current.status == DownloadTaskEntity.STATUS_FAILED) {
                    DownloadFailureDetails(
                        current = current,
                        terminalDiagnostics = terminalDiagnostics,
                        retryCooldownUntil = retryCooldownUntil,
                        onCancelWait = onCancelWait,
                        onReplaceLinkClick = { showReplaceLinkDialog = true },
                    )
                }
                if (current.status == DownloadTaskEntity.STATUS_COMPLETED && current.savePath.isNotBlank()) {
                    HorizontalDivider(color = MaterialTheme.colorScheme.outlineVariant)
                    FilledTonalButton(
                        onClick = { showRenameDialog = true },
                        modifier = Modifier.fillMaxWidth().heightIn(min = 48.dp),
                        shape = RoundedCornerShape(14.dp),
                    ) {
                        Icon(Icons.Outlined.Edit, contentDescription = null, modifier = Modifier.size(18.dp))
                        Spacer(Modifier.width(8.dp))
                        Text(tr("重命名本地文件", "Rename local file"))
                    }
                    FilledTonalButton(
                        onClick = { showHashDialog = true },
                        modifier = Modifier.fillMaxWidth().heightIn(min = 48.dp),
                        shape = RoundedCornerShape(14.dp),
                    ) {
                        Icon(Icons.Outlined.VerifiedUser, contentDescription = null, modifier = Modifier.size(18.dp))
                        Spacer(Modifier.width(8.dp))
                        Text(tr("校验文件哈希（MD5 / SHA-1 / SHA-256）", "Verify file hash (MD5 / SHA-1 / SHA-256)"))
                    }
                }
            }
        }
    }
    if (showHashDialog) {
        FileHashCheckDialog(
            fileName = current.fileName,
            savePath = current.savePath,
            onDismiss = { showHashDialog = false },
        )
    }
    if (showReplaceLinkDialog) {
        ReplaceLinkDialog(
            taskId = current.id,
            onDismiss = { showReplaceLinkDialog = false },
            onReplaceLink = onReplaceLink,
        )
    }
    if (showRenameDialog) {
        RenameTaskDialog(
            task = current,
            onDismiss = { showRenameDialog = false },
            onRename = onRename,
        )
    }
}

@Composable
private fun DownloadDetailProgressCard(
    current: DownloadTaskEntity,
    stats: StateFlow<Map<Long, DownloadStats>>,
) {
    val completed = current.status == DownloadTaskEntity.STATUS_COMPLETED
    val total = current.totalSize.coerceAtLeast(0)
    val downloaded = if (total > 0) current.downloadedSize.coerceIn(0, total) else current.downloadedSize.coerceAtLeast(0)
    val fraction = when {
        completed -> 1f
        total > 0 -> (downloaded.toDouble() / total).toFloat().coerceIn(0f, 1f)
        else -> 0f
    }
    val animatedProgress by animateFloatAsState(
        targetValue = fraction,
        animationSpec = effectsDefault(),
        label = "downloadDetailProgress",
    )
    val percent = if (completed) 100 else (animatedProgress * 100).toInt().coerceIn(0, 100)
    val cardColor = if (MaterialTheme.colorScheme.background.luminance() < 0.5f) {
        MaterialTheme.colorScheme.surfaceContainerHigh
    } else {
        MaterialTheme.colorScheme.surfaceContainerLow
    }
    Surface(
        shape = RoundedCornerShape(16.dp),
        color = cardColor,
        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.55f)),
    ) {
        Column(
            modifier = Modifier.fillMaxWidth().padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                Text(
                    text = if (total > 0) {
                        "${formatDownloadSize(downloaded)} / ${formatDownloadSize(total)}"
                    } else {
                        tr("已下载 ${formatDownloadSize(downloaded)} · 大小未知", "Downloaded ${formatDownloadSize(downloaded)} · Size unknown")
                    },
                    style = MaterialTheme.typography.titleMedium,
                    fontWeight = FontWeight.SemiBold,
                    modifier = Modifier.weight(1f),
                )
                if (total > 0) {
                    Text(
                        text = "$percent%",
                        style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.Bold,
                        color = MaterialTheme.colorScheme.primary,
                    )
                }
            }
            val barColor = when (current.status) {
                DownloadTaskEntity.STATUS_FAILED -> MaterialTheme.colorScheme.error
                DownloadTaskEntity.STATUS_PAUSED -> MaterialTheme.colorScheme.outline
                DownloadTaskEntity.STATUS_COMPLETED -> MaterialTheme.colorScheme.tertiary
                else -> MaterialTheme.colorScheme.primary
            }
            LinearProgressIndicator(
                progress = { animatedProgress.coerceIn(0f, 1f) },
                modifier = Modifier.fillMaxWidth(),
                color = barColor,
                trackColor = MaterialTheme.colorScheme.surfaceContainerHighest,
            )
            when {
                current.status == DownloadTaskEntity.STATUS_DOWNLOADING -> {
                    DownloadLiveStatistics(current.id, current.pipelineStage, stats)
                }
                completed && current.avgSpeed > 0 -> {
                    Text(
                        text = tr("平均 ${formatDownloadSpeed(current.avgSpeed)}", "Avg ${formatDownloadSpeed(current.avgSpeed)}"),
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                    )
                }
                current.status == DownloadTaskEntity.STATUS_PAUSED -> {
                    Text(
                        text = tr("已暂停", "Paused"),
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                    )
                }
                current.status == DownloadTaskEntity.STATUS_PENDING -> {
                    Text(
                        text = tr("等待下载", "Waiting"),
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                    )
                }
            }
        }
    }
}

@Immutable
private data class DownloadConnectionSnapshot(val active: Int, val limit: Int)

@Composable
private fun DownloadConnectionInfoGrid(
    current: DownloadTaskEntity,
    stats: StateFlow<Map<Long, DownloadStats>>,
) {
    val snapshotFlow = remember(stats, current.id) {
        stats.map { map ->
            map[current.id]?.let { DownloadConnectionSnapshot(it.chunkCount, it.connectionLimit) }
                ?: DownloadConnectionSnapshot(0, 0)
        }.distinctUntilChanged()
    }
    val snapshot by snapshotFlow.collectAsStateWithLifecycle(
        initialValue = stats.value[current.id]?.let {
            DownloadConnectionSnapshot(it.chunkCount, it.connectionLimit)
        } ?: DownloadConnectionSnapshot(0, 0),
    )
    val initialActive = stats.value[current.id]?.chunkCount ?: 0
    var peak by rememberSaveable(current.id) { mutableIntStateOf(initialActive) }
    LaunchedEffect(snapshot.active) {
        if (snapshot.active > peak) {
            peak = snapshot.active
        }
    }
    val configured = snapshot.limit.takeIf { it > 0 } ?: current.chunkCount
    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            DownloadInfoTile(
                label = tr("配置连接数", "Configured connections"),
                value = if (configured > 0) tr("$configured 线程", "$configured threads") else "--",
                modifier = Modifier.weight(1f),
            )
            DownloadInfoTile(
                label = tr("活动连接数", "Active connections"),
                value = snapshot.active.toString(),
                modifier = Modifier.weight(1f),
            )
            DownloadInfoTile(
                label = tr("峰值连接数", "Peak connections"),
                value = peak.toString(),
                modifier = Modifier.weight(1f),
            )
        }
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            DownloadInfoTile(
                label = tr("任务类型", "Task kind"),
                value = downloadTaskKindLabel(current),
                modifier = Modifier.weight(1f),
            )
            DownloadInfoTile(
                label = tr("引擎任务 ID", "Engine task ID"),
                value = current.engineTaskId.ifBlank { "#${current.id}" },
                modifier = Modifier.weight(1f),
            )
            DownloadInfoTile(
                label = tr("尝试次数", "Attempts"),
                value = current.attemptGeneration.toString(),
                modifier = Modifier.weight(1f),
            )
        }
    }
}

@Composable
private fun DownloadInfoTile(
    label: String,
    value: String,
    modifier: Modifier = Modifier,
) {
    val cardColor = if (MaterialTheme.colorScheme.background.luminance() < 0.5f) {
        MaterialTheme.colorScheme.surfaceContainerHigh
    } else {
        MaterialTheme.colorScheme.surfaceContainerLow
    }
    Surface(
        modifier = modifier,
        shape = RoundedCornerShape(14.dp),
        color = cardColor,
        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.55f)),
    ) {
        Column(
            modifier = Modifier.padding(horizontal = 12.dp, vertical = 12.dp),
            verticalArrangement = Arrangement.spacedBy(4.dp),
        ) {
            Text(
                text = label,
                style = MaterialTheme.typography.labelSmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
            Text(
                text = value,
                style = MaterialTheme.typography.titleSmall,
                fontWeight = FontWeight.SemiBold,
                maxLines = 2,
                overflow = TextOverflow.Ellipsis,
            )
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun DownloadDetailActions(
    current: DownloadTaskEntity,
    onPause: (Long) -> Unit,
    onResume: (Long) -> Unit,
    onOpen: (Long) -> Unit,
    onInstall: (Long) -> Unit,
    onRemove: (Long) -> Unit,
    onOpenDownloadFolder: () -> Unit,
) {
    val context = LocalContext.current
    val kind = downloadPrimaryActionKind(current.toDownloadListItem())
    FlowRow(
        modifier = Modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.spacedBy(8.dp),
        verticalArrangement = Arrangement.spacedBy(8.dp),
        itemVerticalAlignment = Alignment.CenterVertically,
    ) {
        if (kind != null) {
            val (icon, label) = when (kind) {
                com.yunget.app.ui.items.DownloadPrimaryActionKind.Pause -> Icons.Outlined.Pause to tr("暂停", "Pause")
                com.yunget.app.ui.items.DownloadPrimaryActionKind.Resume -> Icons.Outlined.PlayArrow to tr("继续", "Resume")
                com.yunget.app.ui.items.DownloadPrimaryActionKind.Retry -> Icons.Outlined.Refresh to tr("重试", "Retry")
                com.yunget.app.ui.items.DownloadPrimaryActionKind.Install -> Icons.Outlined.SystemUpdate to tr("安装", "Install")
                com.yunget.app.ui.items.DownloadPrimaryActionKind.Preview -> Icons.Outlined.PlayArrow to tr("预览", "Preview")
                com.yunget.app.ui.items.DownloadPrimaryActionKind.Open -> Icons.Outlined.OpenInNew to tr("打开", "Open")
            }
            Button(
                onClick = {
                    when (kind) {
                        com.yunget.app.ui.items.DownloadPrimaryActionKind.Pause -> onPause(current.id)
                        com.yunget.app.ui.items.DownloadPrimaryActionKind.Resume,
                        com.yunget.app.ui.items.DownloadPrimaryActionKind.Retry -> onResume(current.id)
                        com.yunget.app.ui.items.DownloadPrimaryActionKind.Install -> onInstall(current.id)
                        com.yunget.app.ui.items.DownloadPrimaryActionKind.Preview,
                        com.yunget.app.ui.items.DownloadPrimaryActionKind.Open -> onOpen(current.id)
                    }
                },
                modifier = Modifier.heightIn(min = 48.dp),
                shape = RoundedCornerShape(14.dp),
            ) {
                Icon(icon, contentDescription = null, modifier = Modifier.size(18.dp))
                Spacer(Modifier.width(6.dp))
                Text(label)
            }
        }
        Button(
            onClick = { onRemove(current.id) },
            modifier = Modifier.heightIn(min = 48.dp),
            shape = RoundedCornerShape(14.dp),
            colors = ButtonDefaults.buttonColors(
                containerColor = MaterialTheme.colorScheme.error,
                contentColor = MaterialTheme.colorScheme.onError,
            ),
        ) {
            Icon(Icons.Outlined.Delete, contentDescription = null, modifier = Modifier.size(18.dp))
            Spacer(Modifier.width(6.dp))
            Text(tr("删除任务", "Delete task"))
        }
        TextButton(
            onClick = {
                copyTextToClipboard(
                    context = context,
                    label = "shiyun-download-url",
                    text = current.url,
                    toast = tr("已复制下载链接", "Download link copied"),
                )
            },
            modifier = Modifier.heightIn(min = 48.dp),
        ) {
            Icon(Icons.Outlined.ContentCopy, contentDescription = null, modifier = Modifier.size(18.dp))
            Spacer(Modifier.width(6.dp))
            Text(tr("复制链接", "Copy link"))
        }
        TextButton(
            onClick = onOpenDownloadFolder,
            modifier = Modifier.heightIn(min = 48.dp),
        ) {
            Icon(Icons.Outlined.FolderOpen, contentDescription = null, modifier = Modifier.size(18.dp))
            Spacer(Modifier.width(6.dp))
            Text(tr("打开下载目录", "Open download folder"))
        }
        TextButton(
            onClick = { shareDownloadTask(context, current) },
            modifier = Modifier.heightIn(min = 48.dp),
        ) {
            Icon(Icons.Outlined.OpenInNew, contentDescription = null, modifier = Modifier.size(18.dp))
            Spacer(Modifier.width(6.dp))
            Text(tr("分享", "Share"))
        }
    }
}

private fun downloadTaskKindLabel(task: DownloadTaskEntity): String = when {
    task.url.startsWith("magnet:", ignoreCase = true) -> tr("磁力链接", "Magnet")
    task.url.startsWith("http://", ignoreCase = true) || task.url.startsWith("https://", ignoreCase = true) ->
        tr("HTTP / 直链", "HTTP / Direct")
    task.url.isBlank() -> tr("未知", "Unknown")
    else -> task.url.substringBefore("://").uppercase().ifBlank { tr("未知", "Unknown") }
}

private fun downloadPlatformLabel(platform: String): String = when (platform.lowercase()) {
    DownloadPlatform.QUARK -> tr("夸克网盘", "Quark Drive")
    DownloadPlatform.UC -> tr("UC 网盘", "UC Drive")
    DownloadPlatform.XUNLEI -> tr("迅雷网盘", "Xunlei Drive")
    DownloadPlatform.BAIDU -> tr("百度网盘", "Baidu Netdisk")
    DownloadPlatform.C139 -> tr("139 网盘", "139 Cloud")
    DownloadPlatform.PAN123 -> tr("123 云盘", "123 Cloud")
    DownloadPlatform.PAN115 -> tr("115 网盘", "115 Drive")
    DownloadPlatform.GUANGYA -> tr("光鸭云盘", "GuangYa Drive")
    DownloadPlatform.ILANZOU -> tr("蓝奏云优享版", "Lanzou Premium")
    DownloadPlatform.LANZOU -> tr("蓝奏云", "Lanzou Cloud")
    DownloadPlatform.FEIJIPAN -> tr("小飞机网盘", "FeijiPan")
    DownloadPlatform.CTFILE -> tr("城通网盘", "CTFile")
    DownloadPlatform.GITHUB -> "GitHub"
    DownloadPlatform.VIDEO -> tr("视频平台", "Video")
    DownloadPlatform.MAGNET -> tr("磁力链接", "Magnet")
    DownloadPlatform.GENERIC -> tr("直链", "Direct")
    "update" -> tr("应用更新", "App update")
    else -> platform.takeIf { it.isNotBlank() } ?: tr("直链", "Direct")
}

private fun copyTextToClipboard(
    context: Context,
    label: String,
    text: String,
    toast: String,
) {
    val cm = context.getSystemService(Context.CLIPBOARD_SERVICE) as? ClipboardManager ?: return
    runCatching { cm.setPrimaryClip(ClipData.newPlainText(label, text)) }.onSuccess {
        SnackbarController.show(toast)
    }
}

private fun shareDownloadTask(context: Context, task: DownloadTaskEntity) {
    runCatching {
        val intent = if (task.status == DownloadTaskEntity.STATUS_COMPLETED && task.savePath.isNotBlank()) {
            val uri = if (task.savePath.startsWith("content://")) {
                Uri.parse(task.savePath)
            } else {
                FileProvider.getUriForFile(context, "${context.packageName}.fileprovider", File(task.savePath))
            }
            val mime = context.contentResolver.getType(uri).orEmpty().ifBlank { "*/*" }
            Intent(Intent.ACTION_SEND).apply {
                type = mime
                putExtra(Intent.EXTRA_STREAM, uri)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
        } else {
            Intent(Intent.ACTION_SEND).apply {
                type = "text/plain"
                putExtra(Intent.EXTRA_TEXT, task.url)
            }
        }
        context.startActivity(Intent.createChooser(intent, tr("分享下载任务", "Share download")))
    }.onFailure {
        SnackbarController.show(tr("无法分享：文件不存在或不可访问", "Cannot share: file is missing or inaccessible"))
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
internal fun DownloadMultiSelectBottomBar(
    selectedCount: Int,
    activeCount: Int,
    pausedCount: Int,
    failedCount: Int,
    onBatchPause: () -> Unit,
    onBatchResume: () -> Unit,
    onBatchRetry: () -> Unit,
    onBatchDelete: () -> Unit,
) {
    Surface(
        color = MaterialTheme.colorScheme.surfaceContainerHigh,
        shadowElevation = 6.dp,
        modifier = Modifier.fillMaxWidth(),
    ) {
        val buttonPadding = PaddingValues(horizontal = 4.dp, vertical = 6.dp)
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 8.dp, vertical = 6.dp),
            horizontalArrangement = Arrangement.spacedBy(4.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            TextButton(
                onClick = onBatchPause,
                enabled = activeCount > 0,
                modifier = Modifier.weight(1f),
                contentPadding = buttonPadding,
            ) {
                Icon(Icons.Outlined.Pause, contentDescription = null, modifier = Modifier.size(18.dp))
                Spacer(Modifier.width(4.dp))
                Text(tr("暂停", "Pause"), maxLines = 1, softWrap = false)
            }
            TextButton(
                onClick = onBatchResume,
                enabled = pausedCount > 0,
                modifier = Modifier.weight(1f),
                contentPadding = buttonPadding,
            ) {
                Icon(Icons.Outlined.PlayArrow, contentDescription = null, modifier = Modifier.size(18.dp))
                Spacer(Modifier.width(4.dp))
                Text(tr("继续", "Resume"), maxLines = 1, softWrap = false)
            }
            TextButton(
                onClick = onBatchRetry,
                enabled = failedCount > 0,
                modifier = Modifier.weight(1f),
                contentPadding = buttonPadding,
            ) {
                Icon(Icons.Outlined.Refresh, contentDescription = null, modifier = Modifier.size(18.dp))
                Spacer(Modifier.width(4.dp))
                Text(tr("重试", "Retry"), maxLines = 1, softWrap = false)
            }
            TextButton(
                onClick = onBatchDelete,
                enabled = selectedCount > 0,
                modifier = Modifier.weight(1f),
                contentPadding = buttonPadding,
                colors = ButtonDefaults.textButtonColors(
                    contentColor = MaterialTheme.colorScheme.error,
                ),
            ) {
                Icon(Icons.Outlined.Delete, contentDescription = null, modifier = Modifier.size(18.dp))
                Spacer(Modifier.width(4.dp))
                Text(tr("删除", "Delete"), maxLines = 1, softWrap = false)
            }
        }
    }
}

@Composable
internal fun BatchDeleteConfirmDialog(
    count: Int,
    hasCompletedFile: Boolean,
    onDismiss: () -> Unit,
    onConfirm: (Boolean) -> Unit,
) {
    var deleteLocal by rememberSaveable(count) { mutableStateOf(false) }
    AlertDialog(
        onDismissRequest = onDismiss,
        shape = RoundedCornerShape(24.dp),
        title = { Text(tr("删除选中的 $count 项任务？", "Delete $count selected tasks?")) },
        text = {
            Column(
                modifier = Modifier.verticalScroll(rememberScrollState()),
                verticalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                Text(tr("确定删除选中的 $count 个下载任务吗？未完成任务的临时文件也会被清除。", "Delete $count selected download tasks? Temporary files of unfinished tasks will also be removed."))
                if (hasCompletedFile) {
                    DeleteLocalFileOption(deleteLocal) { deleteLocal = it }
                    Text(
                        tr("勾选后会同时删除已保存的本地文件或文件夹，无法恢复。", "Also deletes saved local files or folders. This cannot be undone."),
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                    )
                }
            }
        },
        confirmButton = {
            Button(
                onClick = { onConfirm(deleteLocal && hasCompletedFile) },
                modifier = Modifier.heightIn(min = 48.dp),
                shape = RoundedCornerShape(16.dp),
                colors = ButtonDefaults.buttonColors(containerColor = MaterialTheme.colorScheme.error),
            ) { Text(tr("批量删除", "Delete selected")) }
        },
        dismissButton = {
            TextButton(onClick = onDismiss, modifier = Modifier.heightIn(min = 48.dp)) { Text(tr("取消", "Cancel")) }
        },
    )
}

@Composable
private fun DownloadTabs(
    completedTab: Boolean,
    activeCount: Int,
    completedCount: Int,
    onSelect: (Boolean) -> Unit,
    modifier: Modifier = Modifier,
) {
    val selectedIndex = if (completedTab) 1 else 0
    val labels = listOf(
        tr("下载中 $activeCount", "Downloading $activeCount"),
        tr("已完成 $completedCount", "Completed $completedCount"),
    )
    Row(
        modifier = modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 6.dp),
        horizontalArrangement = Arrangement.spacedBy(8.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        labels.forEachIndexed { index, label ->
            val selected = selectedIndex == index
            Surface(
                onClick = { onSelect(index == 1) },
                modifier = Modifier.weight(1f).heightIn(min = 44.dp),
                shape = RoundedCornerShape(14.dp),
                color = if (selected) {
                    MaterialTheme.colorScheme.primary
                } else {
                    MaterialTheme.colorScheme.secondaryContainer
                },
                contentColor = if (selected) {
                    MaterialTheme.colorScheme.onPrimary
                } else {
                    MaterialTheme.colorScheme.onSecondaryContainer
                },
                border = if (selected) null else BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.7f)),
            ) {
                Box(
                    modifier = Modifier.fillMaxWidth().padding(horizontal = 12.dp, vertical = 10.dp),
                    contentAlignment = Alignment.Center,
                ) {
                    Text(
                        text = label,
                        style = MaterialTheme.typography.labelLarge,
                        fontWeight = if (selected) FontWeight.Bold else FontWeight.Medium,
                    )
                }
            }
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun DownloadOverview(
    showSearch: Boolean,
    onSearch: () -> Unit,
    onFolder: () -> Unit,
    listItems: List<DownloadTaskListItem>,
    completedTab: Boolean,
    stats: StateFlow<Map<Long, DownloadStats>>,
    selectionMode: Boolean,
    onStartSelectionMode: () -> Unit,
    onPauseAll: () -> Unit,
    onResumeAll: () -> Unit,
    onRetryFailed: () -> Unit = {},
    onDeleteAll: () -> Unit,
) {
    val ui = LocalUiMetrics.current
    val downloading = listItems.count { it.status == DownloadTaskEntity.STATUS_DOWNLOADING }
    val pending = listItems.count { it.status == DownloadTaskEntity.STATUS_PENDING }
    val paused = listItems.count { it.status == DownloadTaskEntity.STATUS_PAUSED }
    val failed = listItems.count { it.status == DownloadTaskEntity.STATUS_FAILED }
    val completed = listItems.count { it.isCompleted }
    var showActions by remember(completedTab) { mutableStateOf(false) }
    val activeIds = remember(listItems) {
        listItems.filter { it.status == DownloadTaskEntity.STATUS_DOWNLOADING }.map { it.id }.toSet()
    }
    val headline = when {
        completedTab -> if (showSearch) tr("匹配 $completed 项", "Matched $completed items") else tr("已保存", "Completed")
        listItems.isEmpty() -> tr("下载队列", "Download queue")
        downloading > 0 -> tr("$downloading 项正在下载", "$downloading downloading")
        pending > 0 -> tr("$pending 项等待下载", "$pending waiting")
        failed > 0 -> tr("$failed 项下载需要重试", "$failed need retry")
        paused > 0 -> tr("$paused 项下载已暂停", "$paused paused")
        else -> tr("下载队列已完成", "Download queue finished")
    }
    Row(
        Modifier.fillMaxWidth().padding(start = 4.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.Start,
    ) {
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(3.dp)) {
            Text(headline, style = MaterialTheme.typography.labelLarge, color = MaterialTheme.colorScheme.onSurfaceVariant)
            if (!completedTab && activeIds.size > 1) DownloadTotalSpeed(activeIds, stats)
            if (!completedTab) {
                val otherStates = listOfNotNull(
                    tr("等待 $pending", "Waiting $pending").takeIf { downloading > 0 && pending > 0 },
                    tr("失败 $failed", "Failed $failed").takeIf { downloading + pending > 0 && failed > 0 },
                    tr("暂停 $paused", "Paused $paused").takeIf { downloading + pending + failed > 0 && paused > 0 },
                )
                if (otherStates.isNotEmpty()) Text(
                    otherStates.joinToString(" · "),
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
            }
        }
        val currentTabHasItems = if (completedTab) completed > 0 else (downloading + pending + paused + failed) > 0
        val toolbarIconTint = MaterialTheme.colorScheme.onSurfaceVariant
        if (!selectionMode) {
            IconButton(onClick = onSearch, modifier = Modifier.size(48.dp)) {
                Icon(
                    if (showSearch) Icons.Filled.Close else Icons.Outlined.Search,
                    contentDescription = if (showSearch) tr("关闭搜索", "Close search") else tr("搜索下载任务", "Search downloads"),
                    tint = if (showSearch) MaterialTheme.colorScheme.primary else toolbarIconTint,
                )
            }
            IconButton(onClick = onFolder, modifier = Modifier.size(48.dp)) {
                Icon(
                    Icons.Outlined.Folder,
                    contentDescription = tr("打开下载文件夹", "Open download folder"),
                    tint = toolbarIconTint,
                )
            }
        }
        if (!selectionMode && currentTabHasItems && LocalDensity.current.fontScale <= 1.25f) {
            IconButton(onClick = onStartSelectionMode, modifier = Modifier.size(48.dp)) {
                Icon(
                    Icons.Outlined.Checklist,
                    contentDescription = tr("多选批量操作", "Batch actions"),
                    tint = toolbarIconTint,
                )
            }
        }
        if (!selectionMode && currentTabHasItems) Box {
            IconButton(onClick = { showActions = true }, modifier = Modifier.size(48.dp)) {
                Icon(
                    Icons.Outlined.MoreVert,
                    contentDescription = tr("批量操作", "Batch actions"),
                    tint = toolbarIconTint,
                )
            }
            DropdownMenu(expanded = showActions, onDismissRequest = { showActions = false }) {
                if (!selectionMode && currentTabHasItems) {
                    DropdownMenuItem(text = { Text(tr("多选批量操作", "Batch actions")) }, onClick = {
                        showActions = false
                        onStartSelectionMode()
                    })
                }
                if (!completedTab && downloading + pending > 0) {
                    DropdownMenuItem(text = { Text(tr("全部暂停", "Pause all")) }, onClick = {
                        showActions = false
                        onPauseAll()
                    })
                }
                if (!completedTab && failed > 0) {
                    DropdownMenuItem(text = { Text(tr("仅重试失败任务 ($failed)", "Retry failed only ($failed)")) }, onClick = {
                        showActions = false
                        onRetryFailed()
                    })
                }
                if (!completedTab && paused + failed > 0) {
                    DropdownMenuItem(text = { Text(tr("全部开始", "Start all")) }, onClick = {
                        showActions = false
                        onResumeAll()
                    })
                }
                DropdownMenuItem(
                    text = { Text(tr("删除全部任务", "Delete all tasks")) },
                    onClick = {
                        showActions = false
                        onDeleteAll()
                    },
                )
            }
        }
    }
}

@Composable
private fun DownloadTotalSpeed(activeIds: Set<Long>, stats: StateFlow<Map<Long, DownloadStats>>) {
    val speedFlow = remember(stats, activeIds) {
        stats.map { values -> activeIds.sumOf { values[it]?.speed?.coerceAtLeast(0) ?: 0L } }.distinctUntilChanged()
    }
    val speed by speedFlow.collectAsStateWithLifecycle(initialValue = activeIds.sumOf { stats.value[it]?.speed?.coerceAtLeast(0) ?: 0L })
    Text(
        text = tr("总速度 ${formatDownloadSpeed(speed)}", "Total speed ${formatDownloadSpeed(speed)}"),
        style = MaterialTheme.typography.titleSmall,
        color = MaterialTheme.colorScheme.primary,
    )
}

@Composable
private fun DownloadFolderHeader(
    folder: String,
    children: List<DownloadTaskListItem>,
    tasksById: StateFlow<Map<Long, DownloadTaskEntity>>,
    expanded: Boolean,
    onToggle: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val rotation = animateFloatAsState(
        targetValue = if (expanded) 180f else 0f,
        animationSpec = spatialFast(), label = "downloadFolderExpansion",
    )
    val description = if (expanded) tr("已展开，点按收起", "Expanded, tap to collapse") else tr("已收起，点按展开", "Collapsed, tap to expand")
    Surface(
        onClick = onToggle,
        modifier = modifier.fillMaxWidth().heightIn(min = 48.dp).semantics { stateDescription = description },
        shape = RoundedCornerShape(12.dp),
        color = MaterialTheme.colorScheme.surface,
        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.78f)),
    ) {
        Column(modifier = Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
            Row(horizontalArrangement = Arrangement.spacedBy(12.dp), verticalAlignment = Alignment.CenterVertically) {
                Icon(Icons.Outlined.Folder, contentDescription = null, tint = MaterialTheme.colorScheme.primary)
                Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                    FileNameText(folder, style = MaterialTheme.typography.titleSmall, fontWeight = FontWeight.SemiBold)
                    Text(
                        text = tr("${children.size} 个文件 · ${children.count { it.isCompleted }} 个已完成", "${children.size} files · ${children.count { it.isCompleted }} completed"),
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                    )
                }
                Icon(
                    Icons.Outlined.ExpandMore, contentDescription = null,
                    tint = MaterialTheme.colorScheme.onSurfaceVariant,
                    modifier = Modifier.graphicsLayer { rotationZ = rotation.value },
                )
            }
            DownloadFolderProgress(children, tasksById)
        }
    }
}

private data class FolderProgress(val downloaded: Long, val total: Long, val hasUnknownSize: Boolean)

@Composable
private fun DownloadFolderProgress(
    children: List<DownloadTaskListItem>,
    tasksById: StateFlow<Map<Long, DownloadTaskEntity>>,
) {
    val ids = remember(children) { children.map { it.id } }
    val progressFlow = remember(tasksById, ids) {
        tasksById.map { index -> folderProgress(ids.mapNotNull(index::get)) }.distinctUntilChanged()
    }
    val progress by progressFlow.collectAsStateWithLifecycle(initialValue = folderProgress(ids.mapNotNull(tasksById.value::get)))
    val fraction = if (!progress.hasUnknownSize && progress.total > 0) {
        (progress.downloaded.toDouble() / progress.total).toFloat().coerceIn(0f, 1f)
    } else 0f
    val animatedProgress = animateFloatAsState(
        targetValue = fraction, animationSpec = effectsDefault(), label = "downloadFolderProgress",
    )
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        if (!progress.hasUnknownSize && progress.total > 0) {
            LinearProgressIndicator(
                progress = { animatedProgress.value.coerceIn(0f, 1f) }, modifier = Modifier.fillMaxWidth(),
                trackColor = MaterialTheme.colorScheme.surfaceContainerHighest,
            )
        }
        Text(
            text = if (progress.hasUnknownSize) {
                tr("已下载 ${formatDownloadSize(progress.downloaded)} · 部分文件大小未知", "Downloaded ${formatDownloadSize(progress.downloaded)} · Some file sizes unknown")
            } else "${formatDownloadSize(progress.downloaded)} / ${formatDownloadSize(progress.total)}",
            style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant,
        )
    }
}

private fun folderProgress(tasks: List<DownloadTaskEntity>) = FolderProgress(
    downloaded = tasks.sumOf {
        if (it.totalSize > 0) it.downloadedSize.coerceIn(0, it.totalSize) else it.downloadedSize.coerceAtLeast(0)
    },
    total = tasks.sumOf { it.totalSize.coerceAtLeast(0) },
    hasUnknownSize = tasks.any { it.totalSize <= 0 },
)

@Composable
private fun EmptyDownloadState(
    completedTab: Boolean,
    hasOtherTasks: Boolean,
    onSwitchTab: () -> Unit,
    onAdd: () -> Unit,
) {
    Column(
        modifier = Modifier.fillMaxWidth().padding(horizontal = 24.dp, vertical = 40.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(16.dp),
    ) {
        Icon(Icons.Outlined.Download, contentDescription = null, tint = MaterialTheme.colorScheme.primary, modifier = Modifier.size(40.dp))
        Text(
            text = if (completedTab) tr("还没有已完成的文件", "No completed files yet") else tr("暂无下载任务", "No download tasks"),
            style = MaterialTheme.typography.titleMedium, textAlign = TextAlign.Center,
        )
        Text(
            text = if (completedTab) tr("下载完成后，文件会显示在这里，可直接打开或预览。", "Completed files appear here and can be opened or previewed directly.")
            else tr("解析分享链接后选择文件，或手动添加文件直链。", "Resolve a share link and pick files, or add a direct link manually."),
            style = MaterialTheme.typography.bodyMedium,
            color = MaterialTheme.colorScheme.onSurfaceVariant, textAlign = TextAlign.Center,
        )
        FilledTonalButton(
            onClick = if (hasOtherTasks) onSwitchTab else onAdd,
            modifier = Modifier.heightIn(min = 48.dp), shape = RoundedCornerShape(8.dp),
        ) {
            Text(if (hasOtherTasks) {
                if (completedTab) tr("查看下载任务", "View downloads") else tr("查看已完成", "View completed")
            } else tr("手动添加下载", "Add download"))
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun DownloadTaskDetails(
    id: Long,
    tasks: StateFlow<List<DownloadTaskEntity>>,
    stats: StateFlow<Map<Long, DownloadStats>>,
    speedSeries: StateFlow<Map<Long, List<Long>>>,
    onDismiss: () -> Unit,
    onPause: (Long) -> Unit,
    onResume: (Long) -> Unit,
    onOpen: (Long) -> Unit,
    onInstall: (Long) -> Unit,
    onRemove: (Long) -> Unit,
    onRename: (Long, String) -> Unit = { _, _ -> },
    onFinishRecording: (Long) -> Unit = {},
    terminalDiagnostics: (Long) -> DownloadDiagnostics? = { null },
    retryCooldownUntil: (Long) -> Long? = { null },
    onCancelWait: (Long) -> Unit = {},
    onReplaceLink: (Long, String) -> Unit = { _, _ -> },
) {
    val taskFlow = remember(tasks, id) { tasks.map { it.firstOrNull { task -> task.id == id } }.distinctUntilChanged() }
    val task by taskFlow.collectAsStateWithLifecycle(initialValue = tasks.value.firstOrNull { it.id == id })
    val current = task
    if (current == null) {
        LaunchedEffect(id) { onDismiss() }
        return
    }
    var showHashDialog by rememberSaveable(id) { mutableStateOf(false) }
    var showRenameDialog by rememberSaveable(id) { mutableStateOf(false) }
    var showReplaceLinkDialog by rememberSaveable(id) { mutableStateOf(false) }
    ModalBottomSheet(
        onDismissRequest = onDismiss,
        sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true),
    ) {
        Column(
            modifier = Modifier.fillMaxWidth().verticalScroll(rememberScrollState())
                .padding(start = 24.dp, end = 24.dp, bottom = 24.dp),
            verticalArrangement = Arrangement.spacedBy(16.dp),
        ) {
            Text(tr("任务详情", "Task details"), style = MaterialTheme.typography.titleLarge)
            val pipelineStatusLabel = downloadPipelineStatusLabel(current)
            if (pipelineStatusLabel != null) {
                DownloadDetailStatus(current.status, pipelineStatusLabel)
            } else {
                DownloadTaskStatus(current.status)
            }
            DownloadDetailField(tr("文件名", "File name"), current.fileName)
            val shown = if (current.totalSize > 0) current.downloadedSize.coerceIn(0, current.totalSize)
            else current.downloadedSize.coerceAtLeast(0)
            DownloadDetailField(
                tr("下载进度", "Download progress"),
                if (current.totalSize > 0) "${formatDownloadSize(shown)} / ${formatDownloadSize(current.totalSize)}"
                else tr("已下载 ${formatDownloadSize(shown)} · 大小未知", "Downloaded ${formatDownloadSize(shown)} · Size unknown"),
            )
            if (current.status == DownloadTaskEntity.STATUS_DOWNLOADING) DownloadLiveStatistics(id, current.pipelineStage, stats)
            val recordingFlow = remember(stats, id) { stats.map { it[id]?.liveRecording == true }.distinctUntilChanged() }
            val recording by recordingFlow.collectAsStateWithLifecycle(initialValue = false)
            if (recording && current.status == DownloadTaskEntity.STATUS_DOWNLOADING) {
                TextButton(onClick = { onFinishRecording(id) }) { Text(tr("结束录制并保存", "Finish recording & save")) }
            }
            DownloadDiagnosticsRows(id, stats, terminalDiagnostics(id))
            if (current.avgSpeed > 0) DownloadDetailField(tr("平均速度", "Average speed"), formatDownloadSpeed(current.avgSpeed))
            DownloadSpeedHistory(id, speedSeries)
            if (current.errorMsg.isNotBlank()) DownloadDetailField(tr("失败原因", "Failure reason"), current.errorMsg, isError = true)
            if (current.status == DownloadTaskEntity.STATUS_FAILED) {
                DownloadFailureDetails(
                    current = current,
                    terminalDiagnostics = terminalDiagnostics,
                    retryCooldownUntil = retryCooldownUntil,
                    onCancelWait = onCancelWait,
                    onReplaceLinkClick = { showReplaceLinkDialog = true },
                )
            }
            DownloadDetailField(tr("保存位置", "Save location"), current.savePath.ifBlank { tr("完成后保存到设置的下载目录", "Saved to the configured download folder on completion") })
            DownloadDetailField(tr("下载地址", "Download URL"), current.url)
            if (current.platform.isNotBlank()) DownloadDetailField(tr("来源", "Source"), current.platform)
            if (current.transferPolicyJson != "{}") {
                val policyLabel = remember(current.transferPolicyJson) { TaskTransferPolicies.label(current.transferPolicyJson) }
                DownloadDetailField(tr("传输参数", "Transfer parameters"), policyLabel)
            }
            HorizontalDivider(color = MaterialTheme.colorScheme.outlineVariant)
            if (current.status == DownloadTaskEntity.STATUS_COMPLETED && current.savePath.isNotBlank()) {
                FilledTonalButton(
                    onClick = { showRenameDialog = true },
                    modifier = Modifier.fillMaxWidth().heightIn(min = 48.dp),
                    shape = RoundedCornerShape(14.dp),
                ) {
                    Icon(Icons.Outlined.Edit, contentDescription = null, modifier = Modifier.size(18.dp))
                    Spacer(Modifier.width(8.dp))
                    Text(tr("重命名本地文件", "Rename local file"))
                }
                FilledTonalButton(
                    onClick = { showHashDialog = true },
                    modifier = Modifier.fillMaxWidth().heightIn(min = 48.dp),
                    shape = RoundedCornerShape(14.dp),
                ) {
                    Icon(Icons.Outlined.VerifiedUser, contentDescription = null, modifier = Modifier.size(18.dp))
                    Spacer(Modifier.width(8.dp))
                    Text(tr("校验文件哈希（MD5 / SHA-1 / SHA-256）", "Verify file hash (MD5 / SHA-1 / SHA-256)"))
                }
            }
            DownloadTaskActions(
                item = current.toDownloadListItem(),
                onPause = onPause, onResume = onResume, onOpen = onOpen,
                onInstall = onInstall, onRemove = onRemove,
            )
            TextButton(
                onClick = onDismiss,
                modifier = Modifier.align(Alignment.End).heightIn(min = 48.dp),
                shape = RoundedCornerShape(16.dp),
            ) { Text(tr("关闭", "Close")) }
        }
    }
    if (showHashDialog) {
        FileHashCheckDialog(
            fileName = current.fileName,
            savePath = current.savePath,
            onDismiss = { showHashDialog = false },
        )
    }
    if (showReplaceLinkDialog) {
        ReplaceLinkDialog(
            taskId = current.id,
            onDismiss = { showReplaceLinkDialog = false },
            onReplaceLink = onReplaceLink,
        )
    }
    if (showRenameDialog) {
        RenameTaskDialog(
            task = current,
            onDismiss = { showRenameDialog = false },
            onRename = onRename,
        )
    }
}

private fun downloadPipelineStatusLabel(current: DownloadTaskEntity): String? =
    if (current.status == DownloadTaskEntity.STATUS_DOWNLOADING ||
        current.status == DownloadTaskEntity.STATUS_FAILED
    ) {
        when (current.pipelineStage) {
            "PROCESSING" -> if (current.status == DownloadTaskEntity.STATUS_FAILED) tr("处理失败", "Processing failed") else tr("处理中", "Processing")
            "SAVING" -> if (current.status == DownloadTaskEntity.STATUS_FAILED) tr("保存失败", "Save failed") else tr("保存中", "Saving")
            "SAVE_FAILED" -> tr("保存失败", "Save failed")
            else -> null
        }
    } else {
        null
    }

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun DownloadFailureDetails(
    current: DownloadTaskEntity,
    terminalDiagnostics: (Long) -> DownloadDiagnostics?,
    retryCooldownUntil: (Long) -> Long?,
    onCancelWait: (Long) -> Unit,
    onReplaceLinkClick: () -> Unit,
) {
    val context = LocalContext.current
    val failDiag = terminalDiagnostics(current.id)
    val cooldownUntil = retryCooldownUntil(current.id)
    val failInfo = com.yunget.app.data.download.DownloadFailureClassifier.classify(
        task = current,
        diag = failDiag,
        retryUntilMs = cooldownUntil,
    )
    DownloadDetailField(
        tr("失败分类与定位", "Failure category & cause"),
        tr("${failInfo.category.label}（${failInfo.origin.label}） · 阶段：${failInfo.stageLabel}", "${failInfo.category.label} (${failInfo.origin.label}) · Stage: ${failInfo.stageLabel}"),
        isError = true,
    )
    DownloadDetailField(tr("建议下一步", "Suggested next step"), failInfo.actionHint)
    if (failInfo.retryAfterSec > 0) {
        DownloadDetailField(tr("下次重试等待", "Next retry wait"), tr("约 ${failInfo.retryAfterSec} 秒后可继续", "Continue in about ${failInfo.retryAfterSec}s"))
    }
    if (failInfo.category == com.yunget.app.data.download.FailureCategory.STORAGE_SPACE ||
        failInfo.category == com.yunget.app.data.download.FailureCategory.STORAGE_PERM
    ) {
        val freeExt = runCatching { Environment.getExternalStorageDirectory().usableSpace }.getOrDefault(0L)
        DownloadDetailField(tr("外部存储可用空间", "Free external storage"), formatDownloadSize(freeExt))
    }
    FlowRow(
        horizontalArrangement = Arrangement.spacedBy(8.dp),
        verticalArrangement = Arrangement.spacedBy(8.dp),
        modifier = Modifier.fillMaxWidth(),
    ) {
        if (failInfo.retryAfterSec > 0) {
            FilledTonalButton(onClick = { onCancelWait(current.id) }) {
                Icon(Icons.Outlined.Refresh, contentDescription = null, modifier = Modifier.size(18.dp))
                Spacer(Modifier.width(6.dp))
                Text(tr("取消等待立即重试", "Retry now without waiting"))
            }
        }
        FilledTonalButton(onClick = onReplaceLinkClick) {
            Icon(Icons.Outlined.Edit, contentDescription = null, modifier = Modifier.size(18.dp))
            Spacer(Modifier.width(6.dp))
            Text(tr("原位换链", "Replace link"))
        }
        OutlinedButton(
            onClick = {
                val sanitized = com.yunget.app.data.download.DownloadFailureClassifier.sanitizedReason(
                    task = current,
                    diag = failDiag,
                    retryUntilMs = cooldownUntil,
                )
                copyTextToClipboard(
                    context = context,
                    label = "yunget-failure",
                    text = sanitized,
                    toast = tr("已复制脱敏失败原因（不含链接与文件名）", "Redacted failure reason copied (no links or file names)"),
                )
            },
        ) {
            Icon(Icons.Outlined.ContentCopy, contentDescription = null, modifier = Modifier.size(18.dp))
            Spacer(Modifier.width(6.dp))
            Text(tr("复制脱敏原因", "Copy redacted reason"))
        }
    }
}

@Composable
private fun ReplaceLinkDialog(
    taskId: Long,
    onDismiss: () -> Unit,
    onReplaceLink: (Long, String) -> Unit,
) {
    var newUrlInput by rememberSaveable(taskId) { mutableStateOf("") }
    AlertDialog(
        onDismissRequest = onDismiss,
        shape = RoundedCornerShape(24.dp),
        title = { Text(tr("原位换链续传", "Resume with a new URL")) },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text(
                    text = tr("粘贴同一文件的新高速直链后，将在原任务原地替换下载地址并保留已下载断点继续传输：", "Paste a new fast direct link for the same file to replace the download URL in place and resume from the existing checkpoint:"),
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
                OutlinedTextField(
                    value = newUrlInput,
                    onValueChange = { newUrlInput = it },
                    label = { Text(tr("新的 http:// 或 https:// 直链", "New http:// or https:// direct link")) },
                    minLines = 2,
                    maxLines = 4,
                    modifier = Modifier.fillMaxWidth(),
                )
            }
        },
        confirmButton = {
            Button(
                onClick = {
                    onDismiss()
                    onReplaceLink(taskId, newUrlInput.trim())
                },
                enabled = newUrlInput.trim().startsWith("http://", ignoreCase = true) ||
                    newUrlInput.trim().startsWith("https://", ignoreCase = true),
            ) { Text(tr("原位替换并续传", "Replace and resume")) }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) { Text(tr("取消", "Cancel")) }
        },
    )
}

@Composable
private fun RenameTaskDialog(
    task: DownloadTaskEntity,
    onDismiss: () -> Unit,
    onRename: (Long, String) -> Unit,
) {
    val baseFileName = remember(task.fileName) { task.fileName.substringAfterLast('/') }
    var renameInput by rememberSaveable(task.id, baseFileName) { mutableStateOf(baseFileName) }
    AlertDialog(
        onDismissRequest = onDismiss,
        shape = RoundedCornerShape(24.dp),
        title = { Text(tr("重命名本地文件", "Rename local file")) },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text(
                    text = tr("将直接重命名已保存的文件并同步更新任务记录（请保留正确后缀名）：", "Renames the saved file directly and updates the task record (keep the correct extension):"),
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
                OutlinedTextField(
                    value = renameInput,
                    onValueChange = { renameInput = it },
                    label = { Text(tr("新文件名", "New file name")) },
                    singleLine = true,
                    modifier = Modifier.fillMaxWidth(),
                )
            }
        },
        confirmButton = {
            TextButton(
                enabled = renameInput.trim().isNotBlank() && renameInput.trim() != baseFileName,
                onClick = {
                    onDismiss()
                    onRename(task.id, renameInput.trim())
                },
            ) { Text(tr("确认重命名", "Rename")) }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) { Text(tr("取消", "Cancel")) }
        },
    )
}

/**
 * 已完成任务文件哈希校验弹窗：流式计算 MD5 / SHA-1 / SHA-256，支持粘贴期望值实时比对与一键复制。
 */
@Composable
internal fun FileHashCheckDialog(
    fileName: String,
    savePath: String,
    onDismiss: () -> Unit,
) {
    val context = LocalContext.current
    var hashes by remember(savePath) { mutableStateOf<FileHashes?>(null) }
    var errorMsg by remember(savePath) { mutableStateOf<String?>(null) }
    var bytesRead by remember(savePath) { mutableLongStateOf(0L) }
    var retryTick by remember(savePath) { mutableIntStateOf(0) }
    var expectedHash by rememberSaveable(savePath) { mutableStateOf("") }

    LaunchedEffect(savePath, retryTick) {
        hashes = null
        errorMsg = null
        bytesRead = 0L
        try {
            hashes = FileHashChecker.compute(context, savePath) { read ->
                bytesRead = read
            }
        } catch (ce: CancellationException) {
            throw ce
        } catch (t: Throwable) {
            errorMsg = t.message ?: tr("计算文件哈希失败", "Failed to compute file hash")
        }
    }

    AlertDialog(
        onDismissRequest = onDismiss,
        shape = RoundedCornerShape(24.dp),
        title = {
            Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
                Text(tr("校验文件哈希", "Verify file hash"))
                Text(
                    text = fileName,
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                )
            }
        },
        text = {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .verticalScroll(rememberScrollState()),
                verticalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                when {
                    errorMsg != null -> {
                        Surface(
                            color = MaterialTheme.colorScheme.errorContainer,
                            contentColor = MaterialTheme.colorScheme.onErrorContainer,
                            shape = RoundedCornerShape(12.dp),
                            modifier = Modifier.fillMaxWidth(),
                        ) {
                            Column(
                                modifier = Modifier.padding(12.dp),
                                verticalArrangement = Arrangement.spacedBy(8.dp),
                            ) {
                                Text(errorMsg.orEmpty(), style = MaterialTheme.typography.bodyMedium)
                                TextButton(onClick = { retryTick++ }) { Text(tr("重新计算", "Recalculate")) }
                            }
                        }
                    }
                    hashes == null -> {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(12.dp),
                            modifier = Modifier.padding(vertical = 8.dp),
                        ) {
                            ShiyunLoading(modifier = Modifier.size(24.dp))
                            Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
                                Text(tr("正在计算 MD5 / SHA-1 / SHA-256…", "Computing MD5 / SHA-1 / SHA-256…"), style = MaterialTheme.typography.bodyMedium)
                                if (bytesRead > 0L) {
                                    Text(
                                        text = tr("已读取 ${formatDownloadSize(bytesRead)}", "Read ${formatDownloadSize(bytesRead)}"),
                                        style = MaterialTheme.typography.bodySmall,
                                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                                    )
                                }
                            }
                        }
                    }
                    else -> {
                        val result = hashes!!
                        HashValueRow("MD5", result.md5, context)
                        HashValueRow("SHA-1", result.sha1, context)
                        HashValueRow("SHA-256", result.sha256, context)

                        OutlinedTextField(
                            value = expectedHash,
                            onValueChange = { expectedHash = it },
                            modifier = Modifier.fillMaxWidth(),
                            label = { Text(tr("期望哈希（MD5 / SHA-1 / SHA-256）", "Expected hash (MD5 / SHA-1 / SHA-256)")) },
                            placeholder = { Text(tr("粘贴官方提供的校验值", "Paste the official checksum")) },
                            singleLine = true,
                            shape = RoundedCornerShape(14.dp),
                            trailingIcon = {
                                Row {
                                    if (expectedHash.isNotEmpty()) {
                                        IconButton(onClick = { expectedHash = "" }) {
                                            Icon(Icons.Filled.Close, contentDescription = tr("清空", "Clear"))
                                        }
                                    } else {
                                        IconButton(onClick = {
                                            val cm = context.getSystemService(Context.CLIPBOARD_SERVICE) as? ClipboardManager
                                            val clip = cm?.primaryClip?.getItemAt(0)?.text?.toString().orEmpty()
                                            if (clip.isNotBlank()) expectedHash = clip.trim()
                                        }) {
                                            Icon(Icons.Outlined.ContentPaste, contentDescription = tr("粘贴", "Paste"))
                                        }
                                    }
                                }
                            },
                        )

                        if (expectedHash.isNotBlank()) {
                            val matchedAlgo = result.matchedAlgorithm(expectedHash)
                            val matched = matchedAlgo != null
                            Surface(
                                color = if (matched) {
                                    MaterialTheme.colorScheme.primaryContainer
                                } else {
                                    MaterialTheme.colorScheme.errorContainer
                                },
                                contentColor = if (matched) {
                                    MaterialTheme.colorScheme.onPrimaryContainer
                                } else {
                                    MaterialTheme.colorScheme.onErrorContainer
                                },
                                shape = RoundedCornerShape(12.dp),
                                modifier = Modifier.fillMaxWidth(),
                            ) {
                                Row(
                                    modifier = Modifier.padding(horizontal = 12.dp, vertical = 10.dp),
                                    verticalAlignment = Alignment.CenterVertically,
                                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                                ) {
                                    Icon(
                                        imageVector = if (matched) Icons.Outlined.CheckCircle else Icons.Outlined.ErrorOutline,
                                        contentDescription = null,
                                        modifier = Modifier.size(18.dp),
                                    )
                                    Text(
                                        text = if (matched) tr("✓ 校验一致（$matchedAlgo）", "✓ Checksum matches ($matchedAlgo)") else tr("✗ 哈希不匹配", "✗ Hash mismatch"),
                                        style = MaterialTheme.typography.bodyMedium,
                                        fontWeight = FontWeight.Medium,
                                    )
                                }
                            }
                        }
                    }
                }
            }
        },
        confirmButton = {
            val result = hashes
            if (result != null) {
                TextButton(
                    onClick = {
                        val allText = buildString {
                            append(tr("文件名：", "File name:")).append(fileName).append('\n')
                            append("MD5：").append(result.md5).append('\n')
                            append("SHA-1：").append(result.sha1).append('\n')
                            append("SHA-256：").append(result.sha256)
                        }
                        copyHashToClipboard(context, "file_hashes", allText, tr("三项哈希已复制", "All three hashes copied"))
                    },
                ) {
                    Icon(Icons.Outlined.ContentCopy, contentDescription = null, modifier = Modifier.size(16.dp))
                    Spacer(Modifier.width(4.dp))
                    Text(tr("一键复制", "Copy all"))
                }
            }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) { Text(tr("关闭", "Close")) }
        },
    )
}

@Composable
private fun HashValueRow(label: String, value: String, context: Context) {
    Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween,
        ) {
            Text(label, style = MaterialTheme.typography.labelMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
            IconButton(
                onClick = { copyHashToClipboard(context, label, value, tr("$label 已复制", "$label copied")) },
                modifier = Modifier.size(28.dp),
            ) {
                Icon(Icons.Outlined.ContentCopy, contentDescription = tr("复制 $label", "Copy $label"), modifier = Modifier.size(16.dp))
            }
        }
        SelectionContainer {
            Text(
                text = value,
                style = MaterialTheme.typography.bodySmall.copy(fontFamily = FontFamily.Monospace),
            )
        }
    }
}

private fun copyHashToClipboard(context: Context, label: String, text: String, toast: String) {
    copyTextToClipboard(context, label, text, toast)
}

@Composable
private fun DownloadDetailField(label: String, value: String, isError: Boolean = false) {
    Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
        Text(label, style = MaterialTheme.typography.labelMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
        SelectionContainer {
            Text(
                value, style = MaterialTheme.typography.bodyMedium,
                color = if (isError) MaterialTheme.colorScheme.error else MaterialTheme.colorScheme.onSurface,
            )
        }
    }
}

@Composable
private fun DownloadDetailStatus(status: Int, text: String) {
    val colors = MaterialTheme.colorScheme
    val container by animateColorAsState(
        targetValue = when (status) {
            DownloadTaskEntity.STATUS_DOWNLOADING -> colors.primaryContainer
            DownloadTaskEntity.STATUS_FAILED -> colors.errorContainer
            DownloadTaskEntity.STATUS_COMPLETED -> colors.tertiaryContainer
            else -> colors.surfaceContainerHigh
        },
        animationSpec = effectsDefault(),
        label = "downloadDetailStatusContainer",
    )
    val foreground by animateColorAsState(
        targetValue = when (status) {
            DownloadTaskEntity.STATUS_DOWNLOADING -> colors.onPrimaryContainer
            DownloadTaskEntity.STATUS_FAILED -> colors.onErrorContainer
            DownloadTaskEntity.STATUS_COMPLETED -> colors.onTertiaryContainer
            else -> colors.onSurfaceVariant
        },
        animationSpec = effectsFast(),
        label = "downloadDetailStatusForeground",
    )
    Surface(color = container, contentColor = foreground, shape = RoundedCornerShape(6.dp)) {
        AnimatedContent(
            targetState = text,
            transitionSpec = {
                (fadeIn(effectsDefault()) + scaleIn(spatialFast(), initialScale = 0.94f))
                    .togetherWith(fadeOut(effectsFast()))
                    .using(SizeTransform { _, _ -> spatialDefault() })
            },
            label = "downloadDetailStatus",
        ) { displayedText ->
            Text(
                text = displayedText,
                style = MaterialTheme.typography.labelMedium,
                modifier = Modifier.padding(horizontal = 8.dp, vertical = 4.dp),
            )
        }
    }
}

@Composable
private fun DownloadDiagnosticsRows(
    id: Long,
    stats: StateFlow<Map<Long, DownloadStats>>,
    terminal: DownloadDiagnostics?,
) {
    val diagnosticsFlow = remember(stats, id) {
        stats.map { it[id]?.diagnostics }.distinctUntilChanged()
    }
    val diagnostics by diagnosticsFlow.collectAsStateWithLifecycle(initialValue = stats.value[id]?.diagnostics)
    val current = diagnostics ?: terminal ?: return
    if (current.httpProtocolDescription.isNotEmpty()) {
        DownloadDetailField(tr("实际 HTTP 协议", "Actual HTTP protocol"), current.httpProtocolDescription)
    }
    current.lastHttpStatus?.let { DownloadDetailField(tr("最近 HTTP 响应", "Last HTTP response"), it.toString()) }
    DownloadDetailField(tr("开始接收", "Started receiving"), formatDiagnosticsDuration(current.firstByteMillis))
    DownloadDetailField(tr("传输用时", "Transfer time"), formatDiagnosticsDuration(current.transferMillis))
}

private fun formatDiagnosticsDuration(millis: Long?): String {
    if (millis == null) return "--"
    val safeMillis = millis.coerceAtLeast(0L)
    if (safeMillis < 1_000L) return "$safeMillis ms"
    val seconds = String.format(Locale.ROOT, "%.1f", safeMillis / 1_000.0).removeSuffix(".0")
    return tr("$seconds 秒", "$seconds s")
}

/** 曲线仅在详情打开时订阅和创建，不在长列表中常驻图表。 */
@Composable
private fun DownloadSpeedHistory(id: Long, speedSeries: StateFlow<Map<Long, List<Long>>>) {
    val seriesFlow = remember(speedSeries, id) { speedSeries.map { it[id].orEmpty() }.distinctUntilChanged() }
    val samples by seriesFlow.collectAsStateWithLifecycle(initialValue = speedSeries.value[id].orEmpty())
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Text(tr("最近一分钟速度", "Speed in the last minute"), style = MaterialTheme.typography.labelLarge)
        if (samples.size >= 2) SpeedChart(samples = samples, modifier = Modifier.fillMaxWidth())
        else Text(
            tr("下载开始后会显示速度曲线", "Speed chart appears once downloads start"),
            style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant,
        )
    }
}

@Composable
private fun DeleteTaskDialogHost(
    id: Long,
    tasks: StateFlow<List<DownloadTaskEntity>>,
    onDismiss: () -> Unit,
    onConfirm: (Boolean) -> Unit,
) {
    val taskFlow = remember(tasks, id) { tasks.map { it.firstOrNull { task -> task.id == id } }.distinctUntilChanged() }
    val task by taskFlow.collectAsStateWithLifecycle(initialValue = tasks.value.firstOrNull { it.id == id })
    val current = task
    if (current == null) {
        LaunchedEffect(id) { onDismiss() }
        return
    }
    DeleteConfirmDialog(current, onDismiss, onConfirm)
}

@Composable
private fun DeleteAllConfirmDialog(
    taskCount: Int,
    hasCompletedFile: Boolean,
    onDismiss: () -> Unit,
    onConfirm: (Boolean) -> Unit,
) {
    var deleteLocal by rememberSaveable { mutableStateOf(false) }
    AlertDialog(
        onDismissRequest = onDismiss,
        shape = RoundedCornerShape(24.dp),
        title = { Text(tr("删除全部 $taskCount 项任务？", "Delete all $taskCount tasks?")) },
        text = {
            Column(
                modifier = Modifier.verticalScroll(rememberScrollState()),
                verticalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                Text(tr("这会删除「下载」和「已完成」中的全部任务记录，并清除未完成任务的临时文件。记录无法恢复。", "This removes all task records in Download and Completed, and clears temporary files of unfinished tasks. Records cannot be recovered."))
                if (hasCompletedFile) {
                    DeleteLocalFileOption(deleteLocal) { deleteLocal = it }
                    Text(
                        tr("勾选后会同时删除已保存的文件或整个文件夹，无法恢复。", "Also deletes saved files or entire folders. This cannot be undone."),
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                    )
                }
            }
        },
        confirmButton = {
            Button(
                onClick = { onConfirm(deleteLocal && hasCompletedFile) },
                modifier = Modifier.heightIn(min = 48.dp),
                shape = RoundedCornerShape(16.dp),
                colors = ButtonDefaults.buttonColors(containerColor = MaterialTheme.colorScheme.error),
            ) { Text(tr("全部删除", "Delete all")) }
        },
        dismissButton = {
            TextButton(onClick = onDismiss, modifier = Modifier.heightIn(min = 48.dp)) { Text(tr("取消", "Cancel")) }
        },
    )
}

@Composable
private fun DeleteLocalFileOption(checked: Boolean, onCheckedChange: (Boolean) -> Unit) {
    Row(
        modifier = Modifier.fillMaxWidth().heightIn(min = 48.dp)
            .toggleable(value = checked, role = Role.Checkbox, onValueChange = onCheckedChange),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(8.dp),
    ) {
        Checkbox(checked = checked, onCheckedChange = null)
        Text(tr("同时删除本地文件或文件夹", "Also delete local files or folders"), style = MaterialTheme.typography.bodyMedium, modifier = Modifier.weight(1f))
    }
}

/** 截图演示数据只存在于此入口；无数据库、ViewModel、网络请求或下载启动。 */
@Composable
internal fun DownloadPreviewContent() {
    val demoTasks = remember {
        listOf(
            DownloadTaskEntity(
                id = 1, url = "https://example.com/film.mp4", fileName = "山野之间 · 旅行影像.mp4",
                totalSize = 1_610_612_736, downloadedSize = 612_032_840,
                status = DownloadTaskEntity.STATUS_DOWNLOADING, createTime = 0,
            ),
            DownloadTaskEntity(
                id = 2, url = "https://example.com/archive.zip", fileName = "设计资料与项目归档.zip",
                totalSize = 268_435_456, downloadedSize = 134_217_728,
                status = DownloadTaskEntity.STATUS_PAUSED, createTime = 0,
            ),
            DownloadTaskEntity(
                id = 3, url = "https://example.com/completed.mp4", fileName = "周末骑行记录.mp4",
                totalSize = 104_857_600, downloadedSize = 104_857_600,
                status = DownloadTaskEntity.STATUS_COMPLETED, savePath = "/preview/Download/周末骑行记录.mp4",
                avgSpeed = 8_388_608, createTime = 0,
            ),
        )
    }
    val tasks = remember { MutableStateFlow(demoTasks) }
    val stats = remember {
        MutableStateFlow(mapOf(1L to DownloadStats(speed = 12_582_912, remainMillis = 79_000, chunkCount = 8, connectionLimit = 16)))
    }
    DownloadPageContent(
        listItems = demoTasks.map { it.toDownloadListItem() }, tasks = tasks, stats = stats,
        onAdd = {}, onPause = {}, onResume = {}, onOpen = {}, onInstall = {},
        onDetails = {}, onRemove = {}, onPauseAll = {}, onResumeAll = {}, onDeleteAll = {},
    )
}

/** Completed-only preview verifies open, preview, details and remove actions remain reachable. */
@Composable
internal fun DownloadCompletedPreviewContent() {
    val completed = remember {
        listOf(
            DownloadTaskEntity(
                id = 11,
                url = "https://example.com/ride.mp4",
                fileName = "周末骑行记录.mp4",
                totalSize = 104_857_600,
                downloadedSize = 104_857_600,
                status = DownloadTaskEntity.STATUS_COMPLETED,
                savePath = "/preview/Download/周末骑行记录.mp4",
                avgSpeed = 8_388_608,
                createTime = 0,
            ),
            DownloadTaskEntity(
                id = 12,
                url = "https://example.com/app.apk",
                fileName = "示例应用.apk",
                totalSize = 28_311_552,
                downloadedSize = 28_311_552,
                status = DownloadTaskEntity.STATUS_COMPLETED,
                savePath = "/preview/Download/示例应用.apk",
                avgSpeed = 5_242_880,
                createTime = 0,
            ),
        )
    }
    val tasks = remember { MutableStateFlow(completed) }
    val stats = remember { MutableStateFlow(emptyMap<Long, DownloadStats>()) }
    DownloadPageContent(
        listItems = completed.map { it.toDownloadListItem() },
        tasks = tasks,
        stats = stats,
        onAdd = {}, onPause = {}, onResume = {}, onOpen = {}, onInstall = {},
        onDetails = {}, onRemove = {}, onPauseAll = {}, onResumeAll = {},
        onDeleteAll = {}, initialCompletedTab = true,
    )
}

@Composable
private fun DeleteConfirmDialog(
    task: DownloadTaskEntity,
    onDismiss: () -> Unit,
    onConfirm: (deleteLocal: Boolean) -> Unit
) {
    var deleteLocal by rememberSaveable(task.id) { mutableStateOf(false) }
    val hasLocalFile = task.status == DownloadTaskEntity.STATUS_COMPLETED && task.savePath.isNotBlank()

    AlertDialog(
        onDismissRequest = onDismiss,
        shape = RoundedCornerShape(24.dp),
        title = { Text(tr("删除下载任务", "Delete download")) },
        text = {
            Column(modifier = Modifier.verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                Text(
                    text = tr("确定删除「${task.fileName}」吗？", "Delete \"${task.fileName}\"?"),
                    style = MaterialTheme.typography.bodyMedium
                )
                if (hasLocalFile) {
                    DeleteLocalFileOption(deleteLocal) { deleteLocal = it }
                }
                Text(
                    text = if (hasLocalFile) {
                        tr("勾选后将一并删除已保存的本地文件或整个文件夹，且不可恢复。", "Also deletes saved local files or the entire folder. Cannot be undone.")
                    } else if (task.status == DownloadTaskEntity.STATUS_COMPLETED) {
                        tr("该任务没有已完成的本地文件。", "This task has no completed local file.")
                    } else {
                        tr("该任务尚未完成，删除后将同时清除已下载的临时文件，且不可恢复。", "This task is unfinished. Deleting it also clears downloaded temporary files. Cannot be undone.")
                    },
                    style = MaterialTheme.typography.labelSmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }
        },
        confirmButton = {
            Button(
                onClick = { onConfirm(deleteLocal && hasLocalFile) },
                modifier = Modifier.heightIn(min = 48.dp),
                shape = RoundedCornerShape(16.dp),
                colors = ButtonDefaults.buttonColors(
                    containerColor = MaterialTheme.colorScheme.error
                )
            ) { Text(tr("删除", "Delete")) }
        },
        dismissButton = {
            TextButton(onClick = onDismiss, modifier = Modifier.heightIn(min = 48.dp)) { Text(tr("取消", "Cancel")) }
        }
    )
}

private fun openSavedFile(context: android.content.Context, savePath: String, fileName: String) {
    if (savePath.isBlank()) {
        SnackbarController.show(tr("文件不存在或已被删除", "File does not exist or was deleted"))
        return
    }
    runCatching {
        val uri = if (savePath.startsWith("content://")) {
            Uri.parse(savePath)
        } else {
            val file = File(savePath)
            check(file.isFile) { tr("文件不存在或已被删除", "File does not exist or was deleted") }
            // Android 7.0+ 禁止暴露 file:// URI，必须经 FileProvider 转 content://
            FileProvider.getUriForFile(context, "${context.packageName}.fileprovider", file)
        }
        val mime = context.contentResolver.getType(uri).orEmpty()
        val kind = com.yunget.app.ui.preview.PreviewTypes.kindOf(fileName) ?: when {
            mime.startsWith("video/") -> com.yunget.app.ui.preview.PreviewKind.VIDEO
            mime.startsWith("audio/") -> com.yunget.app.ui.preview.PreviewKind.AUDIO
            mime.startsWith("image/") -> com.yunget.app.ui.preview.PreviewKind.IMAGE
            else -> null
        }
        if (kind != null && kind != com.yunget.app.ui.preview.PreviewKind.TEXT) {
            com.yunget.app.ui.preview.PreviewLauncher.openMedia(listOf(
                com.yunget.app.ui.preview.PreviewMedia(uri.toString(), kind, title = fileName)
            ), title = fileName)
            return
        }
        val intent = Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(uri, "*/*")
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        context.startActivity(Intent.createChooser(intent, tr("打开文件", "Open file")))
    }.onFailure {
        SnackbarController.show(tr("文件不存在或无法打开", "File does not exist or cannot be opened"))
    }
}

private fun openDownloadFolder(context: android.content.Context) {
    val candidates = listOf(
        Intent(android.app.DownloadManager.ACTION_VIEW_DOWNLOADS),
        Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(
                Uri.parse("content://com.android.externalstorage.documents/document/primary%3ADownload"),
                "vnd.android.document/directory",
            )
        },
        Intent(Intent.ACTION_GET_CONTENT).apply {
            type = "*/*"
            addCategory(Intent.CATEGORY_OPENABLE)
        },
    )
    for (intent in candidates) {
        val opened = runCatching {
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            context.startActivity(intent)
        }.isSuccess
        if (opened) return
    }
    SnackbarController.show(tr("未能找到可用的系统文件管理器，请手动查看 Download 目录", "No usable system file manager found. Please open the Download folder manually"))
}

/** 安装 APK：检查「安装未知来源应用」权限（Android 8+），若带 expectedSha256 则先校验完整性再调起系统安装器 */
internal fun installApk(
    context: android.content.Context,
    scope: kotlinx.coroutines.CoroutineScope,
    savePath: String,
    fileName: String,
    expectedSha256: String? = null,
) {
    if (savePath.isBlank()) {
        SnackbarController.show(tr("文件不存在", "File does not exist"))
        return
    }
    // Android 8+：需先授予「安装未知来源应用」
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
        !context.packageManager.canRequestPackageInstalls()
    ) {
        SnackbarController.show(tr("请先允许安装未知来源应用", "Please allow installing from unknown sources first"))
        val intent = Intent(
            Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
            Uri.parse("package:${context.packageName}")
        )
        runCatching { context.startActivity(intent) }.onFailure {
            SnackbarController.show(tr("无法打开设置", "Cannot open settings"))
        }
        return
    }
    val launchInstaller: () -> Unit = {
        runCatching {
            val uri = if (savePath.startsWith("content://")) {
                Uri.parse(savePath)
            } else {
                val file = File(savePath)
                check(file.isFile) { tr("文件不存在或已被删除", "File does not exist or was deleted") }
                // Android 7.0+ 禁止暴露 file:// URI，必须经 FileProvider 转 content://
                FileProvider.getUriForFile(context, "${context.packageName}.fileprovider", file)
            }
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            context.startActivity(Intent.createChooser(intent, tr("安装应用", "Install app")))
        }.onFailure {
            SnackbarController.show(tr("无法打开安装器", "Cannot open installer"))
        }
    }
    if (expectedSha256.isNullOrBlank()) {
        launchInstaller()
        return
    }
    scope.launch {
        val matched = UpdateChecker.verifyFileSha256(context, savePath, expectedSha256)
        if (!matched) {
            SnackbarController.show(tr("安装包 SHA-256 校验失败，文件可能已损坏，已阻止安装", "APK SHA-256 verification failed; the file may be corrupted. Installation blocked"))
            return@launch
        }
        launchInstaller()
    }
}

@Composable
private fun AddDownloadDialog(
    onDismiss: () -> Unit,
    onConfirmBatch: (List<Pair<String, String>>) -> Unit
) {
    var url by rememberSaveable { mutableStateOf("") }
    var name by rememberSaveable { mutableStateOf("") }
    val parsedLines = remember(url) {
        url.lineSequence()
            .map { it.trim() }
            .filter { it.isNotEmpty() }
            .distinct()
            .toList()
    }
    val isBatch = parsedLines.size > 1

    fun deriveName(link: String): String =
        if (com.yunget.app.data.download.MagnetLink.isMagnet(link)) {
            com.yunget.app.data.download.MagnetLink.displayName(link)
        } else {
            link.substringBefore('?').substringAfterLast('/').ifBlank { "download.bin" }.take(80)
        }

    AlertDialog(
        onDismissRequest = onDismiss,
        shape = RoundedCornerShape(24.dp),
        title = { Text(if (isBatch) tr("批量添加下载任务", "Batch add download tasks") else tr("添加下载任务", "Add download")) },
        text = {
            Column(modifier = Modifier.verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(16.dp)) {
                val freeBytes = remember {
                    runCatching { Environment.getExternalStorageDirectory().usableSpace }.getOrDefault(0L)
                }
                Text(
                    text = if (isBatch) {
                        tr("已识别 ${parsedLines.size} 条链接，将自动推断文件名并批量入队。当前存储可用空间：${formatDownloadSize(freeBytes)}", "Detected ${parsedLines.size} links; file names are inferred automatically and queued. Free storage: ${formatDownloadSize(freeBytes)}")
                    } else {
                        tr("保存到设置的下载目录（默认 ${Environment.DIRECTORY_DOWNLOADS}），当前存储可用空间：${formatDownloadSize(freeBytes)}。支持换行粘贴多条链接批量下载。", "Saved to the configured download folder (default ${Environment.DIRECTORY_DOWNLOADS}). Free storage: ${formatDownloadSize(freeBytes)}. Paste multiple links on separate lines for batch download.")
                    },
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
                OutlinedTextField(
                    value = url,
                    onValueChange = {
                        url = it
                        val lines = it.lineSequence().map { l -> l.trim() }.filter { l -> l.isNotEmpty() }.toList()
                        if (lines.size == 1 && name.isBlank()) {
                            name = deriveName(lines.first())
                        }
                    },
                    modifier = Modifier.fillMaxWidth(),
                    label = { Text(tr("文件、直播或磁力链接（可多行）", "File, live stream or magnet links (one per line)")) },
                    shape = RoundedCornerShape(16.dp),
                    keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Uri),
                    minLines = 1,
                    maxLines = 4
                )
                if (!isBatch) {
                    OutlinedTextField(
                        value = name,
                        onValueChange = { name = it },
                        modifier = Modifier.fillMaxWidth(),
                        label = { Text(tr("保存文件名", "File name")) },
                        shape = RoundedCornerShape(16.dp),
                        singleLine = true
                    )
                }
            }
        },
        confirmButton = {
            Button(
                onClick = {
                    val entries = if (isBatch) {
                        parsedLines.map { it to deriveName(it) }
                    } else {
                        val single = parsedLines.first()
                        listOf(single to name.trim().ifBlank { deriveName(single) })
                    }
                    onConfirmBatch(entries)
                },
                enabled = parsedLines.isNotEmpty() && (
                    isBatch || name.isNotBlank() || com.yunget.app.data.download.MagnetLink.isMagnet(parsedLines.first())
                    ),
                modifier = Modifier.heightIn(min = 48.dp),
                shape = RoundedCornerShape(16.dp)
            ) { Text(if (isBatch) tr("批量下载 (${parsedLines.size})", "Batch download (${parsedLines.size})") else tr("开始下载", "Start download")) }
        },
        dismissButton = {
            TextButton(onClick = onDismiss, modifier = Modifier.heightIn(min = 48.dp)) { Text(tr("取消", "Cancel")) }
        }
    )
}
