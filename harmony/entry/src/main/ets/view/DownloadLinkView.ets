import { promptAction } from '@kit.ArkUI';
import { inputMethod } from '@kit.IMEKit';
import { pasteboard } from '@kit.BasicServicesKit';
import { AppLog } from '../common/AppLog';
import { backDispatcher, BackListener } from '../common/BackDispatcher';
import {
  exportFileName,
  guessNameFromUrl,
  hasImportantHeaders,
  toAria2Command,
  toCurlCommand
} from '../common/DirectLinkExport';
import { L10n, Lang } from '../common/L10n';
import { coreApi } from '../core/CoreBridge';
import { accountStore } from '../data/AccountStore';
import { LinkPayload, ResolvedItem } from '../model/Models';

/**
 * 下载直链弹窗（对应 Android DownloadLinkDialog）：
 * 显示解析得到的直链与请求头，支持编辑保存文件名、复制裸链 / curl / aria2c 命令，以及按自定义文件名开始下载。
 */
@Component
export struct DownloadLinkView {
  @Prop lang: Lang = 'zh';
  item: ResolvedItem = {
    id: '', name: '', size: 0, isDir: false, url: '', platform: ''
  };
  onDownload: (resolvedName: string) => void = () => {};
  onClose: () => void = () => {};
  @State loading: boolean = true;
  @State errorText: string = '';
  @State url: string = '';
  @State headers: Record<string, string> = {};
  @State fileName: string = '';

  private backListener: BackListener = (): boolean => {
    this.close();
    return true;
  };

  aboutToAppear(): void {
    const initial = this.item.name.trim();
    this.fileName = initial.length > 0 ? initial : guessNameFromUrl(this.item.url);
    backDispatcher.register(this.backListener);
    this.loadLink();
  }

  aboutToDisappear(): void {
    backDispatcher.unregister(this.backListener);
  }

  private close(): void {
    this.hideKeyboard();
    this.onClose();
  }

  private hideKeyboard(): void {
    try {
      inputMethod.getController().stopInputSession().catch(() => {
        // 键盘未弹出时忽略
      });
    } catch (err) {
      // 忽略输入法异常
    }
  }

  private async loadLink(): Promise<void> {
    this.loading = true;
    this.errorText = '';
    try {
      const link: LinkPayload = await coreApi().resolveDownloadLink(this.item, accountStore().cookiesJson());
      this.url = (link.url ?? '').trim();
      this.headers = link.headers ?? {};
      if (this.url.length === 0) {
        throw new Error(L10n.t('解析核心没有返回下载地址', 'The resolver returned no download URL'));
      }
      AppLog.info('resolve', `download link ready platform=${this.item.platform} headers=${Object.keys(this.headers).length}`);
    } catch (err) {
      const error = err as Error;
      this.errorText = error.message.length > 0
        ? error.message
        : L10n.t('获取下载直链失败', 'Failed to resolve direct link');
      AppLog.warn('resolve', `download link failed: ${this.errorText}`);
    } finally {
      this.loading = false;
    }
  }

  private effectiveName(): string {
    const edited = this.fileName.trim();
    if (edited.length > 0) {
      return exportFileName(edited);
    }
    const fallback = this.item.name.trim();
    if (fallback.length > 0) {
      return exportFileName(fallback);
    }
    return exportFileName(guessNameFromUrl(this.url));
  }

  private hintText(): string {
    if (hasImportantHeaders(this.headers)) {
      return L10n.t(
        '下载直链已生成（有效期约 15-30 分钟；外部工具请用 curl/aria2）',
        'Direct link generated (valid for about 15–30 minutes; use curl/aria2 for external tools)'
      );
    }
    return L10n.t(
      '下载直链已生成（有效期约 15-30 分钟）',
      'Direct link generated (valid for about 15–30 minutes)'
    );
  }

  private copyText(text: string, toastMessage: string): void {
    try {
      const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
      pasteboard.getSystemPasteboard().setDataSync(data);
      promptAction.showToast({ message: toastMessage });
    } catch (err) {
      promptAction.showToast({
        message: L10n.t('复制失败，请稍后重试', 'Copy failed, please try again')
      });
    }
  }

  private copyLink(): void {
    if (this.url.length === 0) {
      return;
    }
    this.copyText(this.url, L10n.t('下载链接已复制', 'Download link copied'));
  }

  private copyCurl(): void {
    if (this.url.length === 0) {
      return;
    }
    const command = toCurlCommand(this.url, this.effectiveName(), this.headers);
    const withHeaders = hasImportantHeaders(this.headers);
    this.copyText(command, withHeaders
      ? L10n.t('已复制含请求头的 curl 命令', 'curl command with headers copied')
      : L10n.t('已复制 curl 命令', 'curl command copied'));
  }

  private copyAria2(): void {
    if (this.url.length === 0) {
      return;
    }
    const command = toAria2Command(this.url, this.effectiveName(), this.headers);
    const withHeaders = hasImportantHeaders(this.headers);
    this.copyText(command, withHeaders
      ? L10n.t('已复制含请求头的 aria2 命令', 'aria2c command with headers copied')
      : L10n.t('已复制 aria2 命令', 'aria2c command copied'));
  }

  private startDownload(): void {
    if (this.loading || this.errorText.length > 0 || this.url.length === 0) {
      return;
    }
    const name = this.effectiveName();
    this.hideKeyboard();
    this.onDownload(name);
  }

  @Builder
  headerRow() {
    Row() {
      Text(L10n.t('下载直链', 'Direct link'))
        .layoutWeight(1)
        .fontSize(17)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('sys.color.font_primary'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      Button(L10n.t('关闭', 'Close'))
        .height(32)
        .fontSize(13)
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .onClick(() => {
          this.close();
        })
    }
    .width('100%')
  }

  @Builder
  body() {
    if (this.loading) {
      Row() {
        LoadingProgress()
          .width(20)
          .height(20)
          .color($r('sys.color.brand'))
        Text(L10n.t('正在获取下载直链…', 'Resolving direct link…'))
          .fontSize(13)
          .fontColor($r('sys.color.font_secondary'))
          .margin({ left: 10 })
      }
      .width('100%')
      .padding({ top: 14, bottom: 14 })
      .justifyContent(FlexAlign.Center)
    } else if (this.errorText.length > 0) {
      Column() {
        Text(L10n.t(`获取下载直链失败：${this.errorText}`, `Failed to resolve direct link: ${this.errorText}`))
          .width('100%')
          .fontSize(13)
          .lineHeight(19)
          .fontColor($r('sys.color.warning'))
        Button(L10n.t('重试', 'Retry'))
          .height(32)
          .fontSize(13)
          .buttonStyle(ButtonStyleMode.NORMAL)
          .margin({ top: 10 })
          .alignSelf(ItemAlign.Start)
          .onClick(() => {
            this.loadLink();
          })
      }
      .width('100%')
      .padding({ top: 12, bottom: 4 })
      .alignItems(HorizontalAlign.Start)
    } else {
      Text(this.hintText())
        .width('100%')
        .fontSize(12)
        .lineHeight(18)
        .fontColor($r('sys.color.font_secondary'))
        .margin({ top: 12 })

      Text(this.url)
        .width('100%')
        .fontSize(12)
        .lineHeight(18)
        .fontFamily('monospace')
        .fontColor($r('sys.color.font_primary'))
        .maxLines(4)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .copyOption(CopyOptions.LocalDevice)
        .padding(10)
        .margin({ top: 8 })
        .backgroundColor($r('sys.color.comp_background_tertiary'))
        .borderRadius(10)

      Flex({ wrap: FlexWrap.Wrap }) {
        Button(L10n.t('复制链接', 'Copy link'))
          .height(32)
          .fontSize(13)
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .margin({ right: 4, top: 4 })
          .onClick(() => {
            this.copyLink();
          })
        Button('curl')
          .height(32)
          .fontSize(13)
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .margin({ right: 4, top: 4 })
          .onClick(() => {
            this.copyCurl();
          })
        Button('aria2')
          .height(32)
          .fontSize(13)
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .margin({ top: 4 })
          .onClick(() => {
            this.copyAria2();
          })
      }
      .width('100%')
      .margin({ top: 4 })

      Text(L10n.t(
        '点击「开始下载」将分片多线程下载并保存到应用下载目录',
        'Tap “Start download” to download in multiple chunks into the app downloads folder'
      ))
        .width('100%')
        .fontSize(11)
        .lineHeight(16)
        .fontColor($r('sys.color.font_tertiary'))
        .margin({ top: 8 })
    }
  }

  build() {
    Stack() {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('#80000000')
        .onClick(() => {
          this.close();
        })

      Column() {
        this.headerRow()

        Text(L10n.t('保存文件名（下载前可修改）', 'File name (editable before download)'))
          .width('100%')
          .fontSize(12)
          .fontColor($r('sys.color.font_secondary'))
          .margin({ top: 6 })
        TextInput({ text: this.fileName })
          .height(42)
          .fontSize(14)
          .margin({ top: 6 })
          .backgroundColor($r('sys.color.comp_background_tertiary'))
          .borderRadius(10)
          .enterKeyType(EnterKeyType.Done)
          .onChange((value: string) => {
            this.fileName = value;
          })
          .onSubmit(() => {
            this.hideKeyboard();
          })

        this.body()

        Row() {
          Button(L10n.t('关闭', 'Close'))
            .layoutWeight(1)
            .height(40)
            .fontSize(14)
            .buttonStyle(ButtonStyleMode.NORMAL)
            .onClick(() => {
              this.close();
            })
          Button(L10n.t('开始下载', 'Start download'))
            .layoutWeight(1)
            .height(40)
            .fontSize(14)
            .buttonStyle(ButtonStyleMode.EMPHASIZED)
            .margin({ left: 10 })
            .enabled(!this.loading && this.errorText.length === 0 && this.url.length > 0)
            .onClick(() => {
              this.startDownload();
            })
        }
        .width('100%')
        .margin({ top: 16 })
      }
      .width('88%')
      .constraintSize({ maxWidth: 460 })
      .padding(18)
      .backgroundColor($r('sys.color.background_primary'))
      .borderRadius(24)
      .shadow({ radius: 30, color: '#33000000', offsetX: 0, offsetY: 8 })
    }
    .width('100%')
    .height('100%')
    .alignContent(Alignment.Center)
    .onClick(() => {
      // 阻止点击穿透到外层
    })
  }
}
