import { L10n, Lang } from '../common/L10n';
import { formatBytes, formatDuration, formatSpeed, guessFileNameFromUrl } from '../common/Format';
import { isPreviewable } from '../common/PreviewTypes';
import { platformLabel, platformLogo } from '../common/Providers';
import { DownloadStatus, DownloadTask, ResolvedItem } from '../model/Models';
import { PreviewView } from './PreviewView';

const FILTER_LABELS_ZH: string[] = ['全部', '下载中', '已暂停', '已完成', '失败'];
const FILTER_LABELS_EN: string[] = ['All', 'Active', 'Paused', 'Completed', 'Failed'];
const FILTER_KEYS: string[] = ['all', 'active', 'paused', 'completed', 'failed'];

function statusText(status: DownloadStatus): string {
  switch (status) {
    case 'queued':
      return L10n.t('排队中', 'Queued');
    case 'running':
      return L10n.t('下载中', 'Downloading');
    case 'paused':
      return L10n.t('已暂停', 'Paused');
    case 'completed':
      return L10n.t('已完成', 'Completed');
    default:
      return L10n.t('失败', 'Failed');
  }
}

function progressText(task: DownloadTask): string {
  if (task.totalBytes > 0) {
    return `${formatBytes(task.downloadedBytes)} / ${formatBytes(task.totalBytes)} · ${Math.round(progressRatio(task) * 100)}%`;
  }
  if (task.downloadedBytes > 0) {
    return formatBytes(task.downloadedBytes);
  }
  return '';
}

/** 进度比例直接读字段（不依赖 DownloadTask.progress getter），保证 @ObjectLink 能追踪到依赖。 */
function progressRatio(task: DownloadTask): number {
  if (task.totalBytes <= 0) {
    return 0;
  }
  const ratio = task.downloadedBytes / task.totalBytes;
  if (ratio < 0) {
    return 0;
  }
  return ratio > 1 ? 1 : ratio;
}

function etaSeconds(task: DownloadTask): number {
  if (task.status !== 'running' || task.totalBytes <= 0 || task.speedBps <= 0) {
    return 0;
  }
  const remaining = task.totalBytes - task.downloadedBytes;
  if (remaining <= 0) {
    return 0;
  }
  return remaining / task.speedBps;
}

function progressLine(task: DownloadTask): string {
  let text = progressText(task);
  if (task.status === 'running') {
    if (task.speedBps > 0) {
      text += ` · ${formatSpeed(task.speedBps)}`;
    }
    const eta = etaSeconds(task);
    if (eta > 0) {
      text += ` · ${L10n.t('剩余', 'ETA')} ${formatDuration(eta)}`;
    }
    if (task.activeRequests > 0) {
      text += ` · ${L10n.t(`${task.activeRequests} 线程`, `${task.activeRequests} conn`)}`;
    }
  }
  return text;
}

function statusColor(status: DownloadStatus): ResourceColor {
  if (status === 'completed') {
    return $r('sys.color.confirm');
  }
  if (status === 'failed') {
    return $r('sys.color.warning');
  }
  if (status === 'running') {
    return $r('sys.color.brand');
  }
  return $r('sys.color.font_secondary');
}

/**
 * 单个下载任务卡：@ObjectLink 订阅 @Observed DownloadTask，进度/速度/线程变化只在卡片内部重绘，
 * 卡片本身不会被 ForEach 反复销毁重建（不会再重放入场位移动画，图标和进度条不再乱跳）。
 */
@Component
struct DownloadTaskCard {
  @ObjectLink task: DownloadTask;
  @Prop selectMode: boolean = false;
  @Prop selected: boolean = false;
  @Prop highlighted: boolean = false;
  onPause: (id: string) => void = () => {};
  onResume: (id: string) => void = () => {};
  onRetry: (id: string) => void = () => {};
  onExport: (id: string) => void = () => {};
  onRemoveRequest: (task: DownloadTask) => void = () => {};
  onOpen: (task: DownloadTask) => void = () => {};
  onToggleSelect: (id: string, checked: boolean) => void = () => {};

  build() {
    Column() {
      Row() {
        if (this.selectMode) {
          Checkbox({ name: this.task.id, group: 'downloads' })
            .select(this.selected)
            .onChange((value: boolean) => {
              this.onToggleSelect(this.task.id, value);
            })
            .margin({ right: 8 })
        }
        Stack() {
          if (platformLogo(this.task.platform) !== undefined) {
            Image(platformLogo(this.task.platform))
              .width(26)
              .height(26)
              .objectFit(ImageFit.Contain)
          } else {
            SymbolGlyph($r('sys.symbol.doc_text'))
              .fontSize(20)
              .fontColor([statusColor(this.task.status)])
          }
        }
        .width(38)
        .height(38)
        .borderRadius(12)
        .backgroundColor($r('sys.color.comp_background_tertiary'))
        .margin({ right: 10 })
        Column() {
          Text(this.task.name)
            .fontSize(15)
            .fontColor($r('sys.color.font_primary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(`${platformLabel(this.task.platform)} · ${statusText(this.task.status)}`)
            .fontSize(12)
            .fontWeight(this.task.status === 'running' ? FontWeight.Medium : FontWeight.Regular)
            .fontColor(statusColor(this.task.status))
            .margin({ top: 4 })
            .animation({ duration: 200, curve: Curve.EaseOut })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        if (!this.selectMode) {
          if (this.task.status === 'running' || this.task.status === 'queued') {
            Button(L10n.t('暂停', 'Pause'))
              .height(34)
              .fontSize(13)
              .buttonStyle(ButtonStyleMode.NORMAL)
              .onClick(() => {
                this.onPause(this.task.id);
              })
          } else if (this.task.status === 'paused') {
            Button(L10n.t('继续', 'Resume'))
              .height(34)
              .fontSize(13)
              .buttonStyle(ButtonStyleMode.EMPHASIZED)
              .onClick(() => {
                this.onResume(this.task.id);
              })
          } else if (this.task.status === 'failed') {
            Button(L10n.t('重试', 'Retry'))
              .height(34)
              .fontSize(13)
              .buttonStyle(ButtonStyleMode.EMPHASIZED)
              .onClick(() => {
                this.onRetry(this.task.id);
              })
          } else if (this.task.status === 'completed') {
            Button(L10n.t('导出', 'Export'))
              .height(34)
              .fontSize(13)
              .buttonStyle(ButtonStyleMode.NORMAL)
              .onClick(() => {
                this.onExport(this.task.id);
              })
          }
        }
      }
      .width('100%')

      if (this.task.status !== 'completed' && this.task.status !== 'failed') {
        Progress({
          value: Math.round(progressRatio(this.task) * 100),
          total: 100,
          type: ProgressType.Linear
        })
          .width('100%')
          .color($r('sys.color.brand'))
          .margin({ top: 10 })
      }

      Row() {
        Text(progressLine(this.task))
          .fontSize(12)
          .fontColor($r('sys.color.font_secondary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
        if (this.task.error.length > 0 && !this.selectMode) {
          Text(this.task.error)
            .fontSize(12)
            .fontColor($r('sys.color.warning'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .constraintSize({ maxWidth: '50%' })
        }
        if (!this.selectMode && (this.task.status === 'completed' || this.task.status === 'failed')) {
          Button(L10n.t('移除', 'Remove'))
            .height(30)
            .fontSize(12)
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .fontColor($r('sys.color.warning'))
            .margin({ left: 4 })
            .onClick(() => {
              this.onRemoveRequest(this.task);
            })
        }
      }
      .width('100%')
      .margin({ top: 8 })
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .borderRadius(16)
    .shadow({ radius: 14, color: '#0F000000', offsetX: 0, offsetY: 4 })
    .border({
      width: 1,
      color: this.highlighted ? $r('sys.color.brand') : $r('sys.color.comp_background_list_card')
    })
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.98 })
    .onClick(() => {
      this.onOpen(this.task);
    })
  }
}

/** 下载任务详情卡：同样用 @ObjectLink 原地刷新，避免每个轮询周期整块重建。 */
@Component
struct DownloadTaskDetail {
  @ObjectLink task: DownloadTask;
  onPause: (id: string) => void = () => {};
  onResume: (id: string) => void = () => {};
  onRetry: (id: string) => void = () => {};
  onExport: (id: string) => void = () => {};
  onOpenLocal: (id: string) => void = () => {};
  onRemoveRequest: (task: DownloadTask) => void = () => {};
  onRenameRequest: (task: DownloadTask) => void = () => {};
  onOpenPreview: (task: DownloadTask) => void = () => {};

  private speedHistoryMax(): number {
    let max = 0;
    for (const value of this.task.speedHistory) {
      if (value > max) {
        max = value;
      }
    }
    return max;
  }

  /** 对齐安卓下载详情的实时速度曲线：每秒一个柱，最高柱代表窗口内峰值速度。 */
  @Builder
  speedChart() {
    Column() {
      Text(L10n.t(
        `速度曲线 · 最近 ${this.task.speedHistory.length} 秒（峰值 ${formatSpeed(this.speedHistoryMax())}）`,
        `Speed · last ${this.task.speedHistory.length}s (peak ${formatSpeed(this.speedHistoryMax())})`
      ))
        .fontSize(11)
        .fontColor($r('sys.color.font_secondary'))
        .width('100%')
      Row() {
        ForEach(this.task.speedHistory, (value: number, index: number) => {
          Column()
            .layoutWeight(1)
            .height(this.speedHistoryMax() > 0
              ? Math.max(2, Math.round(value / this.speedHistoryMax() * 36))
              : 2)
            .margin({ left: 1, right: 1 })
            .borderRadius(1)
            .backgroundColor($r('sys.color.brand'))
        }, (value: number, index: number) => `${index}-${Math.round(value)}`)
      }
      .width('100%')
      .height(38)
      .alignItems(VerticalAlign.Bottom)
      .margin({ top: 6 })
    }
    .width('100%')
    .margin({ top: 12 })
  }

  @Builder
  actions() {
    Flex({ wrap: FlexWrap.Wrap, alignItems: ItemAlign.Center }) {
      if (this.task.status === 'running' || this.task.status === 'queued') {
        Button(L10n.t('暂停', 'Pause'))
          .height(40)
          .fontSize(14)
          .buttonStyle(ButtonStyleMode.NORMAL)
          .onClick(() => {
            this.onPause(this.task.id);
          })
      } else if (this.task.status === 'paused') {
        Button(L10n.t('继续', 'Resume'))
          .height(40)
          .fontSize(14)
          .buttonStyle(ButtonStyleMode.EMPHASIZED)
          .onClick(() => {
            this.onResume(this.task.id);
          })
      } else if (this.task.status === 'failed') {
        Button(L10n.t('重试', 'Retry'))
          .height(40)
          .fontSize(14)
          .buttonStyle(ButtonStyleMode.EMPHASIZED)
          .onClick(() => {
            this.onRetry(this.task.id);
          })
      } else if (this.task.status === 'completed') {
        Button(L10n.t('打开', 'Open'))
          .height(40)
          .fontSize(14)
          .buttonStyle(ButtonStyleMode.EMPHASIZED)
          .enabled(this.task.filePath.length > 0)
          .margin({ right: 8, top: 4, bottom: 4 })
          .onClick(() => {
            this.onOpenLocal(this.task.id);
          })
        if (isPreviewable(this.task.name) && this.task.filePath.length > 0) {
          Button(L10n.t('预览', 'Preview'))
            .height(40)
            .fontSize(14)
            .buttonStyle(ButtonStyleMode.NORMAL)
            .margin({ right: 8, top: 4, bottom: 4 })
            .onClick(() => {
              this.onOpenPreview(this.task);
            })
        }
        Button(L10n.t('重命名', 'Rename'))
          .height(40)
          .fontSize(14)
          .buttonStyle(ButtonStyleMode.NORMAL)
          .margin({ right: 8, top: 4, bottom: 4 })
          .onClick(() => {
            this.onRenameRequest(this.task);
          })
        Button(L10n.t('导出', 'Export'))
          .height(40)
          .fontSize(14)
          .buttonStyle(ButtonStyleMode.NORMAL)
          .margin({ right: 8, top: 4, bottom: 4 })
          .onClick(() => {
            this.onExport(this.task.id);
          })
      }
      Button(L10n.t('移除', 'Remove'))
        .height(40)
        .fontSize(14)
        .buttonStyle(ButtonStyleMode.NORMAL)
        .margin({ left: 8, top: 4, bottom: 4 })
        .onClick(() => {
          this.onRemoveRequest(this.task);
        })
    }
    .width('100%')
    .margin({ top: 12 })
  }

  build() {
    Column() {
      Text(L10n.t('任务详情', 'Task details'))
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('sys.color.font_secondary'))
      Text(this.task.name)
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('sys.color.font_primary'))
        .margin({ top: 10 })
        .maxLines(3)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      Text(`${platformLabel(this.task.platform)} · ${statusText(this.task.status)}`)
        .fontSize(13)
        .fontWeight(FontWeight.Medium)
        .fontColor(statusColor(this.task.status))
        .margin({ top: 6 })
        .animation({ duration: 200, curve: Curve.EaseOut })

      if (this.task.status !== 'completed' && this.task.status !== 'failed') {
        Progress({
          value: Math.round(progressRatio(this.task) * 100),
          total: 100,
          type: ProgressType.Linear
        })
          .width('100%')
          .color($r('sys.color.brand'))
          .style({ enableSmoothEffect: true })
          .margin({ top: 16 })
      }

      Text(progressLine(this.task))
        .fontSize(13)
        .fontColor($r('sys.color.font_secondary'))
        .margin({ top: 10 })

      if ((this.task.status === 'running' || this.task.status === 'queued') && this.task.speedHistory.length >= 2) {
        this.speedChart()
      }

      if (this.task.status === 'running' || this.task.status === 'queued') {
        Text(L10n.t(
          `速度 ${formatSpeed(this.task.speedBps)} · 线程 ${this.task.activeRequests} · 剩余 ${etaSeconds(this.task) > 0 ? formatDuration(etaSeconds(this.task)) : '--'}`,
          `Speed ${formatSpeed(this.task.speedBps)} · ${this.task.activeRequests} conn · ETA ${etaSeconds(this.task) > 0 ? formatDuration(etaSeconds(this.task)) : '--'}`
        ))
          .fontSize(12)
          .fontColor($r('sys.color.brand'))
          .margin({ top: 6 })
      }

      if (this.task.error.length > 0) {
        Text(this.task.error)
          .fontSize(13)
          .fontColor($r('sys.color.warning'))
          .margin({ top: 8 })
      }

      if (this.task.url.length > 0) {
        Text(`${L10n.t('下载地址', 'URL')}: ${this.task.url}`)
          .fontSize(11)
          .fontColor($r('sys.color.font_tertiary'))
          .margin({ top: 10 })
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }

      if (this.task.filePath.length > 0) {
        Text(this.task.filePath)
          .fontSize(12)
          .fontColor($r('sys.color.font_tertiary'))
          .margin({ top: 10 })
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }

      this.actions()
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(20)
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .borderRadius(16)
    .shadow({ radius: 16, color: '#10000000', offsetX: 0, offsetY: 4 })
  }
}

@Component
export struct DownloadsView {
  @Prop lang: Lang = 'zh';
  @Prop isWide: boolean = false;
  // @Link 共享 Index 的 @State 任务数组：元素保持 @Observed 对象身份，任务卡 @ObjectLink 才能原地刷新
  @Link tasks: DownloadTask[];
  @State selectedTaskId: string = '';
  @State keyword: string = '';
  @State filterIndex: number = 0;
  @State selectMode: boolean = false;
  @State selectedIds: string[] = [];
  @State narrowDetail: boolean = false;
  @State showTaskDialog: boolean = false;
  @State taskDialogMode: string = 'add';
  @State dialogUrl: string = '';
  @State dialogName: string = '';
  @State dialogError: string = '';
  @State dialogBusy: boolean = false;
  @State renameTargetId: string = '';
  @State previewTask: DownloadTask | null = null;
  onPause: (id: string) => void = () => {};
  onResume: (id: string) => void = () => {};
  onRetry: (id: string) => void = () => {};
  onExport: (id: string) => void = () => {};
  onOpenLocal: (id: string) => void = () => {};
  onRemove: (id: string, deleteFile: boolean) => void = () => {};
  onAddManual: (url: string, name: string) => Promise<void> = async () => {};
  onRename: (id: string, newName: string) => Promise<void> = async () => {};

  private filterLabels(): string[] {
    return this.lang === 'en' ? FILTER_LABELS_EN : FILTER_LABELS_ZH;
  }

  private filterOptions(): SelectOption[] {
    const labels = this.filterLabels();
    const options: SelectOption[] = [];
    for (const label of labels) {
      options.push({ value: label });
    }
    return options;
  }

  private filterValue(): string {
    const labels = this.filterLabels();
    if (this.filterIndex >= 0 && this.filterIndex < labels.length) {
      return labels[this.filterIndex];
    }
    return labels[0];
  }

  private filterKey(): string {
    const index = this.filterIndex >= 0 && this.filterIndex < FILTER_KEYS.length ? this.filterIndex : 0;
    return FILTER_KEYS[index];
  }

  private matchesFilter(task: DownloadTask): boolean {
    switch (this.filterKey()) {
      case 'active':
        return task.status === 'running' || task.status === 'queued';
      case 'paused':
        return task.status === 'paused';
      case 'completed':
        return task.status === 'completed';
      case 'failed':
        return task.status === 'failed';
      default:
        return true;
    }
  }

  private visibleTasks(): DownloadTask[] {
    const needle = this.keyword.trim().toLowerCase();
    return this.tasks.filter((task: DownloadTask) => {
      if (!this.matchesFilter(task)) {
        return false;
      }
      if (needle.length === 0) {
        return true;
      }
      return task.name.toLowerCase().indexOf(needle) >= 0 ||
        platformLabel(task.platform).toLowerCase().indexOf(needle) >= 0;
    });
  }

  /**
   * 任务卡的 ForEach key 只放「结构可能变化」的字段（id / 状态 / 勾选 / 高亮 / 多选模式）。
   * 进度字节、速度、线程数每 250ms 变化一次，放进 key 会让卡片每分钟重建 240 次并重放入场动画，
   * 导致图标和进度条一起乱跳；这些数值改由 DownloadTaskCard 内部的 @ObjectLink 原地刷新。
   */
  private taskKey(task: DownloadTask): string {
    const selected = this.selectedIds.indexOf(task.id) >= 0 ? '1' : '0';
    const highlighted = this.isWide && !this.selectMode && task.id === this.activeTaskId() ? '1' : '0';
    return `${task.id}|${task.status}|${selected}|${highlighted}|${this.selectMode ? 's' : 'n'}`;
  }

  private runningCount(): number {
    return this.tasks.filter((task: DownloadTask) => task.status === 'running' || task.status === 'queued').length;
  }

  private completedCount(): number {
    return this.tasks.filter((task: DownloadTask) => task.status === 'completed').length;
  }

  private resumableCount(): number {
    return this.tasks.filter((task: DownloadTask) => task.status === 'paused' || task.status === 'failed').length;
  }

  private totalSpeedBps(): number {
    let total = 0;
    for (const task of this.tasks) {
      if (task.status === 'running' && task.speedBps > 0) {
        total += task.speedBps;
      }
    }
    return total;
  }

  private isSelected(id: string): boolean {
    return this.selectedIds.indexOf(id) >= 0;
  }

  private toggleSelect(id: string, checked: boolean): void {
    if (checked) {
      if (this.selectedIds.indexOf(id) < 0) {
        const next = this.selectedIds.slice();
        next.push(id);
        this.selectedIds = next;
      }
    } else {
      this.selectedIds = this.selectedIds.filter((value: string) => value !== id);
    }
  }

  private visibleIds(): string[] {
    const ids: string[] = [];
    for (const task of this.visibleTasks()) {
      ids.push(task.id);
    }
    return ids;
  }

  private allVisibleSelected(): boolean {
    const ids = this.visibleIds();
    if (ids.length === 0) {
      return false;
    }
    return ids.every((id: string) => this.selectedIds.indexOf(id) >= 0);
  }

  private toggleSelectAll(): void {
    if (this.allVisibleSelected()) {
      const visible = this.visibleIds();
      this.selectedIds = this.selectedIds.filter((id: string) => visible.indexOf(id) < 0);
    } else {
      const next = this.selectedIds.slice();
      for (const id of this.visibleIds()) {
        if (next.indexOf(id) < 0) {
          next.push(id);
        }
      }
      this.selectedIds = next;
    }
  }

  private selectedTasks(): DownloadTask[] {
    return this.tasks.filter((task: DownloadTask) => this.selectedIds.indexOf(task.id) >= 0);
  }

  private bulkPause(): void {
    for (const task of this.selectedTasks()) {
      if (task.status === 'running' || task.status === 'queued') {
        this.onPause(task.id);
      }
    }
    this.selectedIds = [];
  }

  private bulkResume(): void {
    for (const task of this.selectedTasks()) {
      if (task.status === 'paused' || task.status === 'failed') {
        this.onResume(task.id);
      }
    }
    this.selectedIds = [];
  }

  private bulkRetry(): void {
    for (const task of this.selectedTasks()) {
      if (task.status === 'failed') {
        this.onRetry(task.id);
      }
    }
    this.selectedIds = [];
  }

  private bulkRemove(deleteFile: boolean): void {
    for (const id of this.selectedIds.slice()) {
      this.onRemove(id, deleteFile);
    }
    this.selectedIds = [];
    this.selectMode = false;
  }

  private pauseAll(): void {
    for (const task of this.tasks.slice()) {
      if (task.status === 'running' || task.status === 'queued') {
        this.onPause(task.id);
      }
    }
  }

  private startAll(): void {
    for (const task of this.tasks.slice()) {
      if (task.status === 'paused') {
        this.onResume(task.id);
      } else if (task.status === 'failed') {
        this.onRetry(task.id);
      }
    }
  }

  private selectedHasLocalFile(): boolean {
    return this.selectedTasks().some((task: DownloadTask) => task.status === 'completed' && task.filePath.length > 0);
  }

  private dialogOpen(): boolean {
    return this.showTaskDialog;
  }

  private openLocalPreview(task: DownloadTask): void {
    if (task.status !== 'completed' || task.filePath.length === 0 || !isPreviewable(task.name)) {
      return;
    }
    this.previewTask = task;
  }

  private localPreviewItem(task: DownloadTask): ResolvedItem {
    return {
      id: task.id,
      name: task.name,
      size: task.totalBytes,
      isDir: false,
      url: task.url,
      platform: task.platform
    };
  }

  private openAddDialog(): void {
    this.taskDialogMode = 'add';
    this.dialogUrl = '';
    this.dialogName = '';
    this.dialogError = '';
    this.renameTargetId = '';
    this.showTaskDialog = true;
  }

  /** 仅当 URL 已包含路径文件名时才给出自动命名建议，避免输入中途变成 download 或主机名片段。 */
  private autoFileName(url: string): string {
    let value = url;
    const hashIndex = value.indexOf('#');
    if (hashIndex >= 0) {
      value = value.substring(0, hashIndex);
    }
    const queryIndex = value.indexOf('?');
    if (queryIndex >= 0) {
      value = value.substring(0, queryIndex);
    }
    const schemeIndex = value.indexOf('://');
    if (schemeIndex >= 0) {
      value = value.substring(schemeIndex + 3);
    }
    const pathIndex = value.indexOf('/');
    if (pathIndex < 0 || pathIndex >= value.length - 1) {
      return '';
    }
    let name = value.substring(pathIndex + 1);
    const lastSlash = name.lastIndexOf('/');
    if (lastSlash >= 0) {
      name = name.substring(lastSlash + 1);
    }
    try {
      name = decodeURIComponent(name);
    } catch (err) {
      // 保留原始编码名称
    }
    const cleaned = name
      .replace(/[\\/:*?"<>|\u0000-\u001f]/g, '_')
      .replace(/\.+$/g, '')
      .trim();
    return cleaned.substring(0, 80);
  }

  private autoNameForUrl(): string {
    return this.autoFileName(this.dialogUrl.trim());
  }

  private openRenameDialog(task: DownloadTask): void {
    if (task.status !== 'completed') {
      return;
    }
    this.taskDialogMode = 'rename';
    this.dialogUrl = '';
    this.dialogName = task.name;
    this.dialogError = '';
    this.renameTargetId = task.id;
    this.showTaskDialog = true;
  }

  private async confirmTaskDialog(): Promise<void> {
    if (this.dialogBusy) {
      return;
    }
    this.dialogError = '';
    if (this.taskDialogMode === 'add') {
      const url = this.dialogUrl.trim();
      let name = this.dialogName.trim();
      if (!url.startsWith('http://') && !url.startsWith('https://')) {
        this.dialogError = L10n.t('请输入 http:// 或 https:// 开头的文件直链', 'Enter a direct http:// or https:// file URL');
        return;
      }
      if (name.length === 0) {
        const auto = this.autoFileName(url);
        name = auto.length > 0 ? auto : guessFileNameFromUrl(url);
      }
      this.dialogBusy = true;
      try {
        await this.onAddManual(url, name);
        this.showTaskDialog = false;
      } catch (err) {
        const error = err as Error;
        this.dialogError = error.message;
      } finally {
        this.dialogBusy = false;
      }
    } else {
      const name = this.dialogName.trim();
      if (name.length === 0) {
        this.dialogError = L10n.t('文件名不能为空', 'File name cannot be empty');
        return;
      }
      this.dialogBusy = true;
      try {
        await this.onRename(this.renameTargetId, name);
        this.showTaskDialog = false;
      } catch (err) {
        const error = err as Error;
        this.dialogError = error.message;
      } finally {
        this.dialogBusy = false;
      }
    }
  }

  private confirmRemove(task: DownloadTask): void {
    if (task.status === 'completed' && task.filePath.length > 0) {
      AlertDialog.show({
        title: L10n.t('删除下载任务', 'Delete download'),
        message: L10n.t(
          `确定删除「${task.name}」吗？可同时删除应用下载目录中的本地文件。`,
          `Delete "${task.name}"? You can also remove the downloaded file from app storage.`
        ),
        autoCancel: true,
        buttonDirection: DialogButtonDirection.VERTICAL,
        buttons: [
          {
            value: L10n.t('取消', 'Cancel'),
            action: () => {
              // 用户取消
            }
          },
          {
            value: L10n.t('仅删除记录', 'Remove record only'),
            action: () => {
              this.onRemove(task.id, false);
            }
          },
          {
            value: L10n.t('删除记录和本地文件', 'Delete record and file'),
            fontColor: $r('sys.color.warning'),
            action: () => {
              this.onRemove(task.id, true);
            }
          }
        ]
      });
      return;
    }
    AlertDialog.show({
      title: L10n.t('删除下载任务', 'Delete download'),
      message: L10n.t(`确定删除「${task.name}」吗？`, `Delete "${task.name}"?`),
      autoCancel: true,
      primaryButton: {
        value: L10n.t('取消', 'Cancel'),
        action: () => {
          // 用户取消
        }
      },
      secondaryButton: {
        value: L10n.t('删除', 'Delete'),
        fontColor: $r('sys.color.warning'),
        action: () => {
          this.onRemove(task.id, false);
        }
      }
    });
  }

  private confirmBulkRemove(): void {
    const count = this.selectedIds.length;
    if (count === 0) {
      return;
    }
    if (this.selectedHasLocalFile()) {
      AlertDialog.show({
        title: L10n.t('删除所选任务', 'Delete selected downloads'),
        message: L10n.t(
          `确定删除选中的 ${count} 个任务吗？已完成任务的本地文件可选择一并删除。`,
          `Delete ${count} selected download(s)? Files of completed tasks can be removed too.`
        ),
        autoCancel: true,
        buttonDirection: DialogButtonDirection.VERTICAL,
        buttons: [
          {
            value: L10n.t('取消', 'Cancel'),
            action: () => {
              // 用户取消
            }
          },
          {
            value: L10n.t('仅删除记录', 'Remove records only'),
            action: () => {
              this.bulkRemove(false);
            }
          },
          {
            value: L10n.t('删除记录和本地文件', 'Delete records and files'),
            fontColor: $r('sys.color.warning'),
            action: () => {
              this.bulkRemove(true);
            }
          }
        ]
      });
      return;
    }
    AlertDialog.show({
      title: L10n.t('删除所选任务', 'Delete selected downloads'),
      message: L10n.t(
        `确定删除选中的 ${count} 个任务吗？删除后任务记录将被清除。`,
        `Delete ${count} selected download(s)? Their task records will be removed.`
      ),
      autoCancel: true,
      primaryButton: {
        value: L10n.t('取消', 'Cancel'),
        action: () => {
          // 用户取消
        }
      },
      secondaryButton: {
        value: L10n.t('删除', 'Delete'),
        fontColor: $r('sys.color.warning'),
        action: () => {
          this.bulkRemove(false);
        }
      }
    });
  }

  @Builder
  swipeActions(task: DownloadTask) {
    Row() {
      if (task.status === 'running' || task.status === 'queued') {
        Button(L10n.t('暂停', 'Pause'))
          .width(68)
          .height('100%')
          .fontSize(12)
          .backgroundColor($r('sys.color.brand'))
          .fontColor(Color.White)
          .borderRadius(0)
          .onClick(() => {
            this.onPause(task.id);
          })
      } else if (task.status === 'paused') {
        Button(L10n.t('继续', 'Resume'))
          .width(68)
          .height('100%')
          .fontSize(12)
          .backgroundColor($r('sys.color.brand'))
          .fontColor(Color.White)
          .borderRadius(0)
          .onClick(() => {
            this.onResume(task.id);
          })
      } else if (task.status === 'failed') {
        Button(L10n.t('重试', 'Retry'))
          .width(68)
          .height('100%')
          .fontSize(12)
          .backgroundColor($r('sys.color.brand'))
          .fontColor(Color.White)
          .borderRadius(0)
          .onClick(() => {
            this.onRetry(task.id);
          })
      } else if (task.status === 'completed') {
        Button(L10n.t('导出', 'Export'))
          .width(68)
          .height('100%')
          .fontSize(12)
          .backgroundColor($r('sys.color.brand'))
          .fontColor(Color.White)
          .borderRadius(0)
          .onClick(() => {
            this.onExport(task.id);
          })
      }
      Button(L10n.t('删除', 'Delete'))
        .width(68)
        .height('100%')
        .fontSize(12)
        .backgroundColor($r('sys.color.warning'))
        .fontColor(Color.White)
        .borderRadius(0)
        .onClick(() => {
          this.confirmRemove(task);
        })
    }
    .height('100%')
  }

  private exitSelectMode(): void {
    this.selectMode = false;
    this.selectedIds = [];
  }

  private activeTaskId(): string {
    const visible = this.visibleTasks();
    if (visible.length === 0) {
      return '';
    }
    const found = visible.find((task: DownloadTask) => task.id === this.selectedTaskId);
    if (found !== undefined) {
      return found.id;
    }
    return visible[0].id;
  }

  private activeTaskObj(): DownloadTask | undefined {
    const id = this.activeTaskId();
    if (id.length === 0) {
      return undefined;
    }
    return this.tasks.find((task: DownloadTask) => task.id === id);
  }

  /** 详情区只渲染当前选中的那一个任务；ForEach 的 key 用任务 id，进度刷新不重建详情卡。 */
  private detailTasks(): DownloadTask[] {
    const task = this.activeTaskObj();
    return task !== undefined ? [task] : [];
  }

  private openTask(task: DownloadTask): void {
    if (this.selectMode) {
      this.toggleSelect(task.id, !this.isSelected(task.id));
      return;
    }
    this.selectedTaskId = task.id;
    if (!this.isWide) {
      this.narrowDetail = true;
    }
  }

  @Builder
  controls() {
    Column() {
      Row() {
        Search({ value: this.keyword, placeholder: L10n.t('搜索下载任务', 'Search downloads') })
          .layoutWeight(1)
          .height(40)
          .onChange((value: string) => {
            this.keyword = value;
          })
        Select(this.filterOptions())
          .selected(this.filterIndex)
          .value(this.filterValue())
          .width(108)
          .margin({ left: 8 })
          .onSelect((index: number) => {
            this.filterIndex = index;
          })
      }
      .width('100%')

      Row() {
        Text(L10n.t(
          `${this.visibleTasks().length} / ${this.tasks.length} 个任务`,
          `${this.visibleTasks().length} / ${this.tasks.length} tasks`
        ))
          .fontSize(12)
          .fontColor($r('sys.color.font_secondary'))
        Blank()
        Button(this.selectMode ? L10n.t('完成', 'Done') : L10n.t('多选', 'Select'))
          .height(32)
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .enabled(this.tasks.length > 0)
          .onClick(() => {
            if (this.selectMode) {
              this.exitSelectMode();
            } else {
              this.selectMode = true;
              this.selectedIds = [];
            }
          })
      }
      .width('100%')
      .margin({ top: 8 })

      if (this.tasks.length > 0) {
        Row() {
          Text(L10n.t(
            `进行中 ${this.runningCount()} · 已完成 ${this.completedCount()}`,
            `${this.runningCount()} active · ${this.completedCount()} done`
          ))
            .fontSize(12)
            .fontColor($r('sys.color.font_secondary'))
          Blank()
          if (this.runningCount() > 0) {
            Text(L10n.t(
              `总速度 ${formatSpeed(this.totalSpeedBps())}`,
              `Total ${formatSpeed(this.totalSpeedBps())}`
            ))
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('sys.color.brand'))
          }
        }
        .width('100%')
        .margin({ top: 6 })
      }

      if (this.tasks.length > 0 && !this.selectMode) {
        Row() {
          Button(L10n.t('全部暂停', 'Pause all'))
            .height(30)
            .fontSize(12)
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .enabled(this.runningCount() > 0)
            .onClick(() => {
              this.pauseAll();
            })
          Button(L10n.t('全部开始', 'Start all'))
            .height(30)
            .fontSize(12)
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .enabled(this.resumableCount() > 0)
            .margin({ left: 10 })
            .onClick(() => {
              this.startAll();
            })
          Blank()
        }
        .width('100%')
      }

      if (this.selectMode) {
        Column() {
          Row() {
            Button(this.allVisibleSelected() ? L10n.t('取消全选', 'Deselect all') : L10n.t('全选', 'Select all'))
              .height(34)
              .fontSize(12)
              .buttonStyle(ButtonStyleMode.NORMAL)
              .onClick(() => {
                this.toggleSelectAll();
              })
            Text(L10n.t(`已选 ${this.selectedIds.length} 项`, `${this.selectedIds.length} selected`))
              .fontSize(12)
              .fontColor($r('sys.color.font_secondary'))
              .margin({ left: 10 })
          }
          .width('100%')
          .justifyContent(FlexAlign.Start)

          Row() {
            Button(L10n.t('暂停', 'Pause'))
              .layoutWeight(1)
              .height(34)
              .fontSize(12)
              .buttonStyle(ButtonStyleMode.NORMAL)
              .enabled(this.selectedIds.length > 0)
              .onClick(() => {
                this.bulkPause();
              })
            Button(L10n.t('继续', 'Resume'))
              .layoutWeight(1)
              .height(34)
              .fontSize(12)
              .buttonStyle(ButtonStyleMode.NORMAL)
              .enabled(this.selectedIds.length > 0)
              .margin({ left: 6 })
              .onClick(() => {
                this.bulkResume();
              })
            Button(L10n.t('重试', 'Retry'))
              .layoutWeight(1)
              .height(34)
              .fontSize(12)
              .buttonStyle(ButtonStyleMode.NORMAL)
              .enabled(this.selectedIds.length > 0)
              .margin({ left: 6 })
              .onClick(() => {
                this.bulkRetry();
              })
            Button(L10n.t('删除', 'Delete'))
              .layoutWeight(1)
              .height(34)
              .fontSize(12)
              .buttonStyle(ButtonStyleMode.NORMAL)
              .fontColor($r('sys.color.warning'))
              .enabled(this.selectedIds.length > 0)
              .margin({ left: 6 })
              .onClick(() => {
                this.confirmBulkRemove();
              })
          }
          .width('100%')
          .margin({ top: 8 })
        }
        .width('100%')
        .padding(10)
        .backgroundColor($r('sys.color.comp_background_list_card'))
        .borderRadius(12)
        .margin({ top: 8 })
      }
    }
    .width('100%')
    .padding({ left: 16, right: this.isWide ? 8 : 16, top: 4, bottom: 8 })
  }

  @Builder
  taskList() {
    Column() {
      this.controls()
      List({ space: 12 }) {
        if (this.visibleTasks().length === 0) {
          ListItem() {
            Column() {
              Stack() {
                SymbolGlyph($r('sys.symbol.arrow_down_circle'))
                  .fontSize(30)
                  .fontColor([$r('sys.color.brand')])
              }
              .width(64)
              .height(64)
              .borderRadius(20)
              .backgroundColor($r('sys.color.comp_background_tertiary'))

              Text(this.tasks.length === 0
                ? L10n.t('暂无下载任务', 'No downloads yet')
                : L10n.t('没有匹配的下载任务', 'No matching downloads'))
                .fontSize(16)
                .fontWeight(FontWeight.Medium)
                .fontColor($r('sys.color.font_primary'))
                .margin({ top: 14 })
              Text(this.tasks.length === 0
                ? L10n.t('在解析页粘贴直链即可开始下载', 'Paste a direct URL on the Resolve page to start')
                : L10n.t('调整搜索词或状态筛选', 'Adjust the search or status filter'))
                .fontSize(13)
                .fontColor($r('sys.color.font_secondary'))
                .margin({ top: 6 })
                .textAlign(TextAlign.Center)
              if (this.tasks.length === 0) {
                Row() {
                  Text(L10n.t('断点续传', 'Resumable'))
                    .fontSize(11)
                    .fontColor($r('sys.color.brand'))
                    .padding({ left: 9, right: 9, top: 4, bottom: 4 })
                    .backgroundColor($r('sys.color.comp_background_tertiary'))
                    .borderRadius(10)
                  Text(L10n.t('多线程分段', 'Multi-connection'))
                    .fontSize(11)
                    .fontColor($r('sys.color.brand'))
                    .padding({ left: 9, right: 9, top: 4, bottom: 4 })
                    .backgroundColor($r('sys.color.comp_background_tertiary'))
                    .borderRadius(10)
                    .margin({ left: 6 })
                  Text(L10n.t('重启恢复', 'Restore on restart'))
                    .fontSize(11)
                    .fontColor($r('sys.color.brand'))
                    .padding({ left: 9, right: 9, top: 4, bottom: 4 })
                    .backgroundColor($r('sys.color.comp_background_tertiary'))
                    .borderRadius(10)
                    .margin({ left: 6 })
                }
                .margin({ top: 14 })
                Button(L10n.t('手动添加下载', 'Add download'))
                  .height(36)
                  .fontSize(13)
                  .buttonStyle(ButtonStyleMode.NORMAL)
                  .margin({ top: 14 })
                  .onClick(() => {
                    this.openAddDialog();
                  })
              }
            }
            .width('100%')
            .padding({ top: 40, bottom: 40, left: 20, right: 20 })
            .alignItems(HorizontalAlign.Center)
            .backgroundColor($r('sys.color.comp_background_list_card'))
            .borderRadius(20)
            .shadow({ radius: 16, color: '#10000000', offsetX: 0, offsetY: 4 })
          }
        }

        ForEach(this.visibleTasks(), (task: DownloadTask) => {
          ListItem() {
            DownloadTaskCard({
              task: task,
              selectMode: this.selectMode,
              selected: this.isSelected(task.id),
              highlighted: this.isWide && !this.selectMode && task.id === this.activeTaskId(),
              onPause: (id: string) => {
                this.onPause(id);
              },
              onResume: (id: string) => {
                this.onResume(id);
              },
              onRetry: (id: string) => {
                this.onRetry(id);
              },
              onExport: (id: string) => {
                this.onExport(id);
              },
              onRemoveRequest: (item: DownloadTask) => {
                this.confirmRemove(item);
              },
              onOpen: (item: DownloadTask) => {
                this.openTask(item);
              },
              onToggleSelect: (id: string, checked: boolean) => {
                this.toggleSelect(id, checked);
              }
            })
          }
          .swipeAction({
            end: {
              builder: () => {
                this.swipeActions(task);
              }
            }
          })
        }, (task: DownloadTask) => this.taskKey(task))
      }
      .layoutWeight(1)
      .width('100%')
      .padding({ left: 16, right: this.isWide ? 8 : 16, bottom: 24 })
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
  }


  @Builder
  detailPane() {
    Column() {
      if (!this.isWide) {
        Row() {
          Button(L10n.t('返回列表', 'Back to list'))
            .height(36)
            .fontSize(13)
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .onClick(() => {
              this.narrowDetail = false;
            })
        }
        .width('100%')
      }
      if (this.detailTasks().length === 0) {
        Column() {
          Stack() {
            SymbolGlyph($r('sys.symbol.doc_text'))
              .fontSize(32)
              .fontColor([$r('sys.color.font_tertiary')])
          }
          .width(68)
          .height(68)
          .borderRadius(22)
          .backgroundColor($r('sys.color.comp_background_tertiary'))

          Text(L10n.t('选择左侧下载任务查看详情', 'Select a download on the left to see details'))
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.font_primary'))
            .textAlign(TextAlign.Center)
            .margin({ top: 14 })
          Text(L10n.t('可查看实时速度、剩余时间、下载地址，并进行暂停、重试或导出', 'View speed, ETA and URL, and pause, retry or export the task'))
            .fontSize(12)
            .fontColor($r('sys.color.font_secondary'))
            .textAlign(TextAlign.Center)
            .lineHeight(18)
            .margin({ top: 6 })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .padding(24)
        .backgroundColor($r('sys.color.comp_background_list_card'))
        .borderRadius(20)
        .shadow({ radius: 16, color: '#10000000', offsetX: 0, offsetY: 4 })
      } else {
        // 注意：@ObjectLink 只能绑定 ForEach 的局部变量或状态变量；直接传 this.activeTaskObj() 会告警且不生效
        ForEach(this.detailTasks(), (task: DownloadTask) => {
          DownloadTaskDetail({
            task: task,
            onPause: (id: string) => {
              this.onPause(id);
            },
            onResume: (id: string) => {
              this.onResume(id);
            },
            onRetry: (id: string) => {
              this.onRetry(id);
            },
            onExport: (id: string) => {
              this.onExport(id);
            },
            onOpenLocal: (id: string) => {
              this.onOpenLocal(id);
            },
            onRemoveRequest: (item: DownloadTask) => {
              this.confirmRemove(item);
            },
            onRenameRequest: (item: DownloadTask) => {
              this.openRenameDialog(item);
            },
            onOpenPreview: (item: DownloadTask) => {
              this.openLocalPreview(item);
            }
          })
        }, (task: DownloadTask) => task.id)
      }
    }
    .layoutWeight(1)
    .height('100%')
    .padding({ left: this.isWide ? 8 : 16, right: 16, top: this.isWide ? 4 : 0, bottom: 24 })
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        Column() {
          Text(L10n.t('下载', 'Downloads'))
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('sys.color.font_primary'))
        Text(L10n.t('下载完成后可导出到系统文件', 'Export finished files to system storage'))
          .fontSize(14)
          .fontColor($r('sys.color.font_secondary'))
          .margin({ top: 4 })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .padding({ left: 20, right: 20, top: 16, bottom: 8 })

      if (this.isWide) {
        Row() {
          Column() {
            this.taskList()
          }
          .width(440)
          .height('100%')

          this.detailPane()
        }
        .layoutWeight(1)
        .width('100%')
      } else if (this.narrowDetail) {
        Column() {
          this.detailPane()
        }
        .layoutWeight(1)
        .width('100%')
      } else {
        Column() {
          this.taskList()
        }
        .layoutWeight(1)
        .width('100%')
      }
      }
      .width('100%')
      .height('100%')
      .backgroundColor($r('sys.color.background_secondary'))

      if (!this.selectMode && !this.dialogOpen()) {
        Button() {
          Row() {
            Text('＋')
              .fontSize(20)
              .fontColor($r('sys.color.font_on_primary'))
              .margin({ right: 6 })
            Text(L10n.t('手动添加下载', 'Add download'))
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('sys.color.font_on_primary'))
          }
        }
        .height(46)
        .padding({ left: 16, right: 20 })
        .buttonStyle(ButtonStyleMode.EMPHASIZED)
        .shadow({ radius: 18, color: '#26000000', offsetX: 0, offsetY: 6 })
        .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.96 })
        .margin({ right: 24, bottom: 24 })
        .onClick(() => {
          this.openAddDialog();
        })
      }

      if (this.showTaskDialog) {
        Column() {
          Column() {
            Text(this.taskDialogMode === 'add'
              ? L10n.t('添加下载任务', 'Add download')
              : L10n.t('重命名下载任务', 'Rename download'))
              .width('100%')
              .fontSize(17)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('sys.color.font_primary'))

            if (this.taskDialogMode === 'add') {
              Text(L10n.t(
                '下载文件保存在应用下载目录，完成后可在下载页导出到系统文件。',
                'Files are stored in the app download folder and can be exported from Downloads.'
              ))
                .width('100%')
                .fontSize(12)
                .fontColor($r('sys.color.font_secondary'))
                .lineHeight(18)
                .margin({ top: 6 })
              TextInput({
                text: this.dialogUrl,
                placeholder: L10n.t('文件直链 URL（http/https）', 'Direct file URL (http/https)')
              })
                .width('100%')
                .height(42)
                .backgroundColor($r('sys.color.comp_background_tertiary'))
                .borderRadius(10)
                .margin({ top: 12 })
                .onChange((value: string) => {
                  this.dialogUrl = value;
                  this.dialogError = '';
                })
            }

            TextInput({
              text: this.dialogName,
              placeholder: this.taskDialogMode === 'add'
                ? (this.autoNameForUrl().length > 0
                  ? L10n.t(`留空自动命名：${this.autoNameForUrl()}`, `Auto name: ${this.autoNameForUrl()}`)
                  : L10n.t('保存文件名（可选）', 'File name (optional)'))
                : L10n.t('保存文件名', 'File name')
            })
              .width('100%')
              .height(42)
              .backgroundColor($r('sys.color.comp_background_tertiary'))
              .borderRadius(10)
              .margin({ top: 10 })
              .onChange((value: string) => {
                this.dialogName = value;
                this.dialogError = '';
              })

            if (this.dialogError.length > 0) {
              Text(this.dialogError)
                .width('100%')
                .fontSize(12)
                .fontColor($r('sys.color.warning'))
                .margin({ top: 8 })
            }

            Row() {
              Button(L10n.t('取消', 'Cancel'))
                .layoutWeight(1)
                .height(40)
                .fontSize(13)
                .buttonStyle(ButtonStyleMode.NORMAL)
                .enabled(!this.dialogBusy)
                .onClick(() => {
                  this.showTaskDialog = false;
                })
              Button() {
                Row() {
                  if (this.dialogBusy) {
                    LoadingProgress()
                      .width(16)
                      .height(16)
                      .color($r('sys.color.font_on_primary'))
                      .margin({ right: 6 })
                  }
                  Text(this.taskDialogMode === 'add'
                    ? L10n.t('开始下载', 'Start download')
                    : L10n.t('保存', 'Save'))
                    .fontSize(13)
                    .fontColor($r('sys.color.font_on_primary'))
                }
              }
                .layoutWeight(1)
                .height(40)
                .buttonStyle(ButtonStyleMode.EMPHASIZED)
                .enabled(!this.dialogBusy)
                .margin({ left: 10 })
                .onClick(() => {
                  this.confirmTaskDialog();
                })
            }
            .width('100%')
            .margin({ top: 16 })
          }
          .width('86%')
          .constraintSize({ maxWidth: 460 })
          .padding(20)
          .backgroundColor($r('sys.color.comp_background_list_card'))
          .borderRadius(20)
          .shadow({ radius: 24, color: '#26000000', offsetX: 0, offsetY: 8 })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor('#66000000')
      }

      if (this.previewTask !== null) {
        PreviewView({
          lang: this.lang,
          item: this.localPreviewItem(this.previewTask as DownloadTask),
          title: (this.previewTask as DownloadTask).name,
          localPath: (this.previewTask as DownloadTask).filePath,
          onClose: () => {
            this.previewTask = null;
          }
        })
          .width('100%')
          .height('100%')
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('sys.color.background_secondary'))
  }
}
