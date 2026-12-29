import { L10n } from '../common/L10n';

/** Release 正文的一行（已结构化，避免把 markdown 符号原样吐给用户）。 */
export interface ReleaseLine {
  kind: string;
  text: string;
}

const MAX_NOTES_CHARS: number = 6000;

export function clampReleaseNotes(raw: string): string {
  const text = (raw ?? '').trim();
  if (text.length <= MAX_NOTES_CHARS) {
    return text;
  }
  return `${text.substring(0, MAX_NOTES_CHARS)}…`;
}

/** 去掉行内 markdown 记号（`code`、**bold**、[text](url)），保留文字本身。 */
export function inlineCodeToPlain(text: string): string {
  let result = text.split('`').join('').split('**').join('');
  let open = result.indexOf('[');
  while (open >= 0) {
    const close = result.indexOf(']', open + 1);
    if (close < 0) {
      break;
    }
    if (close + 1 < result.length && result.charAt(close + 1) === '(') {
      const urlEnd = result.indexOf(')', close + 2);
      if (urlEnd > 0) {
        result = result.substring(0, open) + result.substring(open + 1, close) + result.substring(urlEnd + 1);
        open = result.indexOf('[', open);
        continue;
      }
    }
    open = result.indexOf('[', open + 1);
  }
  return result;
}

function isNumberedLine(line: string): boolean {
  const trimmed = line.trim();
  if (trimmed.length < 2) {
    return false;
  }
  let i = 0;
  while (i < trimmed.length && trimmed.charAt(i) >= '0' && trimmed.charAt(i) <= '9') {
    i++;
  }
  return i > 0 && i < trimmed.length && trimmed.charAt(i) === '.';
}

export function parseReleaseLines(body: string): ReleaseLine[] {
  const normalized = (body ?? '').replace(/\r\n/g, '\n').replace(/\r/g, '\n');
  const rows = normalized.split('\n');
  const lines: ReleaseLine[] = [];
  for (const raw of rows) {
    const line = raw.trimEnd();
    if (line.trim().length === 0) {
      lines.push({ kind: 'blank', text: '' });
      continue;
    }
    if (line.startsWith('### ')) {
      lines.push({ kind: 'h3', text: inlineCodeToPlain(line.substring(4)) });
    } else if (line.startsWith('## ')) {
      lines.push({ kind: 'h2', text: inlineCodeToPlain(line.substring(3)) });
    } else if (line.startsWith('# ')) {
      lines.push({ kind: 'h1', text: inlineCodeToPlain(line.substring(2)) });
    } else if (line.startsWith('- ') || line.startsWith('* ')) {
      lines.push({ kind: 'bullet', text: inlineCodeToPlain(line.substring(2)) });
    } else if (isNumberedLine(line)) {
      lines.push({ kind: 'number', text: inlineCodeToPlain(line.trim()) });
    } else {
      lines.push({ kind: 'text', text: inlineCodeToPlain(line) });
    }
  }
  // 去掉末尾多余空行
  while (lines.length > 0 && lines[lines.length - 1].kind === 'blank') {
    lines.pop();
  }
  return lines;
}

/** 结构化渲染 GitHub Release 正文：标题 / 列表 / 段落，正文 15vp 行高 24。 */
@Component
export struct ReleaseNotesView {
  @Prop body: string = '';

  @Builder
  lineView(line: ReleaseLine) {
    if (line.kind === 'blank') {
      Row()
        .height(2)
    } else if (line.kind === 'h1') {
      Text(line.text)
        .fontSize(20)
        .lineHeight(28)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('sys.color.font_primary'))
        .width('100%')
    } else if (line.kind === 'h2') {
      Text(line.text)
        .fontSize(17)
        .lineHeight(25)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('sys.color.font_primary'))
        .width('100%')
        .margin({ top: 4 })
    } else if (line.kind === 'h3') {
      Text(line.text)
        .fontSize(15)
        .lineHeight(23)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('sys.color.font_primary'))
        .width('100%')
        .margin({ top: 2 })
    } else if (line.kind === 'bullet') {
      Row() {
        Text('•')
          .fontSize(15)
          .lineHeight(24)
          .fontColor($r('sys.color.brand'))
        Text(line.text)
          .fontSize(15)
          .lineHeight(24)
          .fontColor($r('sys.color.font_primary'))
          .layoutWeight(1)
          .margin({ left: 8 })
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)
    } else {
      Text(line.text)
        .fontSize(15)
        .lineHeight(24)
        .fontColor($r('sys.color.font_primary'))
        .width('100%')
    }
  }

  build() {
    Column() {
      ForEach(parseReleaseLines(this.body), (line: ReleaseLine, index: number) => {
        this.lineView(line)
      }, (line: ReleaseLine, index: number) => `${index}-${line.kind}-${line.text}`)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}

/**
 * 发现新版本弹窗（对齐 Android UpdateDialog）：
 * 头部图标 + 版本号，正文结构化渲染更新说明并限高滚动，
 * 主按钮下载更新包，次按钮打开发布页，底部「稍后 / 忽略本次」。
 */
@Component
export struct UpdateDialogView {
  @Prop version: string = '';
  @Prop currentVersion: string = '';
  @Prop notes: string = '';
  @Prop pageUrl: string = '';
  @Prop hasHap: boolean = false;
  @Prop downloading: boolean = false;
  onDownload: () => void = () => {};
  onOpenPage: () => void = () => {};
  onLater: () => void = () => {};
  onIgnore: () => void = () => {};

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('#66000000')
        .onClick(() => {
          this.onLater();
        })

      Column() {
        Row() {
          Stack() {
            SymbolGlyph($r('sys.symbol.arrow_down_circle'))
              .fontSize(24)
              .fontColor([$r('sys.color.brand')])
          }
          .width(44)
          .height(44)
          .borderRadius(14)
          .backgroundColor($r('sys.color.comp_background_tertiary'))

          Column() {
            Text(L10n.t('发现新版本', 'New version available'))
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('sys.color.font_primary'))
            Row() {
              Text(`v${this.version}`)
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor($r('sys.color.brand'))
              if (this.version.indexOf('-') >= 0) {
                Text(L10n.t('测试版', 'Beta'))
                  .fontSize(10)
                  .fontColor($r('sys.color.brand'))
                  .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                  .backgroundColor($r('sys.color.comp_background_tertiary'))
                  .borderRadius(6)
                  .margin({ left: 6 })
              }
              Text(L10n.t(`当前 v${this.currentVersion}`, `Current v${this.currentVersion}`))
                .fontSize(12)
                .fontColor($r('sys.color.font_secondary'))
                .margin({ left: 8 })
            }
            .alignItems(VerticalAlign.Center)
            .margin({ top: 3 })
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
          .margin({ left: 14 })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Text(L10n.t('更新内容', "What's new"))
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_secondary'))
          .width('100%')
          .margin({ top: 16 })

        Scroll() {
          Column() {
            if (this.notes.trim().length > 0) {
              ReleaseNotesView({ body: this.notes })
            } else {
              Text(L10n.t('暂无更新说明', 'No release notes'))
                .fontSize(15)
                .fontColor($r('sys.color.font_secondary'))
                .width('100%')
            }
          }
          .width('100%')
        }
        .width('100%')
        .constraintSize({ maxHeight: 340 })
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
        .margin({ top: 8 })

        if (this.hasHap) {
          Button() {
            Row() {
              if (this.downloading) {
                LoadingProgress()
                  .width(18)
                  .height(18)
                  .color($r('sys.color.font_on_primary'))
                Text(L10n.t('下载中…', 'Downloading...'))
                  .fontSize(15)
                  .fontWeight(FontWeight.Medium)
                  .fontColor($r('sys.color.font_on_primary'))
                  .margin({ left: 8 })
              } else {
                SymbolGlyph($r('sys.symbol.arrow_down_circle'))
                  .fontSize(18)
                  .fontColor([$r('sys.color.font_on_primary')])
                Text(L10n.t('下载更新', 'Download update'))
                  .fontSize(15)
                  .fontWeight(FontWeight.Medium)
                  .fontColor($r('sys.color.font_on_primary'))
                  .margin({ left: 8 })
              }
            }
          }
          .width('100%')
          .height(48)
          .backgroundColor($r('sys.color.brand'))
          .borderRadius(14)
          .enabled(!this.downloading)
          .margin({ top: 20 })
          .onClick(() => {
            this.onDownload();
          })

          Button(L10n.t('打开发布页', 'Open release page'))
            .width('100%')
            .height(40)
            .fontSize(14)
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .enabled(!this.downloading)
            .margin({ top: 4 })
            .onClick(() => {
              this.onOpenPage();
            })
        } else {
          Text(L10n.t(
            '该版本暂未提供鸿蒙 HAP 安装包，可前往发布页查看。',
            'This release does not include a HarmonyOS HAP package yet; open the release page for details.'
          ))
            .fontSize(12)
            .fontColor($r('sys.color.font_secondary'))
            .lineHeight(18)
            .width('100%')
            .margin({ top: 14 })
          Button() {
            Row() {
              SymbolGlyph($r('sys.symbol.doc_text'))
                .fontSize(18)
                .fontColor([$r('sys.color.font_on_primary')])
              Text(L10n.t('打开发布页', 'Open release page'))
                .fontSize(15)
                .fontWeight(FontWeight.Medium)
                .fontColor($r('sys.color.font_on_primary'))
                .margin({ left: 8 })
            }
          }
          .width('100%')
          .height(48)
          .backgroundColor($r('sys.color.brand'))
          .borderRadius(14)
          .margin({ top: 12 })
          .onClick(() => {
            this.onOpenPage();
          })
        }

        Row() {
          Button(L10n.t('稍后', 'Later'))
            .layoutWeight(1)
            .height(40)
            .fontSize(14)
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .enabled(!this.downloading)
            .onClick(() => {
              this.onLater();
            })
          Button(L10n.t('忽略本次', 'Ignore this version'))
            .layoutWeight(1)
            .height(40)
            .fontSize(14)
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .enabled(!this.downloading)
            .onClick(() => {
              this.onIgnore();
            })
        }
        .width('100%')
        .margin({ top: 8 })
      }
      .width('100%')
      .constraintSize({ maxWidth: 440 })
      .padding(22)
      .backgroundColor($r('sys.color.comp_background_list_card'))
      .borderRadius(28)
      .shadow({ radius: 36, color: '#33000000', offsetX: 0, offsetY: 12 })
      .margin({ left: 20, right: 20 })
      .onClick(() => {
        // 阻止点击卡片冒泡到遮罩
      })
    }
    .width('100%')
    .height('100%')
  }
}
