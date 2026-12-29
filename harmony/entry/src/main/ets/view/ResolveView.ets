import { promptAction } from '@kit.ArkUI';
import { abilityAccessCtrl, common } from '@kit.AbilityKit';
import { pasteboard } from '@kit.BasicServicesKit';
import { AppLog } from '../common/AppLog';
import { backDispatcher, BackListener } from '../common/BackDispatcher';
import { DeepLinkPayload, DeepLinkStore } from '../common/DeepLink';
import { L10n, Lang } from '../common/L10n';
import { formatBytes } from '../common/Format';
import { isPreviewable } from '../common/PreviewTypes';
import { linkKindLabel, platformLabel, platformLogo } from '../common/Providers';
import { detectLink, extractMultiLineLinkCandidates } from '../core/LinkDetector';
import { coreApi } from '../core/CoreBridge';
import { accountStore } from '../data/AccountStore';
import { ResolveHistoryEntry, ResolveStore, SavedBookmark } from '../data/ResolveStore';
import { ResolvedItem } from '../model/Models';
import { BatchCollectResult, BatchDownloader, BatchRunResult } from '../service/BatchDownloader';
import { DownloadLinkView } from './DownloadLinkView';
import { PreviewView } from './PreviewView';
import { QrScannerView } from './QrScannerView';
import { SaveToDriveView } from './SaveToDriveView';

@Component
export struct ResolveView {
  @Prop lang: Lang = 'zh';
  @Prop isWide: boolean = false;
  @Prop @Watch('onActiveChange') active: boolean = true;
  onDownload: (item: ResolvedItem, name: string) => void = () => {};
  onSwitchToDownloads: () => void = () => {};

  @State inputText: string = '';
  @State manualPwd: string = '';
  @State loading: boolean = false;
  @State errorText: string = '';
  @State note: string = '';
  @State detectedKind: string = '';
  @State detectedPlatform: string = '';
  @State detectedShareId: string = '';
  @State detectedPassword: string = '';
  @State items: ResolvedItem[] = [];
  @State searchText: string = '';
  @State pathTitles: string[] = [];
  @State bookmarks: SavedBookmark[] = [];
  @State history: ResolveHistoryEntry[] = [];
  @State bookmarksExpanded: boolean = false;
  @State historyExpanded: boolean = false;
  @State clipboardSuggestion: string = '';
  @State scanning: boolean = false;
  @State showScanner: boolean = false;
  @State inputFocused: boolean = false;
  @State showSaveToDrive: boolean = false;
  @State saveTargetItem: ResolvedItem | null = null;
  @State previewItem: ResolvedItem | null = null;
  @State downloadTarget: ResolvedItem | null = null;
  @State linkCandidates: string[] = [];
  @State selectMode: boolean = false;
  @State selectedKeys: string[] = [];
  @State batchWorking: boolean = false;
  @State batchProgressText: string = '';
  private batchRunner: BatchDownloader | null = null;
  private folderStack: ResolvedItem[][] = [];
  private backListener: BackListener = (): boolean => {
    if (!this.active) {
      return false;
    }
    if (this.batchWorking) {
      return true;
    }
    if (this.selectMode) {
      this.exitSelectMode();
      return true;
    }
    return false;
  };
  private lastResolvedLink: string = '';
  private ignoredClipboard: string = '';
  private deepLinkListener: (payload: DeepLinkPayload) => void = (payload: DeepLinkPayload) => {
    this.applyDeepLink(payload);
  };

  aboutToAppear(): void {
    backDispatcher.register(this.backListener);
    this.reloadResolveStore();
    this.checkClipboardSuggestion();
    DeepLinkStore.addListener(this.deepLinkListener);
    const pending = DeepLinkStore.consumePending();
    if (pending !== null) {
      this.applyDeepLink(pending);
    }
  }

  aboutToDisappear(): void {
    backDispatcher.unregister(this.backListener);
    DeepLinkStore.removeListener(this.deepLinkListener);
  }

  private applyDeepLink(payload: DeepLinkPayload): void {
    const text = payload.text.trim();
    if (text.length === 0) {
      return;
    }
    this.inputText = text;
    if (payload.password.length > 0) {
      this.manualPwd = payload.password;
    }
    this.clipboardSuggestion = '';
    this.ignoredClipboard = text;
    this.linkCandidates = [];
    AppLog.info('deeplink', 'applied to resolver');
    this.resolveNow();
  }

  onActiveChange(): void {
    if (this.active) {
      this.checkClipboardSuggestion();
    }
  }

  private checkClipboardSuggestion(): void {
    if (!this.active) {
      return;
    }
    try {
      const data = pasteboard.getSystemPasteboard().getDataSync();
      const text = data.getPrimaryText().trim();
      if (text.length === 0 || text.length > 2000) {
        return;
      }
      if (text === this.inputText.trim() || text === this.ignoredClipboard) {
        return;
      }
      if (detectLink(text) === null) {
        return;
      }
      this.clipboardSuggestion = text;
    } catch (err) {
      // 部分设备无剪贴板读取权限，忽略即可，用户仍可手动粘贴。
    }
  }

  private clipboardSuggestionTitle(): string {
    const parsed = detectLink(this.clipboardSuggestion);
    if (parsed === null) {
      return L10n.t('检测到链接', 'Link detected');
    }
    if (parsed.kind === 'direct') {
      return L10n.t('检测到下载链接', 'Download link detected');
    }
    return L10n.t(`检测到 ${platformLabel(parsed.platform)} 分享链接`, `${platformLabel(parsed.platform)} share link detected`);
  }

  private useClipboardSuggestion(): void {
    const suggestion = this.clipboardSuggestion;
    if (suggestion.length === 0) {
      return;
    }
    this.manualPwd = '';
    this.clipboardSuggestion = '';
    this.ignoredClipboard = suggestion;
    this.applyExtractedText(suggestion);
    this.resolveNow();
  }

  private dismissClipboardSuggestion(): void {
    this.ignoredClipboard = this.clipboardSuggestion;
    this.clipboardSuggestion = '';
  }

  private async scanQrCode(): Promise<void> {
    if (this.scanning) {
      return;
    }
    this.scanning = true;
    try {
      const context = getContext(this) as common.UIAbilityContext;
      const atManager = abilityAccessCtrl.createAtManager();
      const result = await atManager.requestPermissionsFromUser(context, ['ohos.permission.CAMERA']);
      if (result.authResults.length > 0 && result.authResults[0] !== 0) {
        promptAction.showToast({
          message: L10n.t('需要相机权限才能扫码', 'Camera permission is required to scan')
        });
        return;
      }
      this.showScanner = true;
    } catch (err) {
      const error = err as Error;
      promptAction.showToast({
        message: L10n.t(`无法打开扫码：${error.message}`, `Cannot open scanner: ${error.message}`)
      });
    } finally {
      this.scanning = false;
    }
  }

  private openSaveToDrive(item: ResolvedItem): void {
    this.saveTargetItem = item;
    this.showSaveToDrive = true;
  }

  private closeSaveToDrive(): void {
    this.showSaveToDrive = false;
    this.saveTargetItem = null;
  }

  private openDownloadLink(item: ResolvedItem): void {
    if (item.isDir) {
      return;
    }
    this.downloadTarget = item;
  }

  private closeDownloadLink(): void {
    this.downloadTarget = null;
  }

  private handleDownloadStart(name: string): void {
    const target = this.downloadTarget;
    this.closeDownloadLink();
    if (target !== null) {
      this.onDownload(target, name);
    }
  }

  private openPreview(item: ResolvedItem): void {
    if (item.isDir || !isPreviewable(item.name)) {
      return;
    }
    this.previewItem = item;
  }

  private handleScannedValue(value: string): void {
    this.showScanner = false;
    const text = value.trim();
    if (text.length === 0) {
      return;
    }
    this.linkCandidates = [];
    this.inputText = text;
    this.manualPwd = '';
    this.clipboardSuggestion = '';
    this.ignoredClipboard = text;
    this.resolveNow();
  }

  private reloadResolveStore(): void {
    this.bookmarks = ResolveStore.loadBookmarks();
    this.history = ResolveStore.loadHistory();
  }

  private toggleBookmarksExpanded(): void {
    animateTo({ duration: 220, curve: Curve.EaseOut }, () => {
      this.bookmarksExpanded = !this.bookmarksExpanded;
    });
  }

  private toggleHistoryExpanded(): void {
    animateTo({ duration: 220, curve: Curve.EaseOut }, () => {
      this.historyExpanded = !this.historyExpanded;
    });
  }

  private pinnedBookmarks(): SavedBookmark[] {
    return this.bookmarks.filter((item: SavedBookmark) => item.homePinned);
  }

  private isCurrentBookmarked(): boolean {
    const text = this.inputText.trim();
    if (text.length === 0) {
      return false;
    }
    // 读取 bookmarks 状态而不是 ResolveStore，收藏变更后按钮才能随状态刷新
    return this.bookmarks.some((item: SavedBookmark) => item.link === text);
  }

  private toggleBookmarkCurrent(): void {
    const text = this.inputText.trim();
    if (text.length === 0) {
      promptAction.showToast({ message: L10n.t('请先输入或粘贴链接', 'Enter or paste a link first') });
      return;
    }
    let title = '';
    let platform = '';
    if (this.lastResolvedLink === text && this.items.length > 0) {
      if (this.items[0].name.length > 0) {
        title = this.items[0].name;
      }
      if (this.detectedPlatform.length > 0) {
        platform = this.detectedPlatform;
      }
    }
    const added = ResolveStore.toggleBookmark(text, this.manualPwd.trim(), title, platform);
    this.reloadResolveStore();
    if (added) {
      animateTo({ duration: 220, curve: Curve.EaseOut }, () => {
        this.bookmarksExpanded = true;
      });
    }
    promptAction.showToast({
      message: added ? L10n.t('已收藏', 'Bookmarked') : L10n.t('已取消收藏', 'Bookmark removed')
    });
  }

  private useBookmark(bookmark: SavedBookmark): void {
    this.linkCandidates = [];
    this.inputText = bookmark.link;
    this.manualPwd = bookmark.pwd;
    this.resolveNow();
  }

  private useHistoryEntry(entry: ResolveHistoryEntry): void {
    this.linkCandidates = [];
    this.inputText = entry.link;
    this.manualPwd = entry.pwd;
    this.resolveNow();
  }

  private removeBookmarkItem(id: string): void {
    ResolveStore.removeBookmark(id);
    this.reloadResolveStore();
    promptAction.showToast({ message: L10n.t('已删除收藏', 'Bookmark deleted') });
  }

  private toggleBookmarkPin(bookmark: SavedBookmark): void {
    const pinned = ResolveStore.toggleHomePinned(bookmark.id);
    this.reloadResolveStore();
    promptAction.showToast({
      message: pinned ? L10n.t('已设为快捷方式', 'Pinned to shortcuts') : L10n.t('已取消快捷方式', 'Removed from shortcuts')
    });
  }

  private removeHistoryItem(link: string): void {
    this.history = ResolveStore.removeHistory(link);
  }

  private clearAllHistory(): void {
    ResolveStore.clearHistory();
    this.history = [];
    promptAction.showToast({ message: L10n.t('已清空历史', 'History cleared') });
  }

  private historyTime(ts: number): string {
    if (ts <= 0) {
      return '';
    }
    const date = new Date(ts);
    const month = `${date.getMonth() + 1}`.padStart(2, '0');
    const day = `${date.getDate()}`.padStart(2, '0');
    const hour = `${date.getHours()}`.padStart(2, '0');
    const minute = `${date.getMinutes()}`.padStart(2, '0');
    return `${month}-${day} ${hour}:${minute}`;
  }

  private resetDetection(): void {
    this.detectedKind = '';
    this.detectedPlatform = '';
    this.detectedShareId = '';
    this.detectedPassword = '';
    this.note = '';
  }

  private clearInput(): void {
    this.inputText = '';
    this.manualPwd = '';
    this.linkCandidates = [];
    this.errorText = '';
    this.items = [];
    this.searchText = '';
    this.folderStack = [];
    this.pathTitles = [];
    this.resetDetection();
    this.exitSelectMode();
  }

  private async openFolder(item: ResolvedItem): Promise<void> {
    this.exitSelectMode();
    this.loading = true;
    this.errorText = '';
    try {
      const children = await coreApi().listShareDir(item, accountStore().cookiesJson());
      const snapshot = this.items.slice();
      this.folderStack.push(snapshot);
      const titles = this.pathTitles.slice();
      titles.push(item.name.length > 0 ? item.name : L10n.t('文件夹', 'Folder'));
      this.pathTitles = titles;
      this.items = children;
      this.searchText = '';
      this.note = '';
    } catch (err) {
      const error = err as Error;
      this.errorText = error.message;
    } finally {
      this.loading = false;
    }
  }

  private backFolder(): void {
    this.exitSelectMode();
    const previous = this.folderStack.pop();
    if (previous !== undefined) {
      this.items = previous;
    }
    if (this.pathTitles.length > 0) {
      const titles = this.pathTitles.slice();
      titles.pop();
      this.pathTitles = titles;
    }
    this.errorText = '';
    this.searchText = '';
  }

  private onPasteButtonClick(result: PasteButtonOnClickResult): void {
    AppLog.info('paste', `button clicked result=${result}`);
    if (result !== PasteButtonOnClickResult.SUCCESS) {
      promptAction.showToast({
        message: L10n.t('无法读取剪贴板，请长按输入框手动粘贴', 'Cannot read clipboard; long-press the input box to paste')
      });
      return;
    }
    try {
      const data = pasteboard.getSystemPasteboard().getDataSync();
      const text = data.getPrimaryText().trim();
      AppLog.info('paste', `clipboard length=${text.length} link=${detectLink(text) !== null}`);
      if (text.length === 0) {
        promptAction.showToast({ message: L10n.t('剪贴板里没有文本', 'Clipboard has no text') });
        return;
      }
      if (detectLink(text) !== null) {
        this.clipboardSuggestion = text;
      } else {
        this.linkCandidates = [];
        this.inputText = text;
        this.clipboardSuggestion = '';
      }
    } catch (err) {
      const error = err as Error;
      AppLog.error('paste', `clipboard read failed: ${error.message}`);
      promptAction.showToast({
        message: L10n.t('无法读取剪贴板，请长按输入框手动粘贴', 'Cannot read clipboard; long-press the input box to paste')
      });
    }
  }

  private async resolveNow(): Promise<void> {
    this.exitSelectMode();
    const text = this.inputText.trim();
    if (text.length === 0) {
      this.errorText = L10n.t('请先粘贴分享链接或直链', 'Paste a share link or direct URL first');
      return;
    }
    this.loading = true;
    this.errorText = '';
    this.items = [];
    this.searchText = '';
    this.folderStack = [];
    this.pathTitles = [];
    this.resetDetection();
    try {
      const payload = await coreApi().resolve(text, this.manualPwd.trim(), accountStore().cookiesJson());
      this.detectedKind = payload.parsed.kind;
      this.detectedPlatform = payload.parsed.platform;
      this.detectedShareId = payload.parsed.shareId;
      this.detectedPassword = payload.parsed.password;
      this.note = payload.note;
      this.items = payload.items;
      this.lastResolvedLink = text;
      ResolveStore.recordHistory(text, this.manualPwd.trim());
      if (payload.items.length > 0 && payload.items[0].name.length > 0) {
        ResolveStore.updateBookmarkTitle(text, payload.items[0].name);
      }
      this.reloadResolveStore();
      AppLog.info('resolve', `resolved kind=${payload.parsed.kind} platform=${payload.parsed.platform} items=${payload.items.length}`);
    } catch (err) {
      const error = err as Error;
      this.errorText = error.message;
      AppLog.error('resolve', `failed platform=${this.detectedPlatform || 'unknown'}: ${error.message}`);
    } finally {
      this.loading = false;
    }
  }

  private itemKey(item: ResolvedItem): string {
    return `${item.id}|${item.platform}|${item.name}`;
  }

  private applyExtractedText(text: string): void {
    const candidates = extractMultiLineLinkCandidates(text);
    if (candidates.length > 1) {
      this.linkCandidates = candidates;
      const target = candidates[0];
      this.inputText = target;
      this.applyExtractedPassword(target);
      promptAction.showToast({
        message: L10n.t(
          `检测到 ${candidates.length} 条链接，已提取第 1 条，可在下方切换`,
          `Detected ${candidates.length} links; extracted the first one. Switch below`
        )
      });
      return;
    }
    this.linkCandidates = [];
    this.inputText = text;
  }

  private applyExtractedPassword(text: string): void {
    const parsed = detectLink(text);
    if (parsed !== null && parsed.password.length > 0) {
      this.manualPwd = parsed.password;
    }
  }

  private refreshCandidates(value: string): void {
    if (value.trim().length === 0) {
      this.linkCandidates = [];
      return;
    }
    const candidates = extractMultiLineLinkCandidates(value);
    if (candidates.length > 1) {
      this.linkCandidates = candidates;
    }
  }

  private selectCandidate(candidate: string): void {
    this.inputText = candidate;
    this.applyExtractedPassword(candidate);
  }

  private candidateLabel(candidate: string, index: number): string {
    const short = candidate.length > 28 ? `${candidate.substring(0, 28)}…` : candidate;
    return `${index + 1}. ${short}`;
  }

  private isSelected(item: ResolvedItem): boolean {
    return this.selectedKeys.indexOf(this.itemKey(item)) >= 0;
  }

  private toggleSelect(item: ResolvedItem, checked: boolean): void {
    const key = this.itemKey(item);
    if (checked) {
      if (this.selectedKeys.indexOf(key) < 0) {
        const next = this.selectedKeys.slice();
        next.push(key);
        this.selectedKeys = next;
      }
    } else {
      this.selectedKeys = this.selectedKeys.filter((value: string) => value !== key);
    }
  }

  private selectableKeys(): string[] {
    return this.filteredItems().map((item: ResolvedItem) => this.itemKey(item));
  }

  private allSelected(): boolean {
    const keys = this.selectableKeys();
    if (keys.length === 0) {
      return false;
    }
    for (const key of keys) {
      if (this.selectedKeys.indexOf(key) < 0) {
        return false;
      }
    }
    return true;
  }

  private toggleSelectAll(): void {
    if (this.allSelected()) {
      this.selectedKeys = [];
      return;
    }
    this.selectedKeys = this.selectableKeys();
  }

  private selectedItems(): ResolvedItem[] {
    return this.items.filter((item: ResolvedItem) => this.isSelected(item));
  }

  private selectedCount(): number {
    return this.selectedItems().length;
  }

  private enterSelectMode(item: ResolvedItem | null): void {
    this.selectMode = true;
    this.selectedKeys = item === null ? [] : [this.itemKey(item)];
  }

  private exitSelectMode(): void {
    if (!this.selectMode && this.selectedKeys.length === 0) {
      return;
    }
    this.selectMode = false;
    this.selectedKeys = [];
  }

  private async batchDownloadSelected(): Promise<void> {
    if (this.batchWorking) {
      return;
    }
    const selected = this.selectedItems();
    if (selected.length === 0) {
      promptAction.showToast({ message: L10n.t('请先选择文件', 'Select files first') });
      return;
    }
    const runner = new BatchDownloader();
    this.batchRunner = runner;
    this.batchWorking = true;
    this.batchProgressText = L10n.t('正在收集文件…', 'Collecting files…');
    try {
      const cookies = accountStore().cookiesJson();
      const collected: BatchCollectResult = await runner.collect(selected, cookies, (text: string) => {
        this.batchProgressText = text;
      });
      if (collected.interrupted) {
        promptAction.showToast({ message: L10n.t('已中断批量下载', 'Batch download cancelled') });
        return;
      }
      let failCount = collected.failCount;
      let firstReason = collected.firstFailReason;
      if (collected.entries.length === 0) {
        if (failCount > 0) {
          promptAction.showToast({
            message: L10n.t(
              `已加入 0 个，${failCount} 个失败（原因：${firstReason}）`,
              `Added 0, ${failCount} failed (reason: ${firstReason})`
            )
          });
        } else {
          promptAction.showToast({ message: L10n.t('所选文件夹为空', 'Selected folders are empty') });
        }
        return;
      }
      const total = collected.entries.length;
      this.batchProgressText = L10n.t(`正在获取下载链接 1/${total}`, `Fetching download links 1/${total}`);
      const run: BatchRunResult = await runner.run(collected.entries, (done: number, count: number) => {
        this.batchProgressText = L10n.t(
          `正在获取下载链接 ${done}/${count}`,
          `Fetching download links ${done}/${count}`
        );
      });
      failCount += run.failCount;
      if (firstReason.length === 0) {
        firstReason = run.firstFailReason;
      }
      AppLog.info('download',
        `batch done selected=${selected.length} entries=${total} ok=${run.okCount} fail=${failCount} interrupted=${run.interrupted}`);
      if (run.interrupted) {
        promptAction.showToast({ message: L10n.t('已中断批量下载', 'Batch download cancelled') });
      } else if (failCount === 0) {
        promptAction.showToast({
          message: run.okCount > 0
            ? L10n.t(`已加入 ${run.okCount} 个下载任务`, `Added ${run.okCount} download tasks`)
            : L10n.t('获取下载链接失败', 'Failed to fetch download links')
        });
      } else if (firstReason.length > 0) {
        promptAction.showToast({
          message: L10n.t(
            `已加入 ${run.okCount} 个，${failCount} 个失败（原因：${firstReason}）`,
            `Added ${run.okCount}, ${failCount} failed (reason: ${firstReason})`
          )
        });
      } else {
        promptAction.showToast({
          message: L10n.t(`已加入 ${run.okCount} 个，${failCount} 个失败`, `Added ${run.okCount}, ${failCount} failed`)
        });
      }
      if (!run.interrupted && run.okCount > 0) {
        this.onSwitchToDownloads();
      }
    } catch (err) {
      const error = err as Error;
      promptAction.showToast({
        message: error.message.length > 0 ? error.message : L10n.t('批量下载失败', 'Batch download failed')
      });
    } finally {
      this.batchWorking = false;
      this.batchProgressText = '';
      this.batchRunner = null;
      this.exitSelectMode();
    }
  }

  private filteredItems(): ResolvedItem[] {
    const keyword = this.searchText.trim().toLowerCase();
    if (keyword.length === 0) {
      return this.items;
    }
    return this.items.filter((item: ResolvedItem) => item.name.toLowerCase().indexOf(keyword) >= 0);
  }

  private resultTitle(): string {
    const title = this.pathTitles.length > 0
      ? L10n.t('当前目录', 'Current folder')
      : L10n.t('解析结果', 'Results');
    if (this.searchText.trim().length > 0) {
      return `${title} · ${this.filteredItems().length}/${this.items.length}`;
    }
    return `${title} · ${this.items.length}`;
  }

  private emptyHintText(): string {
    return L10n.t(
      '支持夸克、UC、迅雷、百度、123、115、蓝奏、城通等分享链接，以及 GitHub、视频站、直链与磁力链接',
      'Supports Quark, UC, Xunlei, Baidu, 123, 115, Lanzou and CTfile shares, plus GitHub, video sites, direct URLs and magnets'
    );
  }

  @Builder
  clipboardSuggestionCard() {
    Column() {
      Row() {
        SymbolGlyph($r('sys.symbol.doc_text'))
          .fontSize(20)
          .fontColor([$r('sys.color.brand')])
        Column() {
          Text(this.clipboardSuggestionTitle())
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.font_primary'))
          Text(L10n.t('是否粘贴到解析框并开始解析？', 'Paste into the resolver and start resolving?'))
            .fontSize(12)
            .fontColor($r('sys.color.font_secondary'))
            .margin({ top: 2 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        .margin({ left: 10 })
      }
      .width('100%')

      Text(this.clipboardSuggestion)
        .width('100%')
        .fontSize(12)
        .fontColor($r('sys.color.font_secondary'))
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .margin({ top: 8 })

      Row() {
        Button(L10n.t('忽略', 'Ignore'))
          .height(34)
          .fontSize(13)
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .onClick(() => {
            this.dismissClipboardSuggestion();
          })
        Button(L10n.t('粘贴并解析', 'Paste & resolve'))
          .height(34)
          .fontSize(13)
          .buttonStyle(ButtonStyleMode.EMPHASIZED)
          .margin({ left: 6 })
          .onClick(() => {
            this.useClipboardSuggestion();
          })
      }
      .width('100%')
      .justifyContent(FlexAlign.End)
      .margin({ top: 8 })
    }
    .width('100%')
    .padding(14)
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .borderRadius(16)
    .shadow({ radius: 16, color: '#10000000', offsetX: 0, offsetY: 4 })
  }

  @Builder
  shortcutSection() {
    Column() {
      Row() {
        Text(L10n.t('快捷方式', 'Shortcuts'))
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
        Blank()
        Text(L10n.t('点击直接解析', 'Tap to resolve'))
          .fontSize(11)
          .fontColor($r('sys.color.font_secondary'))
      }
      .width('100%')

      Scroll() {
        Row() {
          ForEach(this.pinnedBookmarks(), (item: SavedBookmark) => {
            Column() {
              Text(item.title.length > 0 ? item.title : item.link)
                .width('100%')
                .fontSize(13)
                .fontWeight(FontWeight.Medium)
                .fontColor($r('sys.color.brand'))
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              Text(item.pwd.length > 0
                ? `${platformLabel(item.platform)} · ${L10n.t('码', 'Code')}:${item.pwd}`
                : platformLabel(item.platform))
                .width('100%')
                .fontSize(11)
                .fontColor($r('sys.color.font_secondary'))
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .margin({ top: 4 })
            }
            .width(132)
            .height(64)
            .padding({ left: 10, right: 10 })
            .justifyContent(FlexAlign.Center)
            .alignItems(HorizontalAlign.Start)
            .backgroundColor($r('sys.color.comp_background_tertiary'))
            .borderRadius(12)
            .margin({ right: 8 })
            .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.96 })
            .onClick(() => {
              this.useBookmark(item);
            })
          }, (item: SavedBookmark) => `${item.id}|${item.title}|${item.homePinned}|${item.pwd}`)
        }
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')
      .margin({ top: 10 })
    }
    .width('100%')
    .padding(14)
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .borderRadius(16)
    .shadow({ radius: 16, color: '#10000000', offsetX: 0, offsetY: 4 })
  }

  @Builder
  bookmarksSection() {
    Column() {
      Row() {
        Text(L10n.t(`收藏夹 · ${this.bookmarks.length}`, `Saved links · ${this.bookmarks.length}`))
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
        Blank()
        Button(this.bookmarksExpanded ? L10n.t('收起', 'Collapse') : L10n.t('展开', 'Expand'))
          .height(30)
          .fontSize(12)
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .onClick(() => {
            this.toggleBookmarksExpanded();
          })
      }
      .width('100%')

      if (this.bookmarksExpanded) {
        ForEach(this.bookmarks, (item: SavedBookmark) => {
          Row() {
            Column() {
              Text(item.title.length > 0 ? item.title : item.link)
                .fontSize(14)
                .fontColor($r('sys.color.font_primary'))
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              Text(item.link)
                .fontSize(11)
                .fontColor($r('sys.color.font_secondary'))
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .margin({ top: 3 })
              if (item.pwd.length > 0) {
                Text(`${L10n.t('提取码', 'Code')}: ${item.pwd}`)
                  .fontSize(11)
                  .fontColor($r('sys.color.font_secondary'))
                  .margin({ top: 2 })
              }
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
            .margin({ right: 6 })
            .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.98 })
            .onClick(() => {
              this.useBookmark(item);
            })

            Button(item.homePinned ? L10n.t('取消', 'Unpin') : L10n.t('快捷', 'Pin'))
              .height(30)
              .fontSize(11)
              .buttonStyle(ButtonStyleMode.NORMAL)
              .onClick(() => {
                this.toggleBookmarkPin(item);
              })
            Button(L10n.t('删除', 'Delete'))
              .height(30)
              .fontSize(11)
              .buttonStyle(ButtonStyleMode.TEXTUAL)
              .fontColor($r('sys.color.warning'))
              .margin({ left: 2 })
              .onClick(() => {
                this.removeBookmarkItem(item.id);
              })
          }
          .width('100%')
          .padding({ top: 10, bottom: 2 })
          .border({
            width: { top: 1 },
            color: $r('sys.color.comp_divider')
          })
        }, (item: SavedBookmark) => `${item.id}|${item.title}|${item.homePinned}|${item.pwd}`)
      }
    }
    .width('100%')
    .padding(14)
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .borderRadius(16)
    .shadow({ radius: 16, color: '#10000000', offsetX: 0, offsetY: 4 })
  }

  @Builder
  historySection() {
    Column() {
      Row() {
        Text(L10n.t(`最近解析 · ${this.history.length}`, `Recent · ${this.history.length}`))
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
        Blank()
        Button(L10n.t('清空', 'Clear'))
          .height(30)
          .fontSize(12)
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .fontColor($r('sys.color.warning'))
          .onClick(() => {
            this.clearAllHistory();
          })
        if (this.history.length > 5) {
          Button(this.historyExpanded ? L10n.t('收起', 'Collapse') : L10n.t('展开', 'Expand'))
            .height(30)
            .fontSize(12)
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .margin({ left: 4 })
            .onClick(() => {
              this.historyExpanded = !this.historyExpanded;
            })
        }
      }
      .width('100%')

      ForEach(this.historyExpanded ? this.history : this.history.slice(0, 5), (item: ResolveHistoryEntry) => {
        Row() {
          Column() {
            Row() {
              Text(item.label)
                .fontSize(11)
                .fontColor($r('sys.color.brand'))
                .padding({ left: 7, right: 7, top: 2, bottom: 2 })
                .backgroundColor($r('sys.color.comp_background_tertiary'))
                .borderRadius(8)
              if (item.pwd.length > 0) {
                Text(`${L10n.t('码', 'Code')}:${item.pwd}`)
                  .fontSize(11)
                  .fontColor($r('sys.color.font_secondary'))
                  .margin({ left: 6 })
              }
              if (item.ts > 0) {
                Text(this.historyTime(item.ts))
                  .fontSize(11)
                  .fontColor($r('sys.color.font_tertiary'))
                  .margin({ left: 6 })
              }
            }
            Text(item.link)
              .fontSize(12)
              .fontColor($r('sys.color.font_primary'))
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .margin({ top: 4 })
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)
          .margin({ right: 6 })
          .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.98 })
          .onClick(() => {
            this.useHistoryEntry(item);
          })

          Button(L10n.t('删除', 'Delete'))
            .height(30)
            .fontSize(11)
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .fontColor($r('sys.color.warning'))
            .onClick(() => {
              this.removeHistoryItem(item.link);
            })
        }
        .width('100%')
        .padding({ top: 10, bottom: 2 })
        .border({
          width: { top: 1 },
          color: $r('sys.color.comp_divider')
        })
      }, (item: ResolveHistoryEntry) => `${item.link}|${item.pwd}|${item.ts}`)
    }
    .width('100%')
    .padding(14)
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .borderRadius(16)
    .shadow({ radius: 16, color: '#10000000', offsetX: 0, offsetY: 4 })
  }

  @Builder
  emptyShowcase() {
    Column() {
      Stack() {
        SymbolGlyph($r('sys.symbol.magnifyingglass'))
          .fontSize(30)
          .fontColor([$r('sys.color.brand')])
      }
      .width(64)
      .height(64)
      .borderRadius(20)
      .backgroundColor($r('sys.color.comp_background_tertiary'))

      Text(L10n.t('粘贴链接，开始解析', 'Paste a link to start'))
        .fontSize(17)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('sys.color.font_primary'))
        .margin({ top: 14 })

      Text(this.emptyHintText())
        .fontSize(13)
        .fontColor($r('sys.color.font_secondary'))
        .lineHeight(20)
        .textAlign(TextAlign.Center)
        .margin({ top: 6 })

      Row() {
        Text(L10n.t('20+ 平台', '20+ providers'))
          .fontSize(11)
          .fontColor($r('sys.color.brand'))
          .padding({ left: 10, right: 10, top: 5, bottom: 5 })
          .backgroundColor($r('sys.color.comp_background_tertiary'))
          .borderRadius(12)
        Text(L10n.t('TurboDL 引擎', 'TurboDL engine'))
          .fontSize(11)
          .fontColor($r('sys.color.brand'))
          .padding({ left: 10, right: 10, top: 5, bottom: 5 })
          .backgroundColor($r('sys.color.comp_background_tertiary'))
          .borderRadius(12)
          .margin({ left: 8 })
        Text(L10n.t('本地优先', 'Local first'))
          .fontSize(11)
          .fontColor($r('sys.color.brand'))
          .padding({ left: 10, right: 10, top: 5, bottom: 5 })
          .backgroundColor($r('sys.color.comp_background_tertiary'))
          .borderRadius(12)
          .margin({ left: 8 })
      }
      .margin({ top: 14 })
    }
    .width('100%')
    .padding({ top: 40, bottom: 40, left: 24, right: 24 })
    .alignItems(HorizontalAlign.Center)
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .borderRadius(20)
    .shadow({ radius: 16, color: '#10000000', offsetX: 0, offsetY: 4 })
  }

  @Builder
  candidateChips() {
    if (this.linkCandidates.length > 1) {
      Column() {
        Row() {
          Text(L10n.t(
            `检测到 ${this.linkCandidates.length} 条链接，点击切换：`,
            `Detected ${this.linkCandidates.length} links; tap to switch:`
          ))
            .layoutWeight(1)
            .fontSize(12)
            .fontColor($r('sys.color.brand'))
          Button(L10n.t('收起', 'Collapse'))
            .height(28)
            .fontSize(12)
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .onClick(() => {
              this.linkCandidates = [];
            })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Scroll() {
          Row() {
            ForEach(this.linkCandidates, (candidate: string, index: number) => {
              Text(this.candidateLabel(candidate, index))
                .fontSize(12)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .fontColor(this.inputText.trim() === candidate
                  ? $r('sys.color.brand')
                  : $r('sys.color.font_primary'))
                .padding({ left: 10, right: 10, top: 6, bottom: 6 })
                .backgroundColor(this.inputText.trim() === candidate
                  ? $r('sys.color.comp_background_tertiary')
                  : $r('sys.color.background_primary'))
                .borderRadius(14)
                .border({
                  width: 1,
                  color: this.inputText.trim() === candidate
                    ? $r('sys.color.brand')
                    : $r('sys.color.comp_divider')
                })
                .margin({ right: 6 })
                .onClick(() => {
                  this.selectCandidate(candidate);
                })
            }, (candidate: string) => candidate)
          }
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .width('100%')
        .margin({ top: 6 })
        .align(Alignment.TopStart)
      }
      .width('100%')
      .margin({ top: 8 })
      .alignItems(HorizontalAlign.Start)
    }
  }

  @Builder
  inputCard() {
    Column() {
      TextArea({
        text: this.inputText,
        placeholder: L10n.t('粘贴网盘分享链接、直链或磁力链接…', 'Paste a share link, direct URL, or magnet link…')
      })
        .height(104)
        .width('100%')
        .backgroundColor($r('sys.color.comp_background_tertiary'))
        .borderRadius(12)
        .border({
          width: 1.5,
          color: this.inputFocused ? $r('sys.color.brand') : Color.Transparent
        })
        .animation({ duration: 180, curve: Curve.EaseOut })
        .onFocus(() => {
          this.inputFocused = true;
        })
        .onBlur(() => {
          this.inputFocused = false;
        })
        .onChange((value: string) => {
          this.inputText = value;
          this.refreshCandidates(value);
        })

      this.candidateChips()

      Row() {
        TextInput({
          text: this.manualPwd,
          placeholder: L10n.t('提取码（可选）', 'Access code (optional)')
        })
          .layoutWeight(1)
          .height(40)
          .backgroundColor($r('sys.color.comp_background_tertiary'))
          .borderRadius(10)
          .onChange((value: string) => {
            this.manualPwd = value;
          })
          .margin({ right: 8 })

        PasteButton({ icon: PasteIconStyle.LINES, text: PasteDescription.PASTE, buttonType: ButtonType.Capsule })
          .height(38)
          .fontSize(13)
          .onClick((event: ClickEvent, result: PasteButtonOnClickResult) => {
            this.onPasteButtonClick(result);
          })

        Button(this.scanning ? L10n.t('扫码中', 'Scanning') : L10n.t('扫码', 'Scan'))
          .height(38)
          .fontSize(13)
          .buttonStyle(ButtonStyleMode.NORMAL)
          .enabled(!this.scanning)
          .margin({ left: 4 })
          .onClick(() => {
            this.scanQrCode();
          })

        Button(L10n.t('清空', 'Clear'))
          .height(38)
          .fontSize(13)
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .margin({ left: 4 })
          .onClick(() => {
            this.clearInput();
          })
      }
      .width('100%')
      .margin({ top: 10 })

      Row() {
        Button(this.isCurrentBookmarked() ? L10n.t('已收藏', 'Saved') : L10n.t('收藏', 'Bookmark'))
          .height(34)
          .fontSize(12)
          .buttonStyle(this.isCurrentBookmarked() ? ButtonStyleMode.EMPHASIZED : ButtonStyleMode.NORMAL)
          .enabled(this.inputText.trim().length > 0)
          .onClick(() => {
            this.toggleBookmarkCurrent();
          })
        Button(L10n.t(`收藏夹 ${this.bookmarks.length}`, `Saved ${this.bookmarks.length}`))
          .height(34)
          .fontSize(12)
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .margin({ left: 6 })
          .onClick(() => {
            this.toggleBookmarksExpanded();
          })
        Button(L10n.t(`历史 ${this.history.length}`, `History ${this.history.length}`))
          .height(34)
          .fontSize(12)
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .margin({ left: 6 })
          .onClick(() => {
            this.toggleHistoryExpanded();
          })
      }
      .width('100%')
      .margin({ top: 6 })
      .justifyContent(FlexAlign.Start)

      Button() {
        Row() {
          if (this.loading) {
            LoadingProgress()
              .width(18)
              .height(18)
              .color($r('sys.color.font_on_primary'))
              .margin({ right: 8 })
          }
          Text(this.loading ? L10n.t('解析中…', 'Resolving…') : L10n.t('开始解析', 'Resolve'))
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.font_on_primary'))
        }
      }
        .width('100%')
        .height(44)
        .margin({ top: 12 })
        .buttonStyle(ButtonStyleMode.EMPHASIZED)
        .enabled(!this.loading)
        .onClick(() => {
          this.resolveNow();
        })
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .borderRadius(16)
    .shadow({ radius: 16, color: '#10000000', offsetX: 0, offsetY: 4 })
  }

  @Builder
  errorCard() {
    Text(this.errorText)
      .width('100%')
      .fontSize(13)
      .fontColor($r('sys.color.warning'))
      .padding(14)
      .backgroundColor($r('sys.color.comp_background_list_card'))
      .borderRadius(14)
  }

  @Builder
  detectionCard() {
    Column() {
      Row() {
        Text(L10n.t('识别结果', 'Detected'))
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
        Blank()
        Text(linkKindLabel(this.detectedKind))
          .fontSize(12)
          .fontColor($r('sys.color.brand'))
          .padding({ left: 10, right: 10, top: 4, bottom: 4 })
          .backgroundColor($r('sys.color.comp_background_tertiary'))
          .borderRadius(10)
      }
      .width('100%')

      Row() {
        if (platformLogo(this.detectedPlatform) !== undefined) {
          Image(platformLogo(this.detectedPlatform))
            .width(18)
            .height(18)
            .objectFit(ImageFit.Contain)
            .margin({ right: 6 })
        }
        Text(platformLabel(this.detectedPlatform))
          .fontSize(13)
          .fontColor($r('sys.color.font_secondary'))
      }
      .margin({ top: 8 })

      if (this.detectedShareId.length > 0) {
        Text(`${L10n.t('分享 ID', 'Share ID')}: ${this.detectedShareId}`)
          .fontSize(13)
          .fontColor($r('sys.color.font_secondary'))
          .margin({ top: 4 })
      }

      if (this.detectedPassword.length > 0) {
        Text(`${L10n.t('提取码', 'Code')}: ${this.detectedPassword}`)
          .fontSize(13)
          .fontColor($r('sys.color.font_secondary'))
          .margin({ top: 4 })
      }

      if (this.note.length > 0) {
        Text(this.note)
          .fontSize(13)
          .fontColor($r('sys.color.font_secondary'))
          .lineHeight(19)
          .margin({ top: 8 })
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(16)
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .borderRadius(16)
    .shadow({ radius: 16, color: '#10000000', offsetX: 0, offsetY: 4 })
  }

  @Builder
  breadcrumb() {
    Row() {
      Button(L10n.t('返回上一级', 'Back'))
        .height(34)
        .fontSize(12)
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .onClick(() => {
          this.backFolder();
        })
      Text(this.pathTitles.join(' / '))
        .layoutWeight(1)
        .fontSize(12)
        .fontColor($r('sys.color.font_secondary'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .margin({ left: 6 })
    }
    .width('100%')
    .padding({ left: 4, right: 4, top: 2, bottom: 2 })
  }

  @Builder
  resultItems() {
    if (this.items.length > 0) {
      ListItem() {
        Column() {
          Row() {
            if (this.selectMode) {
              Text(L10n.t(`已选 ${this.selectedCount()} 项`, `${this.selectedCount()} selected`))
                .layoutWeight(1)
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor($r('sys.color.brand'))
                .padding({ left: 4 })
              Button(this.allSelected() ? L10n.t('取消全选', 'Clear all') : L10n.t('全选', 'Select all'))
                .height(32)
                .fontSize(12)
                .buttonStyle(ButtonStyleMode.NORMAL)
                .enabled(this.filteredItems().length > 0)
                .onClick(() => {
                  this.toggleSelectAll();
                })
              Button(L10n.t('取消', 'Cancel'))
                .height(32)
                .fontSize(12)
                .buttonStyle(ButtonStyleMode.TEXTUAL)
                .margin({ left: 4 })
                .onClick(() => {
                  this.exitSelectMode();
                })
            } else {
              Text(this.resultTitle())
                .layoutWeight(1)
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor($r('sys.color.font_secondary'))
                .padding({ left: 4 })
              Button(L10n.t('多选', 'Select'))
                .height(32)
                .fontSize(12)
                .buttonStyle(ButtonStyleMode.NORMAL)
                .margin({ right: 4 })
                .onClick(() => {
                  this.enterSelectMode(null);
                })
              Button() {
                Row() {
                  SymbolGlyph(this.isCurrentBookmarked() ? $r('sys.symbol.star_fill') : $r('sys.symbol.star'))
                    .fontSize(16)
                    .fontColor([this.isCurrentBookmarked() ? '#FFB020' : $r('sys.color.font_secondary')])
                  Text(this.isCurrentBookmarked() ? L10n.t('已收藏', 'Saved') : L10n.t('收藏分享', 'Bookmark'))
                    .fontSize(12)
                    .fontColor(this.isCurrentBookmarked() ? '#FFB020' : $r('sys.color.font_secondary'))
                    .margin({ left: 4 })
                }
              }
              .height(32)
              .padding({ left: 10, right: 10 })
              .buttonStyle(ButtonStyleMode.TEXTUAL)
              .onClick(() => {
                this.toggleBookmarkCurrent();
              })
            }
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)

          if (!this.selectMode) {
            Row() {
              SymbolGlyph($r('sys.symbol.magnifyingglass'))
              .fontSize(16)
              .fontColor([$r('sys.color.font_tertiary')])
            TextInput({ placeholder: L10n.t('搜索当前目录', 'Search this folder'), text: this.searchText })
              .layoutWeight(1)
              .height(36)
              .fontSize(13)
              .backgroundColor(Color.Transparent)
              .padding({ left: 6, right: 6 })
              .onChange((value: string) => {
                this.searchText = value;
              })
              if (this.searchText.length > 0) {
                Button() {
                  SymbolGlyph($r('sys.symbol.xmark'))
                    .fontSize(14)
                    .fontColor([$r('sys.color.font_secondary')])
                }
                .width(30)
                .height(30)
                .buttonStyle(ButtonStyleMode.TEXTUAL)
                .onClick(() => {
                  this.searchText = '';
                })
              }
            }
            .width('100%')
            .height(38)
            .margin({ top: 6 })
            .padding({ left: 10, right: 4 })
            .backgroundColor($r('sys.color.comp_background_tertiary'))
            .borderRadius(12)
          }
        }
        .width('100%')
      }

      ForEach(this.filteredItems(), (item: ResolvedItem) => {
        ListItem() {
          Row() {
            if (this.selectMode) {
              Checkbox({ name: this.itemKey(item), group: 'resolve' })
                .select(this.isSelected(item))
                .selectedColor($r('sys.color.brand'))
                .onChange((value: boolean) => {
                  this.toggleSelect(item, value);
                })
                .margin({ right: 8 })
            }
            Stack() {
              SymbolGlyph(item.isDir ? $r('sys.symbol.folder') : $r('sys.symbol.doc_text'))
                .fontSize(22)
                .fontColor([item.isDir ? $r('sys.color.brand') : $r('sys.color.font_secondary')])
            }
            .width(42)
            .height(42)
            .borderRadius(12)
            .backgroundColor($r('sys.color.comp_background_tertiary'))
            .margin({ right: 10 })
            Column() {
              Text(item.name.length > 0 ? item.name : L10n.t('未命名', 'Unnamed'))
                .fontSize(15)
                .fontColor($r('sys.color.font_primary'))
                .maxLines(2)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              Row() {
                Row() {
                  if (platformLogo(item.platform) !== undefined) {
                    Image(platformLogo(item.platform))
                      .width(14)
                      .height(14)
                      .objectFit(ImageFit.Contain)
                      .margin({ right: 4 })
                  }
                  Text(platformLabel(item.platform))
                    .fontSize(11)
                    .fontColor($r('sys.color.font_secondary'))
                }
                .padding({ left: 7, right: 8, top: 3, bottom: 3 })
                .backgroundColor($r('sys.color.comp_background_tertiary'))
                .borderRadius(8)
                if (item.size > 0) {
                  Text(formatBytes(item.size))
                    .fontSize(12)
                    .fontColor($r('sys.color.font_secondary'))
                    .margin({ left: 8 })
                }
                if (item.isDir) {
                  Text(L10n.t('文件夹', 'Folder'))
                    .fontSize(12)
                    .fontColor($r('sys.color.font_secondary'))
                    .margin({ left: 8 })
                }
              }
              .margin({ top: 6 })
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)

            if (!this.selectMode) {
              Row() {
                if (!item.isDir && isPreviewable(item.name)) {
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
              Button(L10n.t('转存', 'Save'))
                .height(34)
                .fontSize(12)
                .buttonStyle(ButtonStyleMode.NORMAL)
                .margin({ right: 6 })
                .onClick(() => {
                  this.openSaveToDrive(item);
                })
              if (item.isDir) {
                Button(L10n.t('打开', 'Open'))
                  .height(34)
                  .fontSize(12)
                  .buttonStyle(ButtonStyleMode.NORMAL)
                  .onClick(() => {
                    this.openFolder(item);
                  })
              } else {
                Button(L10n.t('下载', 'Download'))
                  .height(34)
                  .fontSize(12)
                  .buttonStyle(ButtonStyleMode.EMPHASIZED)
                  .onClick(() => {
                    this.openDownloadLink(item);
                  })
              }
              }
            }
          }
          .width('100%')
          .padding(14)
          .backgroundColor($r('sys.color.comp_background_list_card'))
          .borderRadius(16)
          .shadow({ radius: 16, color: '#10000000', offsetX: 0, offsetY: 4 })
          .border({
            width: 1,
            color: this.selectMode && this.isSelected(item)
              ? $r('sys.color.brand')
              : $r('sys.color.comp_background_list_card')
          })
          .animation({ duration: 160, curve: Curve.EaseOut })
          .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.99 })
          .onClick(() => {
            if (this.selectMode) {
              this.toggleSelect(item, !this.isSelected(item));
            }
          })
          .gesture(LongPressGesture({ repeat: false, duration: 400 })
            .onAction(() => {
              if (!this.selectMode) {
                this.enterSelectMode(item);
              }
            }))
          .transition(TransitionEffect.asymmetric(
            TransitionEffect.OPACITY.combine(TransitionEffect.translate({ y: 10 })),
            TransitionEffect.OPACITY
          ))
        }
      }, (item: ResolvedItem) => this.itemKey(item))

      if (this.items.length > 0 && this.filteredItems().length === 0) {
        ListItem() {
          Text(L10n.t('当前目录没有匹配的文件', 'No matching files in this folder'))
            .width('100%')
            .fontSize(13)
            .fontColor($r('sys.color.font_secondary'))
            .textAlign(TextAlign.Center)
            .padding({ top: 24, bottom: 24 })
        }
      }
    }

    if (this.items.length === 0 && this.detectedKind.length === 0) {
      ListItem() {
        this.emptyShowcase()
      }
    }
  }

  @Builder
  wideLeftPane() {
    Scroll() {
      Column() {
        if (this.clipboardSuggestion.length > 0) {
          Column() {
            this.clipboardSuggestionCard()
          }
          .margin({ bottom: 12 })
        }
        this.inputCard()
        if (this.errorText.length > 0) {
          Column() {
            this.errorCard()
          }
          .margin({ top: 12 })
        }
        if (this.pinnedBookmarks().length > 0) {
          Column() {
            this.shortcutSection()
          }
          .margin({ top: 12 })
        }
        if (this.bookmarks.length > 0) {
          Column() {
            this.bookmarksSection()
          }
          .margin({ top: 12 })
        }
        if (this.history.length > 0) {
          Column() {
            this.historySection()
          }
          .margin({ top: 12 })
        }
        if (this.detectedKind.length > 0) {
          Column() {
            this.detectionCard()
          }
          .margin({ top: 12 })
        }
        if (this.pathTitles.length > 0 && !this.selectMode) {
          Column() {
            this.breadcrumb()
          }
          .margin({ top: 10 })
        }
      }
      .width('100%')
      .padding({ left: 16, right: 12, bottom: 24 })
      .alignItems(HorizontalAlign.Start)
    }
    .width(400)
    .height('100%')
    .scrollBar(BarState.Off)
    .align(Alignment.TopStart)
  }

  @Builder
  wideRightPane() {
    Column() {
      if (this.items.length > 0) {
        List({ space: 12 }) {
          this.resultItems()
        }
        .width('100%')
        .height('100%')
        .scrollBar(BarState.Off)
      } else if (this.loading) {
        Column() {
          LoadingProgress()
            .width(40)
            .height(40)
            .color($r('sys.color.brand'))
          Text(L10n.t('正在解析链接…', 'Resolving link...'))
            .fontSize(14)
            .fontColor($r('sys.color.font_secondary'))
            .margin({ top: 12 })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
      } else {
        Column() {
          if (this.detectedKind.length > 0) {
            SymbolGlyph($r('sys.symbol.magnifyingglass'))
              .fontSize(48)
              .fontColor([$r('sys.color.font_tertiary')])
              .margin({ bottom: 12 })
            Text(L10n.t('没有可显示的条目', 'No items to show'))
              .fontSize(14)
              .fontColor($r('sys.color.font_secondary'))
              .textAlign(TextAlign.Center)
          } else {
            this.emptyShowcase()
          }
        }
        .width('100%')
        .height('100%')
        .padding(32)
        .justifyContent(FlexAlign.Center)
      }
    }
    .layoutWeight(1)
    .height('100%')
    .padding({ left: 8, right: 16, bottom: 24 })
  }

  build() {
    Stack() {
      Column() {
        Column() {
          Text(L10n.t('拾云', 'Shiyun'))
            .fontSize(28)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('sys.color.font_primary'))
          Text(L10n.t('粘贴分享链接，解析并下载', 'Paste a share link to resolve and download'))
            .fontSize(14)
            .fontColor($r('sys.color.font_secondary'))
            .margin({ top: 4 })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .padding({ left: 20, right: 20, top: 16, bottom: 8 })

      if (this.isWide) {
        Row() {
          this.wideLeftPane()
          this.wideRightPane()
        }
        .layoutWeight(1)
        .width('100%')
      } else {
        List({ space: 12 }) {
          ListItem() {
            this.inputCard()
          }

          if (this.clipboardSuggestion.length > 0) {
            ListItem() {
              this.clipboardSuggestionCard()
            }
          }

          if (this.errorText.length > 0) {
            ListItem() {
              this.errorCard()
            }
          }

          if (this.pinnedBookmarks().length > 0) {
            ListItem() {
              this.shortcutSection()
            }
          }

          if (this.bookmarks.length > 0) {
            ListItem() {
              this.bookmarksSection()
            }
          }

          if (this.history.length > 0) {
            ListItem() {
              this.historySection()
            }
          }

          if (this.detectedKind.length > 0) {
            ListItem() {
              this.detectionCard()
            }
          }

          if (this.pathTitles.length > 0 && !this.selectMode) {
            ListItem() {
              this.breadcrumb()
            }
          }

          this.resultItems()
        }
        .layoutWeight(1)
        .width('100%')
        .padding({ left: 16, right: 16, bottom: 24 })
        .scrollBar(BarState.Off)
      }

      if (this.selectMode) {
        Row() {
          Button(this.selectedCount() > 0
            ? L10n.t(`下载所选 (${this.selectedCount()})`, `Download selected (${this.selectedCount()})`)
            : L10n.t('下载所选', 'Download selected'))
            .layoutWeight(1)
            .height(42)
            .fontSize(14)
            .buttonStyle(ButtonStyleMode.EMPHASIZED)
            .enabled(this.selectedCount() > 0 && !this.loading && !this.batchWorking)
            .onClick(() => {
              this.batchDownloadSelected();
            })
          Button(L10n.t('取消', 'Cancel'))
            .height(42)
            .fontSize(14)
            .buttonStyle(ButtonStyleMode.NORMAL)
            .margin({ left: 10 })
            .onClick(() => {
              this.exitSelectMode();
            })
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 8, bottom: 12 })
        .backgroundColor($r('sys.color.background_secondary'))
      }
      }
      .width('100%')
      .height('100%')
      .backgroundColor($r('sys.color.background_secondary'))

      if (this.showScanner) {
        QrScannerView({
          lang: this.lang,
          onResult: (value: string): void => {
            this.handleScannedValue(value);
          },
          onCancel: (): void => {
            this.showScanner = false;
          }
        })
          .width('100%')
          .height('100%')
      }

      if (this.showSaveToDrive && this.saveTargetItem !== null) {
        SaveToDriveView({
          lang: this.lang,
          item: this.saveTargetItem as ResolvedItem,
          onDone: (platformName: string, folderTitle: string): void => {
            this.closeSaveToDrive();
            promptAction.showToast({
              message: L10n.t(
                `已转存到 ${platformName} / ${folderTitle}`,
                `Saved to ${platformName} / ${folderTitle}`
              )
            });
          },
          onCancel: (): void => {
            this.closeSaveToDrive();
          }
        })
          .width('100%')
          .height('100%')
      }

      if (this.downloadTarget !== null) {
        DownloadLinkView({
          lang: this.lang,
          item: this.downloadTarget as ResolvedItem,
          onDownload: (name: string): void => {
            this.handleDownloadStart(name);
          },
          onClose: (): void => {
            this.closeDownloadLink();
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
              this.openDownloadLink(target);
            }
          },
          onClose: () => {
            this.previewItem = null;
          }
        })
          .width('100%')
          .height('100%')
      }

      if (this.batchWorking) {
        Stack() {
          Column()
            .width('100%')
            .height('100%')
            .backgroundColor('#80000000')
          Column() {
            LoadingProgress()
              .width(36)
              .height(36)
              .color($r('sys.color.brand'))
            Text(L10n.t('批量处理中', 'Batch processing'))
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('sys.color.font_primary'))
              .margin({ top: 12 })
            Text(this.batchProgressText)
              .fontSize(13)
              .fontColor($r('sys.color.font_secondary'))
              .margin({ top: 6 })
            Button(L10n.t('中断', 'Cancel'))
              .height(38)
              .fontSize(14)
              .buttonStyle(ButtonStyleMode.NORMAL)
              .margin({ top: 16 })
              .onClick(() => {
                if (this.batchRunner !== null) {
                  this.batchRunner.cancel();
                }
              })
          }
          .width('80%')
          .constraintSize({ maxWidth: 320 })
          .padding(20)
          .backgroundColor($r('sys.color.background_primary'))
          .borderRadius(20)
          .shadow({ radius: 30, color: '#33000000', offsetX: 0, offsetY: 8 })
          .onClick(() => {
            // 阻止点击穿透
          })
        }
        .width('100%')
        .height('100%')
        .alignContent(Alignment.Center)
        .onClick(() => {
          // 阻止点击穿透到下层
        })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('sys.color.background_secondary'))
  }
}
