import { AppLog } from '../common/AppLog';
import { L10n, Lang } from '../common/L10n';
import { platformLabel, platformLogo } from '../common/Providers';
import { coreApi } from '../core/CoreBridge';
import { ResolvedItem } from '../model/Models';

/** 移动到：浏览目标目录并调用 MoveDriveItems（与 Android「移动到」步骤对齐）。 */
@Component
export struct DriveMoveView {
  @Prop lang: Lang = 'zh';
  platform: string = '';
  cookieValue: string = '';
  items: ResolvedItem[] = [];
  @State folders: ResolvedItem[] = [];
  @State pathTitles: string[] = [];
  @State currentParentId: string = '';
  @State loading: boolean = true;
  @State moving: boolean = false;
  @State errorText: string = '';
  onDone: () => void = () => {};
  onCancel: () => void = () => {};
  private folderHistory: ResolvedItem[][] = [];
  private parentHistory: string[] = [];

  aboutToAppear(): void {
    this.loadFolders('');
  }

  private async loadFolders(parentId: string): Promise<void> {
    this.loading = true;
    this.errorText = '';
    try {
      const all = await coreApi().listDriveDir(this.platform, this.cookieValue, parentId, '');
      this.folders = all.filter((entry: ResolvedItem) => entry.isDir);
    } catch (err) {
      const error = err as Error;
      this.folders = [];
      this.errorText = error.message;
    } finally {
      this.loading = false;
    }
  }

  private enterFolder(folder: ResolvedItem): void {
    if (this.loading || this.moving) {
      return;
    }
    this.folderHistory.push(this.folders.slice());
    this.parentHistory.push(this.currentParentId);
    const titles = this.pathTitles.slice();
    titles.push(folder.name.length > 0 ? folder.name : L10n.t('文件夹', 'Folder'));
    this.pathTitles = titles;
    this.currentParentId = folder.id;
    this.errorText = '';
    this.loadFolders(this.currentParentId);
  }

  private backFolder(): void {
    if (this.pathTitles.length === 0 || this.moving) {
      return;
    }
    const previous = this.folderHistory.pop();
    if (previous !== undefined) {
      this.folders = previous;
    }
    const parent = this.parentHistory.pop();
    this.currentParentId = parent !== undefined ? parent : '';
    const titles = this.pathTitles.slice();
    titles.pop();
    this.pathTitles = titles;
    this.errorText = '';
  }

  private currentTitle(): string {
    if (this.pathTitles.length === 0) {
      return L10n.t('根目录', 'Root');
    }
    return this.pathTitles[this.pathTitles.length - 1];
  }

  private destId(): string {
    if (this.currentParentId.length > 0) {
      return this.currentParentId;
    }
    return '';
  }

  private async confirmMove(): Promise<void> {
    if (this.moving || this.loading || this.items.length === 0) {
      return;
    }
    this.moving = true;
    this.errorText = '';
    try {
      await coreApi().moveDriveItems(this.platform, this.cookieValue, this.items, this.destId());
      AppLog.info('drive', `moved ${this.items.length} item(s) to ${this.destId() || 'root'}`);
      this.onDone();
    } catch (err) {
      const error = err as Error;
      this.errorText = error.message;
      AppLog.warn('drive', `move failed: ${error.message}`);
    } finally {
      this.moving = false;
    }
  }

  private subtitle(): string {
    if (this.items.length === 1) {
      return this.items[0].name;
    }
    return L10n.t(`已选 ${this.items.length} 项`, `${this.items.length} selected`);
  }

  build() {
    Column() {
      Row() {
        Button(L10n.t('取消', 'Cancel'))
          .height(36)
          .fontSize(13)
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .enabled(!this.moving)
          .onClick(() => {
            this.onCancel();
          })
        Column() {
          Text(L10n.t('移动到', 'Move to'))
            .fontSize(17)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.font_primary'))
          Text(this.subtitle())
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

      Row() {
        if (this.pathTitles.length > 0) {
          Button(L10n.t('返回上一级', 'Parent'))
            .height(32)
            .fontSize(12)
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .enabled(!this.loading && !this.moving)
            .onClick(() => {
              this.backFolder();
            })
        }
        Text(this.pathTitles.length === 0 ? L10n.t('根目录', 'Root') : this.pathTitles.join(' / '))
          .layoutWeight(1)
          .fontSize(12)
          .fontColor($r('sys.color.font_secondary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .margin({ left: 6 })
        if (platformLogo(this.platform) !== undefined) {
          Image(platformLogo(this.platform))
            .width(18)
            .height(18)
            .objectFit(ImageFit.Contain)
            .margin({ left: 6 })
        }
        Text(platformLabel(this.platform))
          .fontSize(12)
          .fontColor($r('sys.color.font_secondary'))
          .margin({ left: 4 })
      }
      .width('100%')
      .padding({ left: 12, right: 16, top: 8, bottom: 8 })
      .backgroundColor($r('sys.color.background_secondary'))

      Column() {
        if (this.loading) {
          Column() {
            LoadingProgress()
              .width(32)
              .height(32)
              .color($r('sys.color.brand'))
            Text(L10n.t('正在读取目录…', 'Loading folders...'))
              .fontSize(12)
              .fontColor($r('sys.color.font_secondary'))
              .margin({ top: 8 })
          }
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else if (this.errorText.length > 0) {
          Column() {
            Text(this.errorText)
              .width('100%')
              .fontSize(13)
              .fontColor($r('sys.color.warning'))
              .lineHeight(19)
              .padding(16)
              .backgroundColor($r('sys.color.comp_background_list_card'))
              .borderRadius(16)
          }
          .width('100%')
          .padding({ left: 16, right: 16 })
          .layoutWeight(1)
        } else if (this.folders.length === 0) {
          Column() {
            SymbolGlyph($r('sys.symbol.folder'))
              .fontSize(40)
              .fontColor([$r('sys.color.font_tertiary')])
            Text(L10n.t('当前目录没有子文件夹，可直接移动到此处', 'No subfolders here; you can move to this folder directly'))
              .fontSize(13)
              .fontColor($r('sys.color.font_secondary'))
              .textAlign(TextAlign.Center)
              .lineHeight(19)
              .margin({ top: 10 })
          }
          .width('100%')
          .layoutWeight(1)
          .padding(32)
          .justifyContent(FlexAlign.Center)
        } else {
          List({ space: 8 }) {
            ForEach(this.folders, (folder: ResolvedItem) => {
              ListItem() {
                Row() {
                  SymbolGlyph($r('sys.symbol.folder'))
                    .fontSize(22)
                    .fontColor([$r('sys.color.brand')])
                  Text(folder.name.length > 0 ? folder.name : L10n.t('文件夹', 'Folder'))
                    .layoutWeight(1)
                    .fontSize(14)
                    .fontColor($r('sys.color.font_primary'))
                    .maxLines(2)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .margin({ left: 10 })
                  Text('›')
                    .fontSize(20)
                    .fontColor($r('sys.color.font_tertiary'))
                }
                .width('100%')
                .padding({ left: 14, right: 14, top: 12, bottom: 12 })
                .backgroundColor($r('sys.color.comp_background_list_card'))
                .borderRadius(14)
                .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.98 })
                .onClick(() => {
                  this.enterFolder(folder);
                })
              }
            }, (folder: ResolvedItem) => `${folder.id}|${folder.name}`)
          }
          .width('100%')
          .layoutWeight(1)
          .padding({ left: 16, right: 16, top: 8, bottom: 8 })
          .scrollBar(BarState.Off)
        }
      }
      .layoutWeight(1)
      .width('100%')

      Column() {
        Button() {
          Row() {
            if (this.moving) {
              LoadingProgress()
                .width(18)
                .height(18)
                .color($r('sys.color.font_on_primary'))
                .margin({ right: 8 })
            }
            Text(this.moving
              ? L10n.t('正在移动…', 'Moving...')
              : L10n.t(`移动到此处（${this.currentTitle()}）`, `Move here (${this.currentTitle()})`))
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('sys.color.font_on_primary'))
          }
        }
        .width('100%')
        .height(44)
        .buttonStyle(ButtonStyleMode.EMPHASIZED)
        .enabled(!this.moving && !this.loading)
        .onClick(() => {
          this.confirmMove();
        })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 10, bottom: 14 })
      .backgroundColor($r('sys.color.background_primary'))
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('sys.color.background_secondary'))
  }
}
