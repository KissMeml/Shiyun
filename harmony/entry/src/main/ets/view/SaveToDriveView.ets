import { promptAction } from '@kit.ArkUI';
import { AppLog } from '../common/AppLog';
import { formatBytes } from '../common/Format';
import { L10n, Lang } from '../common/L10n';
import { platformLabel, platformLogo } from '../common/Providers';
import { coreApi } from '../core/CoreBridge';
import { accountStore } from '../data/AccountStore';
import { ResolvedItem } from '../model/Models';

const SAVE_PLATFORMS: string[] = [
  'quark', 'uc', 'xunlei', 'baidu', 'c139', 'pan123', 'pan115', 'guangya'
];

/** 转存到网盘：选择已登录的目标平台与目录，调用 Go 解析核 SaveShareToDrive。 */
@Component
export struct SaveToDriveView {
  @Prop lang: Lang = 'zh';
  item: ResolvedItem = {
    id: '', name: '', size: 0, isDir: false, url: '', platform: ''
  };
  onDone: (platformName: string, folderTitle: string) => void = () => {};
  onCancel: () => void = () => {};
  @State platforms: string[] = [];
  @State selectedPlatform: string = '';
  @State folders: ResolvedItem[] = [];
  @State pathTitles: string[] = [];
  @State currentParentId: string = '';
  @State loading: boolean = false;
  @State saving: boolean = false;
  @State errorText: string = '';
  private folderHistory: ResolvedItem[][] = [];
  private parentHistory: string[] = [];
  private cookieValue: string = '';

  aboutToAppear(): void {
    this.initPlatforms();
  }

  private initPlatforms(): void {
    const signed: string[] = [];
    for (const platform of SAVE_PLATFORMS) {
      const account = accountStore().active(platform);
      if (account !== undefined && account.cookie.length > 0) {
        signed.push(platform);
      }
    }
    this.platforms = signed;
    if (signed.length > 0) {
      this.selectPlatform(signed[0]);
    } else {
      this.errorText = L10n.t(
        '请先在「网盘」页登录支持的网盘（夸克、UC、迅雷、百度、移动云盘、123、115、光鸭）后再转存。',
        'Sign in to a supported drive first (Quark, UC, Xunlei, Baidu, China Mobile, 123, 115, GuangYa).'
      );
    }
  }

  private selectPlatform(platform: string): void {
    this.selectedPlatform = platform;
    const account = accountStore().active(platform);
    this.cookieValue = account !== undefined ? account.cookie : '';
    this.folders = [];
    this.pathTitles = [];
    this.folderHistory = [];
    this.parentHistory = [];
    this.currentParentId = '';
    this.errorText = '';
    if (this.cookieValue.length === 0) {
      this.errorText = L10n.t(
        `请先登录${platformLabel(platform)}账号`,
        `Sign in to ${platformLabel(platform)} first`
      );
      return;
    }
    this.loadFolders('');
  }

  private async loadFolders(parentId: string): Promise<void> {
    this.loading = true;
    try {
      const all = await coreApi().listDriveDir(this.selectedPlatform, this.cookieValue, parentId, '');
      this.folders = all.filter((entry: ResolvedItem) => entry.isDir);
    } catch (err) {
      const error = err as Error;
      this.folders = [];
      this.errorText = error.message;
    } finally {
      this.loading = false;
    }
  }

  private targetDirId(folder: ResolvedItem): string {
    if (this.selectedPlatform === 'baidu' && folder.path !== undefined && folder.path.length > 0) {
      return folder.path;
    }
    return folder.id;
  }

  private enterFolder(folder: ResolvedItem): void {
    this.folderHistory.push(this.folders.slice());
    this.parentHistory.push(this.currentParentId);
    const titles = this.pathTitles.slice();
    titles.push(folder.name.length > 0 ? folder.name : L10n.t('文件夹', 'Folder'));
    this.pathTitles = titles;
    this.currentParentId = this.targetDirId(folder);
    this.errorText = '';
    this.loadFolders(this.currentParentId);
  }

  private backFolder(): void {
    const previous = this.folderHistory.pop();
    if (previous !== undefined) {
      this.folders = previous;
    }
    const parent = this.parentHistory.pop();
    this.currentParentId = parent !== undefined ? parent : '';
    if (this.pathTitles.length > 0) {
      const titles = this.pathTitles.slice();
      titles.pop();
      this.pathTitles = titles;
    }
    this.errorText = '';
  }

  private currentPathTitle(): string {
    if (this.pathTitles.length === 0) {
      return L10n.t('根目录', 'Root');
    }
    return this.pathTitles.join(' / ');
  }

  private async saveToDrive(): Promise<void> {
    if (this.saving || this.loading || this.selectedPlatform.length === 0) {
      return;
    }
    this.saving = true;
    this.errorText = '';
    try {
      await coreApi().saveShareToDrive(
        this.item,
        accountStore().cookiesJson(),
        this.selectedPlatform,
        this.currentParentId
      );
      AppLog.info('drive', `saved ${this.item.name} to ${this.selectedPlatform}/${this.currentParentId || 'root'}`);
      this.onDone(platformLabel(this.selectedPlatform), this.currentPathTitle());
    } catch (err) {
      const error = err as Error;
      this.errorText = error.message;
      AppLog.warn('drive', `save failed: ${error.message}`);
      promptAction.showToast({ message: error.message });
    } finally {
      this.saving = false;
    }
  }

  build() {
    Column() {
      Row() {
        Button(L10n.t('取消', 'Cancel'))
          .height(36)
          .fontSize(13)
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .enabled(!this.saving)
          .onClick(() => {
            this.onCancel();
          })
        Text(L10n.t('转存到网盘', 'Save to Drive'))
          .layoutWeight(1)
          .fontSize(17)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
          .margin({ left: 4 })
      }
      .width('100%')
      .padding({ left: 12, right: 16, top: 10, bottom: 10 })
      .backgroundColor($r('sys.color.background_primary'))

      List({ space: 12 }) {
        ListItem() {
          Column() {
            Row() {
              Column() {
                Text(L10n.t('待转存文件', 'File'))
                  .fontSize(12)
                  .fontColor($r('sys.color.font_secondary'))
                Text(this.item.name.length > 0 ? this.item.name : L10n.t('未命名', 'Unnamed'))
                  .fontSize(15)
                  .fontWeight(FontWeight.Medium)
                  .fontColor($r('sys.color.font_primary'))
                  .margin({ top: 3 })
                  .maxLines(2)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
              if (this.item.size > 0) {
                Text(formatBytes(this.item.size))
                  .fontSize(12)
                  .fontColor($r('sys.color.font_secondary'))
              }
            }
            .width('100%')

            Row() {
              Text(L10n.t('保存到', 'Destination'))
                .fontSize(12)
                .fontColor($r('sys.color.font_secondary'))
              Blank()
              if (platformLogo(this.selectedPlatform) !== undefined) {
                Image(platformLogo(this.selectedPlatform))
                  .width(18)
                  .height(18)
                  .objectFit(ImageFit.Contain)
                  .margin({ right: 5 })
              }
              Text(`${this.selectedPlatform.length > 0
                ? platformLabel(this.selectedPlatform)
                : L10n.t('未选择网盘', 'No drive selected')} / ${this.currentPathTitle()}`)
                .fontSize(13)
                .fontColor($r('sys.color.font_primary'))
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
            }
            .width('100%')
            .margin({ top: 12 })
          }
          .width('100%')
          .padding(14)
          .backgroundColor($r('sys.color.comp_background_list_card'))
          .borderRadius(16)
          .shadow({ radius: 14, color: '#0F000000', offsetX: 0, offsetY: 4 })
        }

        if (this.platforms.length === 0) {
          ListItem() {
            Text(L10n.t(
              '请先在「网盘」页登录支持的网盘（夸克、UC、迅雷、百度、移动云盘、123、115、光鸭）后再转存。',
              'Sign in to a supported drive first (Quark, UC, Xunlei, Baidu, China Mobile, 123, 115, GuangYa).'
            ))
              .width('100%')
              .fontSize(13)
              .fontColor($r('sys.color.warning'))
              .lineHeight(19)
              .padding(16)
              .backgroundColor($r('sys.color.comp_background_list_card'))
              .borderRadius(16)
          }
        } else {
          ListItem() {
            Column() {
              Text(L10n.t('目标网盘', 'Target drive'))
                .fontSize(12)
                .fontColor($r('sys.color.font_secondary'))
                .width('100%')
              Flex({ wrap: FlexWrap.Wrap }) {
                ForEach(this.platforms, (platform: string) => {
                  Row() {
                    if (platformLogo(platform) !== undefined) {
                      Image(platformLogo(platform))
                        .width(20)
                        .height(20)
                        .objectFit(ImageFit.Contain)
                        .margin({ right: 6 })
                    }
                    Text(platformLabel(platform))
                      .fontSize(13)
                      .fontColor(platform === this.selectedPlatform
                        ? $r('sys.color.brand')
                        : $r('sys.color.font_primary'))
                  }
                  .height(36)
                  .padding({ left: 10, right: 12 })
                  .borderRadius(18)
                  .backgroundColor(platform === this.selectedPlatform
                    ? $r('sys.color.comp_background_tertiary')
                    : $r('sys.color.background_primary'))
                  .border({
                    width: 1,
                    color: platform === this.selectedPlatform
                      ? $r('sys.color.brand')
                      : $r('sys.color.comp_divider')
                  })
                  .animation({ duration: 160, curve: Curve.EaseOut })
                  .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.96 })
                  .margin({ right: 8, bottom: 8 })
                  .onClick(() => {
                    if (!this.saving) {
                      this.selectPlatform(platform);
                    }
                  })
                }, (platform: string) => platform)
              }
              .width('100%')
              .margin({ top: 8 })
            }
            .width('100%')
            .padding(14)
            .backgroundColor($r('sys.color.comp_background_list_card'))
            .borderRadius(16)
            .shadow({ radius: 14, color: '#0F000000', offsetX: 0, offsetY: 4 })
          }

          ListItem() {
            Column() {
              Row() {
                Text(L10n.t('选择目标目录', 'Choose folder'))
                  .fontSize(14)
                  .fontWeight(FontWeight.Medium)
                  .fontColor($r('sys.color.font_primary'))
                Blank()
                if (this.pathTitles.length > 0) {
                  Button(L10n.t('返回上一级', 'Parent'))
                    .height(32)
                    .fontSize(12)
                    .buttonStyle(ButtonStyleMode.TEXTUAL)
                    .enabled(!this.loading && !this.saving)
                    .onClick(() => {
                      this.backFolder();
                    })
                }
              }
              .width('100%')

              if (this.errorText.length > 0) {
                Text(this.errorText)
                  .width('100%')
                  .fontSize(13)
                  .fontColor($r('sys.color.warning'))
                  .lineHeight(19)
                  .margin({ top: 8 })
              }

              if (this.loading) {
                Row() {
                  LoadingProgress()
                    .width(22)
                    .height(22)
                    .color($r('sys.color.brand'))
                  Text(L10n.t('正在读取目录…', 'Loading folder...'))
                    .fontSize(13)
                    .fontColor($r('sys.color.font_secondary'))
                    .margin({ left: 8 })
                }
                .width('100%')
                .padding({ top: 18, bottom: 18 })
                .justifyContent(FlexAlign.Center)
              } else if (this.folders.length === 0 && this.errorText.length === 0) {
                Text(L10n.t(
                  '当前目录没有子文件夹，可直接转存到此处。',
                  'No subfolders here; you can save to this folder directly.'
                ))
                  .width('100%')
                  .fontSize(13)
                  .fontColor($r('sys.color.font_secondary'))
                  .padding({ top: 14, bottom: 6 })
              } else {
                ForEach(this.folders, (folder: ResolvedItem) => {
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
                  .padding({ top: 10, bottom: 10 })
                  .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.98 })
                  .onClick(() => {
                    if (!this.loading && !this.saving) {
                      this.enterFolder(folder);
                    }
                  })
                }, (folder: ResolvedItem) => `${folder.id}|${folder.name}`)
              }
            }
            .width('100%')
            .padding(14)
            .backgroundColor($r('sys.color.comp_background_list_card'))
            .borderRadius(16)
            .shadow({ radius: 14, color: '#0F000000', offsetX: 0, offsetY: 4 })
          }
        }
      }
      .layoutWeight(1)
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 12 })
      .scrollBar(BarState.Off)

      Column() {
        Button() {
          Row() {
            if (this.saving) {
              LoadingProgress()
                .width(18)
                .height(18)
                .color($r('sys.color.font_on_primary'))
                .margin({ right: 8 })
            }
            Text(this.saving
              ? L10n.t('正在转存…', 'Saving...')
              : L10n.t('转存到当前目录', 'Save to this folder'))
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('sys.color.font_on_primary'))
          }
        }
        .width('100%')
        .height(44)
        .buttonStyle(ButtonStyleMode.EMPHASIZED)
        .enabled(!this.saving && !this.loading && this.platforms.length > 0)
        .onClick(() => {
          this.saveToDrive();
        })
        Text(L10n.t(
          '转存会写入你当前登录的网盘账号，和 Android 的「转存到网盘」功能一致。',
          'Saving writes into your signed-in drive account, matching Android\'s Save to Drive.'
        ))
          .width('100%')
          .fontSize(11)
          .fontColor($r('sys.color.font_secondary'))
          .margin({ top: 8 })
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
