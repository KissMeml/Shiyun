import { common } from '@kit.AbilityKit';
import { fileIo, picker } from '@kit.CoreFileKit';
import { AppLog } from '../common/AppLog';
import { L10n, Lang } from '../common/L10n';
import { platformLabel } from '../common/Providers';
import { coreApi } from '../core/CoreBridge';
import { ResolvedItem } from '../model/Models';

interface UploadEntry {
  name: string;
  path: string;
  state: string; // pending | uploading | done | failed
  error: string;
}

function baseName(uri: string, fallback: string): string {
  let value = uri;
  try {
    value = decodeURIComponent(uri);
  } catch (err) {
    // 保留原始编码
  }
  const query = value.indexOf('?');
  if (query >= 0) {
    value = value.substring(0, query);
  }
  const slash = value.lastIndexOf('/');
  if (slash >= 0 && slash < value.length - 1) {
    value = value.substring(slash + 1);
  }
  const clean = value.trim();
  return clean.length > 0 ? clean : fallback;
}

/** 上传文件：系统文件选择器多选 → 复制到应用缓存 → 调用 Go 解析核 UploadLocalFile。 */
@Component
export struct DriveUploadView {
  @Prop lang: Lang = 'zh';
  platform: string = '';
  cookieValue: string = '';
  parentId: string = '';
  parentTitle: string = '';
  onUploaded: (count: number) => void = () => {};
  onClose: () => void = () => {};
  @State entries: UploadEntry[] = [];
  @State phase: string = 'idle'; // idle | picking | uploading | done
  @State currentIndex: number = -1;
  @State message: string = '';
  @State errorText: string = '';
  private cancelled: boolean = false;
  private started: boolean = false;

  aboutToAppear(): void {
    this.pickFiles();
  }

  private async pickFiles(): Promise<void> {
    if (this.phase === 'uploading') {
      return;
    }
    this.phase = 'picking';
    this.errorText = '';
    this.message = '';
    try {
      const context = getContext(this) as common.UIAbilityContext;
      const options = new picker.DocumentSelectOptions();
      options.maxSelectNumber = 5;
      const documentPicker = new picker.DocumentViewPicker(context);
      const uris = await documentPicker.select(options);
      if (uris.length === 0) {
        this.phase = 'idle';
        return;
      }
      const copied: UploadEntry[] = [];
      const cacheDir = `${context.cacheDir}/upload`;
      if (!fileIo.accessSync(cacheDir)) {
        fileIo.mkdirSync(cacheDir, true);
      }
      for (let i = 0; i < uris.length; i++) {
        const uri = uris[i];
        const name = baseName(uri, `file-${i + 1}`);
        const localPath = `${cacheDir}/${Date.now()}-${name}`;
        try {
          const src = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
          try {
            fileIo.copyFileSync(src.fd, localPath);
          } finally {
            fileIo.closeSync(src);
          }
          copied.push({ name: name, path: localPath, state: 'pending', error: '' });
        } catch (err) {
          const error = err as Error;
          copied.push({ name: name, path: '', state: 'failed', error: error.message });
        }
      }
      this.entries = copied;
      this.startUpload();
    } catch (err) {
      const error = err as Error;
      this.errorText = L10n.t(`选择文件失败：${error.message}`, `Failed to pick files: ${error.message}`);
      this.phase = 'idle';
    }
  }

  private updateEntry(index: number, state: string, error: string): void {
    const next = this.entries.slice();
    if (index >= 0 && index < next.length) {
      next[index] = { name: next[index].name, path: next[index].path, state: state, error: error };
      this.entries = next;
    }
  }

  private async startUpload(): Promise<void> {
    if (this.phase === 'uploading' || this.started) {
      return;
    }
    this.started = true;
    this.phase = 'uploading';
    this.errorText = '';
    this.message = '';
    let success = 0;
    let failed = 0;
    for (let i = 0; i < this.entries.length; i++) {
      if (this.cancelled) {
        break;
      }
      const entry = this.entries[i];
      if (entry.state === 'failed' || entry.path.length === 0) {
        failed++;
        continue;
      }
      this.currentIndex = i;
      this.updateEntry(i, 'uploading', '');
      try {
        await coreApi().uploadLocalFile(this.platform, this.cookieValue, this.parentId, entry.path);
        success++;
        this.updateEntry(i, 'done', '');
        AppLog.info('drive', `uploaded ${entry.name} to ${this.platform}/${this.parentId || 'root'}`);
      } catch (err) {
        const error = err as Error;
        failed++;
        this.updateEntry(i, 'failed', error.message);
        AppLog.warn('drive', `upload failed name=${entry.name}: ${error.message}`);
      }
      this.cleanupCache(entry.path);
      this.entries[i] = { name: this.entries[i].name, path: '', state: success > 0 && this.entries[i].state === 'done' ? 'done' : this.entries[i].state, error: this.entries[i].error };
    }
    this.phase = 'done';
    this.currentIndex = -1;
    this.message = failed > 0
      ? L10n.t(`上传完成：成功 ${success} 个，失败 ${failed} 个`, `Upload finished: ${success} succeeded, ${failed} failed`)
      : L10n.t(`已上传 ${success} 个文件`, `Uploaded ${success} file(s)`);
    if (success > 0) {
      this.onUploaded(success);
    }
  }

  private cleanupCache(path: string): void {
    if (path.length === 0) {
      return;
    }
    try {
      fileIo.unlinkSync(path);
    } catch (err) {
      // 清理失败不影响结果
    }
  }

  private requestClose(): void {
    if (this.phase === 'uploading') {
      this.cancelled = true;
      this.message = L10n.t('正在取消，当前文件完成后停止…', 'Cancelling after the current file...');
      return;
    }
    for (const entry of this.entries) {
      this.cleanupCache(entry.path);
    }
    this.onClose();
  }

  private progressText(): string {
    if (this.phase === 'uploading') {
      const index = this.currentIndex >= 0 ? this.currentIndex + 1 : 1;
      return L10n.t(`正在上传（${index}/${this.entries.length}）`, `Uploading (${index}/${this.entries.length})`);
    }
    if (this.phase === 'done') {
      return this.message;
    }
    if (this.phase === 'picking') {
      return L10n.t('正在选择文件…', 'Picking files...');
    }
    return L10n.t('选择要上传到当前目录的文件', 'Choose files to upload into the current folder');
  }

  private stateLabel(entry: UploadEntry): string {
    if (entry.state === 'uploading') {
      return L10n.t('上传中…', 'Uploading...');
    }
    if (entry.state === 'done') {
      return L10n.t('已完成', 'Done');
    }
    if (entry.state === 'failed') {
      return entry.error.length > 0 ? entry.error : L10n.t('失败', 'Failed');
    }
    return L10n.t('等待上传', 'Pending');
  }

  build() {
    Column() {
      Row() {
        Button(L10n.t(this.phase === 'uploading' ? '取消' : '关闭', this.phase === 'uploading' ? 'Cancel' : 'Close'))
          .height(36)
          .fontSize(13)
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .onClick(() => {
            this.requestClose();
          })
        Column() {
          Text(L10n.t('上传文件', 'Upload files'))
            .fontSize(17)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.font_primary'))
          Text(`${platformLabel(this.platform)} / ${this.parentTitle.length > 0 ? this.parentTitle : L10n.t('根目录', 'Root')}`)
            .fontSize(11)
            .fontColor($r('sys.color.font_secondary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .margin({ top: 2 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        .margin({ left: 4 })
      }
      .width('100%')
      .padding({ left: 12, right: 16, top: 10, bottom: 10 })
      .backgroundColor($r('sys.color.background_primary'))

      Column() {
        if (this.phase === 'uploading' || this.phase === 'picking') {
          LoadingProgress()
            .width(36)
            .height(36)
            .color($r('sys.color.brand'))
            .margin({ top: 8 })
        } else if (this.entries.length === 0 && this.errorText.length === 0) {
          SymbolGlyph($r('sys.symbol.arrow_up_to_line'))
            .fontSize(44)
            .fontColor([$r('sys.color.brand')])
            .margin({ top: 8 })
        } else if (this.phase === 'done') {
          SymbolGlyph($r('sys.symbol.exclamationmark_circle_fill'))
            .fontSize(40)
            .fontColor([$r('sys.color.confirm')])
            .margin({ top: 8 })
        }
        Text(this.progressText())
          .fontSize(14)
          .fontColor($r('sys.color.font_primary'))
          .textAlign(TextAlign.Center)
          .lineHeight(20)
          .margin({ top: 12, left: 24, right: 24 })

        if (this.errorText.length > 0) {
          Text(this.errorText)
            .fontSize(12)
            .fontColor($r('sys.color.warning'))
            .textAlign(TextAlign.Center)
            .lineHeight(18)
            .margin({ top: 10, left: 24, right: 24 })
        }

        if (this.entries.length > 0) {
          List({ space: 8 }) {
            ForEach(this.entries, (entry: UploadEntry, index: number) => {
              ListItem() {
                Row() {
                  Stack() {
                    if (entry.state === 'uploading') {
                      LoadingProgress()
                        .width(20)
                        .height(20)
                        .color($r('sys.color.brand'))
                    } else {
                      SymbolGlyph(entry.state === 'done' ? $r('sys.symbol.checkmark') : (entry.state === 'failed' ? $r('sys.symbol.exclamationmark_circle') : $r('sys.symbol.doc_text')))
                        .fontSize(20)
                        .fontColor([entry.state === 'done'
                          ? $r('sys.color.confirm')
                          : (entry.state === 'failed' ? $r('sys.color.warning') : $r('sys.color.font_secondary'))])
                    }
                  }
                  .width(36)
                  .height(36)
                  .borderRadius(10)
                  .backgroundColor($r('sys.color.comp_background_tertiary'))
                  Column() {
                    Text(entry.name)
                      .fontSize(14)
                      .fontColor($r('sys.color.font_primary'))
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                    Text(this.stateLabel(entry))
                      .fontSize(11)
                      .fontColor(entry.state === 'failed' ? $r('sys.color.warning') : $r('sys.color.font_secondary'))
                      .maxLines(2)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                      .margin({ top: 2 })
                  }
                  .layoutWeight(1)
                  .alignItems(HorizontalAlign.Start)
                  .margin({ left: 10 })
                }
                .width('100%')
                .padding(12)
                .backgroundColor($r('sys.color.comp_background_list_card'))
                .borderRadius(14)
              }
            }, (entry: UploadEntry, index: number) => `${index}|${entry.name}|${entry.state}|${entry.error}`)
          }
          .width('100%')
          .constraintSize({ maxHeight: 360 })
          .margin({ top: 18 })
          .scrollBar(BarState.Off)
        }
      }
      .layoutWeight(1)
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 12 })
      .justifyContent(FlexAlign.Center)

      if (this.phase !== 'uploading') {
        Column() {
          if (this.phase !== 'picking') {
            Button(L10n.t('选择其他文件', 'Choose other files'))
              .width('100%')
              .height(42)
              .fontSize(14)
              .buttonStyle(ButtonStyleMode.NORMAL)
              .onClick(() => {
                this.started = false;
                this.cancelled = false;
                this.entries = [];
                this.pickFiles();
              })
              .margin({ bottom: 8 })
          }
          Button(L10n.t('完成', 'Done'))
            .width('100%')
            .height(44)
            .fontSize(14)
            .buttonStyle(ButtonStyleMode.EMPHASIZED)
            .onClick(() => {
              this.requestClose();
            })
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 10, bottom: 14 })
        .backgroundColor($r('sys.color.background_primary'))
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('sys.color.background_secondary'))
  }
}
