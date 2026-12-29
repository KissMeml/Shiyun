import { promptAction } from '@kit.ArkUI';
import { AppLog } from '../common/AppLog';
import { L10n, Lang } from '../common/L10n';
import { formatBytes } from '../common/Format';
import { isPreviewable } from '../common/PreviewTypes';
import { platformLabel } from '../common/Providers';
import { coreApi } from '../core/CoreBridge';
import { accountStore } from '../data/AccountStore';
import { ResolvedItem } from '../model/Models';
import { DriveMoveView } from './DriveMoveView';
import { DriveShareView } from './DriveShareView';
import { DriveUploadView } from './DriveUploadView';
import { PreviewView } from './PreviewView';

@Component
export struct DriveBrowserView {
  @Prop lang: Lang = 'zh';
  @Prop @Watch('onPlatformChange') platform: string = '';
  @Prop @Watch('onPlatformChange') accountVersion: number = 0;
  @Prop showTitle: boolean = false;
  onDownload: (item: ResolvedItem) => void = () => {};
  @State items: ResolvedItem[] = [];
  @State pathTitles: string[] = [];
  @State keyword: string = '';
  @State showSearch: boolean = false;
  @State loading: boolean = false;
  @State errorText: string = '';
  @State sortMode: number = 0;
  @State selectMode: boolean = false;
  @State selectedIds: string[] = [];
  @State currentParentId: string = '';
  @State showNameDialog: boolean = false;
  @State nameDialogMode: string = 'create';
  @State nameInput: string = '';
  @State dialogBusy: boolean = false;
  @State dialogError: string = '';
  @State previewItem: ResolvedItem | null = null;
  @State shareItems: ResolvedItem[] = [];
  @State showShare: boolean = false;
  @State moveItems: ResolvedItem[] = [];
  @State showMove: boolean = false;
  @State showUpload: boolean = false;
  private history: ResolvedItem[][] = [];
  private parentHistory: string[] = [];
  private renameTarget: ResolvedItem | null = null;
  private cookieValue: string = '';
  private lastLongPressAt: number = 0;

  aboutToAppear(): void {
    this.initForPlatform();
  }

  onPlatformChange(): void {
    this.initForPlatform();
  }

  private initForPlatform(): void {
    this.items = [];
    this.pathTitles = [];
    this.history = [];
    this.keyword = '';
    this.showSearch = false;
    this.errorText = '';
    this.selectMode = false;
    this.selectedIds = [];
    this.currentParentId = '';
    this.parentHistory = [];
    this.showNameDialog = false;
    this.dialogError = '';
    this.renameTarget = null;
    this.previewItem = null;
    this.showShare = false;
    this.shareItems = [];
    this.showMove = false;
    this.moveItems = [];
    this.showUpload = false;
    const account = accountStore().get(this.platform);
    this.cookieValue = account !== undefined ? account.cookie : '';
    if (this.cookieValue.length === 0) {
      this.errorText = L10n.t('请先登录该平台账号。', 'Sign in to this provider first.');
      return;
    }
    this.loadDir('', '');
  }

  private clearSelection(): void {
    this.selectedIds = [];
    this.selectMode = false;
  }

  private openPreview(item: ResolvedItem): void {
    if (this.selectMode || item.isDir || !isPreviewable(item.name)) {
      return;
    }
    this.previewItem = item;
  }

  private async loadDir(parentId: string, keyword: string): Promise<void> {
    this.loading = true;
    this.errorText = '';
    try {
      this.items = await coreApi().listDriveDir(this.platform, this.cookieValue, parentId, keyword);
    } catch (err) {
      const error = err as Error;
      this.errorText = error.message;
      this.items = [];
    } finally {
      this.loading = false;
    }
  }

  private async openFolder(item: ResolvedItem): Promise<void> {
    this.clearSelection();
    this.previewItem = null;
    this.loading = true;
    this.errorText = '';
    try {
      const children = await coreApi().listDriveDir(this.platform, this.cookieValue, item.id, '');
      this.history.push(this.items.slice());
      this.parentHistory.push(this.currentParentId);
      this.currentParentId = item.id;
      const titles = this.pathTitles.slice();
      titles.push(item.name.length > 0 ? item.name : L10n.t('文件夹', 'Folder'));
      this.pathTitles = titles;
      this.keyword = '';
      this.items = children;
    } catch (err) {
      const error = err as Error;
      this.errorText = error.message;
    } finally {
      this.loading = false;
    }
  }

  private backFolder(): void {
    this.clearSelection();
    const previous = this.history.pop();
    if (previous !== undefined) {
      this.items = previous;
    }
    const parent = this.parentHistory.pop();
    this.currentParentId = parent !== undefined ? parent : '';
    if (this.pathTitles.length > 0) {
      const titles = this.pathTitles.slice();
      titles.pop();
      this.pathTitles = titles;
    }
    this.keyword = '';
    this.errorText = '';
  }

  private goToLevel(level: number): void {
    if (level < 0 || level >= this.pathTitles.length) {
      return;
    }
    this.clearSelection();
    this.previewItem = null;
    while (this.pathTitles.length > level) {
      this.backFolder();
    }
  }

  private sortedItems(): ResolvedItem[] {
    const list = this.items.slice();
    list.sort((a: ResolvedItem, b: ResolvedItem) => {
      if (a.isDir !== b.isDir) {
        return a.isDir ? -1 : 1;
      }
      if (this.sortMode === 1) {
        return b.size - a.size;
      }
      return a.name.localeCompare(b.name);
    });
    return list;
  }

  /** 当前目录本地过滤（对齐 Android CloudDriveScreen），不额外请求服务端。 */
  private displayItems(): ResolvedItem[] {
    const list = this.sortedItems();
    const q = this.keyword.trim().toLowerCase();
    if (q.length === 0) {
      return list;
    }
    return list.filter((item: ResolvedItem) => item.name.toLowerCase().indexOf(q) >= 0);
  }

  private enterSelectMode(first?: ResolvedItem): void {
    this.selectMode = true;
    this.selectedIds = first !== undefined ? [first.id] : [];
  }

  private headerTitle(): string {
    if (this.pathTitles.length === 0) {
      return platformLabel(this.platform);
    }
    return this.pathTitles[this.pathTitles.length - 1];
  }

  private headerMeta(): string {
    if (this.loading && this.items.length === 0) {
      return L10n.t('正在加载…', 'Loading...');
    }
    const total = this.items.length;
    const shown = this.displayItems().length;
    if (this.keyword.trim().length > 0) {
      return L10n.t(`匹配 ${shown} / ${total} 项`, `Matched ${shown} / ${total} items`);
    }
    return L10n.t(`共 ${total} 项`, `${total} item(s)`);
  }

  private toggleSearch(): void {
    this.showSearch = !this.showSearch;
    if (!this.showSearch) {
      this.keyword = '';
    }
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

  private selectableIds(): string[] {
    const ids: string[] = [];
    for (const item of this.displayItems()) {
      ids.push(item.id);
    }
    return ids;
  }

  private selectedItems(): ResolvedItem[] {
    return this.items.filter((item: ResolvedItem) => this.isSelected(item.id));
  }

  private async reloadCurrent(): Promise<void> {
    await this.loadDir(this.currentParentId, this.keyword);
  }

  private allSelected(): boolean {
    const ids = this.selectableIds();
    if (ids.length === 0) {
      return false;
    }
    for (const id of ids) {
      if (!this.isSelected(id)) {
        return false;
      }
    }
    return true;
  }

  private toggleSelectAll(): void {
    if (this.allSelected()) {
      this.selectedIds = [];
    } else {
      this.selectedIds = this.selectableIds();
    }
  }

  private selectedFiles(): ResolvedItem[] {
    return this.items.filter((item: ResolvedItem) => !item.isDir && this.isSelected(item.id));
  }

  private openCreateFolderDialog(): void {
    this.nameDialogMode = 'create';
    this.renameTarget = null;
    this.nameInput = '';
    this.dialogError = '';
    this.showNameDialog = true;
  }

  private openRenameDialog(): void {
    const items = this.selectedItems();
    if (items.length !== 1) {
      promptAction.showToast({ message: L10n.t('请选择一个文件或文件夹', 'Select one item first') });
      return;
    }
    this.nameDialogMode = 'rename';
    this.renameTarget = items[0];
    this.nameInput = items[0].name;
    this.dialogError = '';
    this.showNameDialog = true;
  }

  private async confirmNameDialog(): Promise<void> {
    if (this.dialogBusy) {
      return;
    }
    const name = this.nameInput.trim();
    if (name.length === 0) {
      this.dialogError = L10n.t('名称不能为空', 'Name cannot be empty');
      return;
    }
    this.dialogBusy = true;
    this.dialogError = '';
    try {
      if (this.nameDialogMode === 'create') {
        await coreApi().createFolder(this.platform, this.cookieValue, this.currentParentId, name);
        AppLog.info('drive', `created folder ${name} under ${this.currentParentId || 'root'}`);
      } else if (this.renameTarget !== null) {
        await coreApi().renameDriveItem(this.platform, this.cookieValue, this.renameTarget, name);
        AppLog.info('drive', `renamed to ${name}`);
      }
      this.showNameDialog = false;
      this.renameTarget = null;
      this.clearSelection();
      await this.reloadCurrent();
      promptAction.showToast({
        message: this.nameDialogMode === 'create'
          ? L10n.t('已新建文件夹', 'Folder created')
          : L10n.t('已重命名', 'Renamed')
      });
    } catch (err) {
      const error = err as Error;
      this.dialogError = error.message;
    } finally {
      this.dialogBusy = false;
    }
  }

  private confirmDeleteSelected(): void {
    const items = this.selectedItems();
    if (items.length === 0) {
      return;
    }
    AlertDialog.show({
      title: L10n.t('删除所选项目', 'Delete selected items'),
      message: L10n.t(
        `确定删除选中的 ${items.length} 项吗？删除后不可恢复。`,
        `Delete ${items.length} selected item(s)? This cannot be undone.`
      ),
      autoCancel: true,
      primaryButton: {
        value: L10n.t('取消', 'Cancel'),
        action: () => {
          // 取消
        }
      },
      secondaryButton: {
        value: L10n.t('删除', 'Delete'),
        fontColor: $r('sys.color.warning'),
        action: () => {
          this.deleteSelected();
        }
      }
    });
  }

  private async deleteSelected(): Promise<void> {
    const items = this.selectedItems();
    if (items.length === 0) {
      return;
    }
    this.loading = true;
    this.errorText = '';
    try {
      await coreApi().deleteDriveItems(this.platform, this.cookieValue, items);
      AppLog.info('drive', `deleted ${items.length} item(s)`);
      this.clearSelection();
      await this.reloadCurrent();
      promptAction.showToast({ message: L10n.t('已删除所选项目', 'Selected items deleted') });
    } catch (err) {
      const error = err as Error;
      this.errorText = error.message;
      this.loading = false;
    }
  }

  private downloadSelected(): void {
    const files = this.selectedFiles();
    for (const file of files) {
      this.onDownload(file);
    }
    this.clearSelection();
  }

  private openShareDialog(): void {
    const items = this.selectedItems();
    if (items.length === 0) {
      promptAction.showToast({ message: L10n.t('请先选择要分享的项目', 'Select items to share first') });
      return;
    }
    this.shareItems = items;
    this.showShare = true;
  }

  private openMoveDialog(): void {
    const items = this.selectedItems();
    if (items.length === 0) {
      promptAction.showToast({ message: L10n.t('请先选择要移动的项目', 'Select items to move first') });
      return;
    }
    this.moveItems = items;
    this.showMove = true;
  }

  private openUploadDialog(): void {
    if (this.loading) {
      return;
    }
    this.showUpload = true;
  }

  private currentFolderTitle(): string {
    if (this.pathTitles.length === 0) {
      return L10n.t('根目录', 'Root');
    }
    return this.pathTitles[this.pathTitles.length - 1];
  }

  private afterMoveDone(): void {
    this.showMove = false;
    this.moveItems = [];
    this.clearSelection();
    promptAction.showToast({ message: L10n.t('已移动到目标目录', 'Moved to the target folder') });
    this.reloadCurrent();
  }

  private afterUploadDone(count: number): void {
    promptAction.showToast({
      message: L10n.t(`已上传 ${count} 个文件`, `Uploaded ${count} file(s)`)
    });
    this.reloadCurrent();
  }

  private itemKey(item: ResolvedItem): string {
    return `${item.id}|${item.name}|${item.isDir}`;
  }

  private itemMeta(item: ResolvedItem): string {
    if (item.isDir) {
      return L10n.t('文件夹', 'Folder');
    }
    if (item.size > 0) {
      return formatBytes(item.size);
    }
    return L10n.t('文件', 'File');
  }

  private sortLabel(): string {
    return this.sortMode === 1
      ? L10n.t('排序：大小', 'Sort: Size')
      : L10n.t('排序：名称', 'Sort: Name');
  }

  @Builder
  crumbChip(title: string, level: number) {
    Text(title)
      .fontSize(12)
      .fontWeight(level === this.pathTitles.length ? FontWeight.Medium : FontWeight.Regular)
      .fontColor(level === this.pathTitles.length ? $r('sys.color.brand') : $r('sys.color.font_secondary'))
      .padding({ left: 8, right: 8, top: 5, bottom: 5 })
      .borderRadius(12)
      .backgroundColor(level === this.pathTitles.length
        ? $r('sys.color.comp_background_tertiary')
        : Color.Transparent)
      .maxLines(1)
      .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.96 })
      .onClick(() => {
        if (level < this.pathTitles.length) {
          this.goToLevel(level);
        }
      })
  }

  build() {
    Stack() {
      Column() {
        // 顶部工具栏：当前目录 / 文件数 + 刷新 / 搜索 / 排序 / 新建菜单
        Column() {
          if (this.selectMode) {
            Row() {
              Button(L10n.t('取消', 'Cancel'))
                .height(34)
                .fontSize(12)
                .buttonStyle(ButtonStyleMode.TEXTUAL)
                .padding({ left: 4, right: 8 })
                .onClick(() => {
                  this.clearSelection();
                })
              Column() {
                Text(L10n.t(`已选 ${this.selectedIds.length} 项`, `${this.selectedIds.length} selected`))
                  .fontSize(17)
                  .fontWeight(FontWeight.Medium)
                  .fontColor($r('sys.color.font_primary'))
                Text(this.allSelected()
                  ? L10n.t('已全选', 'All selected')
                  : L10n.t('点击文件继续选择', 'Tap files to select more'))
                  .fontSize(12)
                  .fontColor($r('sys.color.font_secondary'))
                  .margin({ top: 2 })
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
              .margin({ left: 6 })
              Button(this.allSelected() ? L10n.t('取消全选', 'Deselect all') : L10n.t('全选', 'Select all'))
                .height(34)
                .fontSize(12)
                .buttonStyle(ButtonStyleMode.NORMAL)
                .enabled(this.displayItems().length > 0)
                .onClick(() => {
                  this.toggleSelectAll();
                })
            }
            .width('100%')
          } else {
            Row() {
              Column() {
                Text(this.headerTitle())
                  .fontSize(18)
                  .fontWeight(FontWeight.Medium)
                  .fontColor($r('sys.color.font_primary'))
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                Text(this.headerMeta())
                  .fontSize(12)
                  .fontColor($r('sys.color.font_secondary'))
                  .margin({ top: 2 })
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)

              Button(L10n.t('刷新', 'Refresh'))
                .height(32)
                .fontSize(12)
                .buttonStyle(ButtonStyleMode.TEXTUAL)
                .padding({ left: 6, right: 6 })
                .enabled(!this.loading)
                .onClick(() => {
                  this.reloadCurrent();
                })
              Button() {
                SymbolGlyph($r('sys.symbol.magnifyingglass'))
                  .fontSize(19)
                  .fontColor([this.showSearch ? $r('sys.color.brand') : $r('sys.color.font_secondary')])
              }
              .width(34)
              .height(34)
              .buttonStyle(ButtonStyleMode.TEXTUAL)
              .onClick(() => {
                this.toggleSearch();
              })
              Button(this.sortMode === 1 ? L10n.t('大小', 'Size') : L10n.t('名称', 'Name'))
                .height(30)
                .fontSize(12)
                .buttonStyle(ButtonStyleMode.NORMAL)
                .margin({ left: 4 })
                .bindMenu([
                  {
                    value: L10n.t('按名称排序', 'Sort by name'),
                    action: () => {
                      this.sortMode = 0;
                    }
                  },
                  {
                    value: L10n.t('按大小排序', 'Sort by size'),
                    action: () => {
                      this.sortMode = 1;
                    }
                  }
                ])
              Button('+')
                .width(32)
                .height(32)
                .fontSize(20)
                .buttonStyle(ButtonStyleMode.NORMAL)
                .margin({ left: 4 })
                .bindMenu([
                  {
                    value: L10n.t('新建文件夹', 'New folder'),
                    action: () => {
                      this.openCreateFolderDialog();
                    }
                  },
                  {
                    value: L10n.t('上传文件', 'Upload file'),
                    action: () => {
                      this.openUploadDialog();
                    }
                  },
                  {
                    value: L10n.t('多选文件', 'Select files'),
                    action: () => {
                      this.enterSelectMode();
                    }
                  },
                  {
                    value: L10n.t('刷新', 'Refresh'),
                    action: () => {
                      this.reloadCurrent();
                    }
                  }
                ])
            }
            .width('100%')
          }

          // 面包屑：可点击任意层级直接返回
          if (!this.selectMode) {
            Row() {
              if (this.pathTitles.length > 0) {
                Button(L10n.t('上一级', 'Up'))
                  .height(28)
                  .fontSize(12)
                  .buttonStyle(ButtonStyleMode.TEXTUAL)
                  .padding({ left: 4, right: 6 })
                  .onClick(() => {
                    this.backFolder();
                  })
                Text('›')
                  .fontSize(12)
                  .fontColor($r('sys.color.font_tertiary'))
                  .margin({ right: 2 })
              }
              Scroll() {
                Row() {
                  this.crumbChip(platformLabel(this.platform), 0)
                  ForEach(this.pathTitles, (title: string, index: number) => {
                    Text('›')
                      .fontSize(12)
                      .fontColor($r('sys.color.font_tertiary'))
                      .margin({ left: 2, right: 2 })
                    this.crumbChip(title, index + 1)
                  }, (title: string, index: number) => `${index}|${title}`)
                }
              }
              .scrollable(ScrollDirection.Horizontal)
              .scrollBar(BarState.Off)
              .layoutWeight(1)
              .align(Alignment.Start)
            }
            .width('100%')
            .margin({ top: 6 })
          }

          if (this.showSearch && !this.selectMode) {
            Search({ value: this.keyword, placeholder: L10n.t('搜索当前目录文件', 'Search this folder') })
              .width('100%')
              .height(38)
              .margin({ top: 8 })
              .onChange((value: string) => {
                this.keyword = value;
              })
          }
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 8, bottom: 6 })

        if (this.loading) {
          Column() {
            LoadingProgress()
              .width(36)
              .height(36)
              .color($r('sys.color.brand'))
            Text(L10n.t('正在加载…', 'Loading...'))
              .fontSize(13)
              .fontColor($r('sys.color.font_secondary'))
              .margin({ top: 8 })
          }
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else if (this.errorText.length > 0) {
          Column() {
            SymbolGlyph($r('sys.symbol.exclamationmark_circle'))
              .fontSize(36)
              .fontColor([$r('sys.color.font_tertiary')])
              .margin({ bottom: 10 })
            Text(this.errorText)
              .fontSize(13)
              .fontColor($r('sys.color.font_secondary'))
              .textAlign(TextAlign.Center)
              .lineHeight(18)
              .padding({ left: 32, right: 32 })
            Row() {
              Button(L10n.t('重试', 'Retry'))
                .height(36)
                .fontSize(13)
                .buttonStyle(ButtonStyleMode.EMPHASIZED)
                .enabled(!this.loading)
                .onClick(() => {
                  this.reloadCurrent();
                })
              if (this.pathTitles.length > 0) {
                Button(L10n.t('上一级', 'Up'))
                  .height(36)
                  .fontSize(13)
                  .buttonStyle(ButtonStyleMode.NORMAL)
                  .margin({ left: 10 })
                  .onClick(() => {
                    this.backFolder();
                  })
              }
            }
            .margin({ top: 14 })
          }
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
          .padding({ bottom: 24 })
        } else if (this.displayItems().length === 0) {
          Column() {
            SymbolGlyph($r('sys.symbol.folder'))
              .fontSize(40)
              .fontColor([$r('sys.color.font_tertiary')])
              .margin({ bottom: 12 })
            Text(this.keyword.trim().length > 0
              ? L10n.t(`未找到匹配「${this.keyword.trim()}」的文件`, `No files match "${this.keyword.trim()}"`)
              : L10n.t('此目录为空', 'This folder is empty'))
              .fontSize(14)
              .fontColor($r('sys.color.font_secondary'))
              .textAlign(TextAlign.Center)
            Text(this.keyword.trim().length > 0
              ? L10n.t('试试其他关键词', 'Try another keyword')
              : (this.pathTitles.length === 0
                ? L10n.t('点击右上角 + 新建文件夹或上传文件', 'Use + at the top right to create a folder or upload files')
                : L10n.t('返回上一级或刷新试试', 'Go up a level or refresh')))
              .fontSize(12)
              .fontColor($r('sys.color.font_tertiary'))
              .textAlign(TextAlign.Center)
              .margin({ top: 6 })
          }
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
          .padding({ left: 32, right: 32, bottom: 24 })
        } else {
          List({ space: 8 }) {
            ForEach(this.displayItems(), (item: ResolvedItem) => {
              ListItem() {
                Row() {
                  if (this.selectMode) {
                    Checkbox({ name: item.id, group: 'drive' })
                      .select(this.isSelected(item.id))
                      .onChange((value: boolean) => {
                        this.toggleSelect(item.id, value);
                      })
                      .margin({ right: 8 })
                  }
                  Stack() {
                    SymbolGlyph(item.isDir ? $r('sys.symbol.folder') : $r('sys.symbol.doc_text'))
                      .fontSize(21)
                      .fontColor([item.isDir ? $r('sys.color.brand') : $r('sys.color.font_secondary')])
                  }
                  .width(40)
                  .height(40)
                  .borderRadius(12)
                  .backgroundColor($r('sys.color.comp_background_tertiary'))
                  Column() {
                    Text(item.name.length > 0 ? item.name : L10n.t('未命名', 'Unnamed'))
                      .fontSize(15)
                      .fontColor($r('sys.color.font_primary'))
                      .maxLines(2)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                    Text(this.itemMeta(item))
                      .fontSize(12)
                      .fontColor($r('sys.color.font_secondary'))
                      .margin({ top: 3 })
                  }
                  .layoutWeight(1)
                  .alignItems(HorizontalAlign.Start)
                  .margin({ left: 10 })

                  if (!this.selectMode) {
                    if (item.isDir) {
                      Button(L10n.t('打开', 'Open'))
                        .height(34)
                        .fontSize(13)
                        .buttonStyle(ButtonStyleMode.NORMAL)
                        .onClick(() => {
                          this.openFolder(item);
                        })
                    } else {
                      if (isPreviewable(item.name)) {
                        Button() {
                          SymbolGlyph($r('sys.symbol.eye'))
                            .fontSize(18)
                            .fontColor([$r('sys.color.brand')])
                        }
                        .width(34)
                        .height(34)
                        .buttonStyle(ButtonStyleMode.NORMAL)
                        .margin({ right: 6 })
                        .onClick(() => {
                          this.openPreview(item);
                        })
                      }
                      Button(L10n.t('下载', 'Download'))
                        .height(34)
                        .fontSize(13)
                        .buttonStyle(ButtonStyleMode.EMPHASIZED)
                        .onClick(() => {
                          this.onDownload(item);
                        })
                    }
                  }
                }
                .width('100%')
                .padding(14)
                .backgroundColor($r('sys.color.comp_background_list_card'))
                .borderRadius(16)
                .shadow({ radius: 12, color: '#0D000000', offsetX: 0, offsetY: 3 })
                .border({
                  width: 1,
                  color: this.selectMode && this.isSelected(item.id)
                    ? $r('sys.color.brand')
                    : $r('sys.color.comp_background_list_card')
                })
                .animation({ duration: 160, curve: Curve.EaseOut })
                .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.99 })
                .gesture(LongPressGesture({ repeat: false, duration: 400 })
                  .onAction(() => {
                    if (!this.selectMode) {
                      this.lastLongPressAt = Date.now();
                      this.enterSelectMode(item);
                    }
                  }))
                .onClick(() => {
                  if (Date.now() - this.lastLongPressAt < 500) {
                    return;
                  }
                  if (this.selectMode) {
                    this.toggleSelect(item.id, !this.isSelected(item.id));
                  } else if (item.isDir) {
                    this.openFolder(item);
                  } else if (isPreviewable(item.name)) {
                    this.openPreview(item);
                  }
                })
              }
            }, (item: ResolvedItem) => this.itemKey(item))
          }
          .width('100%')
          .layoutWeight(1)
          .padding({ left: 16, right: 16, bottom: 16 })
          .scrollBar(BarState.Off)
        }

        // 多选底部操作栏：下载 / 分享 / 移动 / 重命名 / 删除
        if (this.selectMode) {
          Row() {
            Column() {
              SymbolGlyph($r('sys.symbol.arrow_down_circle'))
                .fontSize(22)
                .fontColor([this.selectedFiles().length > 0
                  ? $r('sys.color.brand')
                  : $r('sys.color.font_tertiary')])
              Text(L10n.t('下载', 'Download'))
                .fontSize(11)
                .fontColor(this.selectedFiles().length > 0
                  ? $r('sys.color.brand')
                  : $r('sys.color.font_tertiary'))
                .margin({ top: 4 })
            }
            .layoutWeight(1)
            .height(50)
            .justifyContent(FlexAlign.Center)
            .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.94 })
            .onClick(() => {
              if (this.selectedFiles().length > 0) {
                this.downloadSelected();
              }
            })

            Column() {
              SymbolGlyph($r('sys.symbol.arrow_up_to_line'))
                .fontSize(22)
                .fontColor([this.selectedIds.length > 0 && !this.loading
                  ? $r('sys.color.brand')
                  : $r('sys.color.font_tertiary')])
              Text(L10n.t('分享', 'Share'))
                .fontSize(11)
                .fontColor(this.selectedIds.length > 0 && !this.loading
                  ? $r('sys.color.brand')
                  : $r('sys.color.font_tertiary'))
                .margin({ top: 4 })
            }
            .layoutWeight(1)
            .height(50)
            .justifyContent(FlexAlign.Center)
            .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.94 })
            .onClick(() => {
              if (this.selectedIds.length > 0 && !this.loading) {
                this.openShareDialog();
              }
            })

            Column() {
              SymbolGlyph($r('sys.symbol.folder'))
                .fontSize(22)
                .fontColor([this.selectedIds.length > 0 && !this.loading
                  ? $r('sys.color.brand')
                  : $r('sys.color.font_tertiary')])
              Text(L10n.t('移动', 'Move'))
                .fontSize(11)
                .fontColor(this.selectedIds.length > 0 && !this.loading
                  ? $r('sys.color.brand')
                  : $r('sys.color.font_tertiary'))
                .margin({ top: 4 })
            }
            .layoutWeight(1)
            .height(50)
            .justifyContent(FlexAlign.Center)
            .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.94 })
            .onClick(() => {
              if (this.selectedIds.length > 0 && !this.loading) {
                this.openMoveDialog();
              }
            })

            Column() {
              SymbolGlyph($r('sys.symbol.doc_text'))
                .fontSize(22)
                .fontColor([this.selectedIds.length === 1 && !this.loading
                  ? $r('sys.color.brand')
                  : $r('sys.color.font_tertiary')])
              Text(L10n.t('重命名', 'Rename'))
                .fontSize(11)
                .fontColor(this.selectedIds.length === 1 && !this.loading
                  ? $r('sys.color.brand')
                  : $r('sys.color.font_tertiary'))
                .margin({ top: 4 })
            }
            .layoutWeight(1)
            .height(50)
            .justifyContent(FlexAlign.Center)
            .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.94 })
            .onClick(() => {
              if (this.selectedIds.length === 1 && !this.loading) {
                this.openRenameDialog();
              }
            })

            Column() {
              SymbolGlyph($r('sys.symbol.xmark'))
                .fontSize(22)
                .fontColor([this.selectedIds.length > 0 && !this.loading
                  ? $r('sys.color.warning')
                  : $r('sys.color.font_tertiary')])
              Text(L10n.t('删除', 'Delete'))
                .fontSize(11)
                .fontColor(this.selectedIds.length > 0 && !this.loading
                  ? $r('sys.color.warning')
                  : $r('sys.color.font_tertiary'))
                .margin({ top: 4 })
            }
            .layoutWeight(1)
            .height(50)
            .justifyContent(FlexAlign.Center)
            .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.94 })
            .onClick(() => {
              if (this.selectedIds.length > 0 && !this.loading) {
                this.confirmDeleteSelected();
              }
            })
          }
          .width('100%')
          .padding({ left: 8, right: 8, top: 6, bottom: 10 })
          .backgroundColor($r('sys.color.background_primary'))
          .shadow({ radius: 16, color: '#12000000', offsetX: 0, offsetY: -4 })
          .animation({ duration: 200, curve: Curve.EaseOut })
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor($r('sys.color.background_secondary'))

      if (this.showNameDialog) {
        Column() {
          Column() {
            Text(this.nameDialogMode === 'create'
              ? L10n.t('新建文件夹', 'New folder')
              : L10n.t('重命名', 'Rename'))
              .width('100%')
              .fontSize(17)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('sys.color.font_primary'))
            TextInput({
              text: this.nameInput,
              placeholder: L10n.t('请输入名称', 'Enter a name')
            })
              .width('100%')
              .height(42)
              .backgroundColor($r('sys.color.comp_background_tertiary'))
              .borderRadius(10)
              .margin({ top: 14 })
              .onChange((value: string) => {
                this.nameInput = value;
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
                  this.showNameDialog = false;
                  this.renameTarget = null;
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
                  Text(L10n.t('确定', 'OK'))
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
                  this.confirmNameDialog();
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

      if (this.showShare) {
        DriveShareView({
          lang: this.lang,
          platform: this.platform,
          cookieValue: this.cookieValue,
          items: this.shareItems,
          onClose: () => {
            this.showShare = false;
            this.shareItems = [];
            this.clearSelection();
          }
        })
          .width('100%')
          .height('100%')
      }

      if (this.showMove) {
        DriveMoveView({
          lang: this.lang,
          platform: this.platform,
          cookieValue: this.cookieValue,
          items: this.moveItems,
          onDone: () => {
            this.afterMoveDone();
          },
          onCancel: () => {
            this.showMove = false;
            this.moveItems = [];
          }
        })
          .width('100%')
          .height('100%')
      }

      if (this.showUpload) {
        DriveUploadView({
          lang: this.lang,
          platform: this.platform,
          cookieValue: this.cookieValue,
          parentId: this.currentParentId,
          parentTitle: this.currentFolderTitle(),
          onUploaded: (count: number) => {
            this.afterUploadDone(count);
          },
          onClose: () => {
            this.showUpload = false;
          }
        })
          .width('100%')
          .height('100%')
      }

      if (this.previewItem !== null) {
        PreviewView({
          lang: this.lang,
          item: this.previewItem as ResolvedItem,
          canDownload: true,
          onDownload: () => {
            const target = this.previewItem;
            this.previewItem = null;
            if (target !== null) {
              this.onDownload(target);
            }
          },
          onClose: () => {
            this.previewItem = null;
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
