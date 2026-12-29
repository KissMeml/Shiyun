import { abilityAccessCtrl, bundleManager, common } from '@kit.AbilityKit';
import { notificationManager } from '@kit.NotificationKit';
import { promptAction } from '@kit.ArkUI';
import { L10n } from '../common/L10n';
import { CURRENT_VERSION } from '../service/UpdateChecker';

const GITHUB_REPO: string = 'https://github.com/KissMeml/Shiyun';
const GITHUB_REPO_DISPLAY: string = 'github.com/KissMeml/Shiyun';
const PAGE_COUNT: number = 6;
const PAGE_TERMS: number = 4;
const PAGE_PERMISSION: number = 5;
const PLATFORM_CHIPS: string[] = [
  '夸克网盘', '百度网盘', '123 云盘', '迅雷云盘',
  '蓝奏云', '115 网盘', '天翼云盘', '中国移动 139',
  'UC 网盘', '小飞机网盘', 'PikPak', 'GitHub 直链'
];

/** 权限卡片：独立 @Component 以便 @Prop granted 变化时实时刷新「已授权」状态。 */
@Component
struct PermissionCard {
  @Prop icon: Resource = $r('sys.symbol.camera');
  @Prop title: string = '';
  @Prop desc: string = '';
  @Prop granted: boolean = false;
  @Prop grantedText: string = '';
  @Prop actionText: string = '';
  onAction: () => void = () => {};

  build() {
    Column() {
      Row() {
        SymbolGlyph(this.icon)
          .fontSize(18)
          .fontColor([$r('sys.color.brand')])
        Text(this.title)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
          .margin({ left: 8 })
        Blank()
        if (this.granted) {
          SymbolGlyph($r('sys.symbol.checkmark_circle'))
            .fontSize(15)
            .fontColor([$r('sys.color.brand')])
          Text(this.grantedText)
            .fontSize(12)
            .fontColor($r('sys.color.brand'))
            .margin({ left: 4 })
        }
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Text(this.desc)
        .fontSize(12)
        .lineHeight(20)
        .fontColor($r('sys.color.font_secondary'))
        .width('100%')
        .margin({ top: 8 })

      if (!this.granted && this.actionText.length > 0) {
        Button(this.actionText)
          .height(36)
          .fontSize(13)
          .buttonStyle(ButtonStyleMode.NORMAL)
          .margin({ top: 10 })
          .onClick(() => {
            this.onAction();
          })
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(16)
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .borderRadius(16)
  }
}

/**
 * 首次启动引导页（6 页，对齐 Android OnboardingScreen）：
 * 1 品牌欢迎与能力速览 → 2 多网盘聚合解析 → 3 TurboDL 引擎 → 4 安全本地与生态
 * → 5 用户协议/免责声明/开源协议 → 6 系统权限准备（全部可跳过，文件访问无需额外授权）。
 */
@Component
export struct OnboardingView {
  onFinish: () => void = () => {};
  @State page: number = 0;
  @State cameraGranted: boolean = false;
  @State notificationGranted: boolean = false;
  private swiperController: SwiperController = new SwiperController();

  aboutToAppear(): void {
    this.refreshPermissions();
  }

  private refreshPermissions(): void {
    try {
      const info = bundleManager.getBundleInfoForSelfSync(bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_APPLICATION);
      const tokenId = info.appInfo.accessTokenId;
      const status = abilityAccessCtrl.createAtManager().checkAccessTokenSync(tokenId, 'ohos.permission.CAMERA');
      this.cameraGranted = status === abilityAccessCtrl.GrantStatus.PERMISSION_GRANTED;
    } catch (err) {
      this.cameraGranted = false;
    }
    try {
      this.notificationGranted = notificationManager.isNotificationEnabledSync();
    } catch (err) {
      this.notificationGranted = false;
    }
  }

  private async requestCamera(): Promise<void> {
    try {
      const context = getContext(this) as common.UIAbilityContext;
      const atManager = abilityAccessCtrl.createAtManager();
      const result = await atManager.requestPermissionsFromUser(context, ['ohos.permission.CAMERA']);
      const granted = result.authResults.length > 0 && result.authResults[0] === 0;
      // 以系统查询结果为准刷新授权状态，避免回调结果字段异常导致 UI 不更新
      this.refreshPermissions();
      if (!granted && !this.cameraGranted) {
        promptAction.showToast({
          message: L10n.t('未授权相机，可稍后在扫码或系统设置中开启', 'Camera not granted; you can enable it later when scanning')
        });
      }
    } catch (err) {
      promptAction.showToast({
        message: L10n.t('无法请求相机权限，请在系统设置中开启', 'Cannot request camera permission; enable it in system settings')
      });
    }
  }

  private async requestNotification(): Promise<void> {
    try {
      const context = getContext(this) as common.UIAbilityContext;
      await notificationManager.requestEnableNotification(context);
      this.refreshPermissions();
      if (!this.notificationGranted) {
        promptAction.showToast({
          message: L10n.t('通知未开启，可稍后在系统设置中开启', 'Notifications are off; you can enable them later in system settings')
        });
      }
    } catch (err) {
      this.refreshPermissions();
      promptAction.showToast({
        message: L10n.t('通知未开启，可稍后在系统设置中开启', 'Notifications are off; you can enable them later in system settings')
      });
    }
  }

  private openGithub(): void {
    try {
      const context = getContext(this) as common.UIAbilityContext;
      context.openLink(GITHUB_REPO).catch((err: Error) => {
        promptAction.showToast({ message: err.message });
      });
    } catch (err) {
      const error = err as Error;
      promptAction.showToast({ message: error.message });
    }
  }

  private goPage(target: number): void {
    if (target < 0 || target >= PAGE_COUNT) {
      return;
    }
    this.page = target;
    this.swiperController.changeIndex(target, true);
    if (target === PAGE_PERMISSION) {
      this.refreshPermissions();
    }
  }

  private next(): void {
    if (this.page >= PAGE_COUNT - 1) {
      this.onFinish();
      return;
    }
    this.goPage(this.page + 1);
  }

  // ==================== 通用小组件 ====================

  @Builder
  featureHeader(icon: Resource, badge: string) {
    Column() {
      Stack() {
        SymbolGlyph(icon)
          .fontSize(28)
          .fontColor([$r('sys.color.brand')])
      }
      .width(56)
      .height(56)
      .borderRadius(16)
      .backgroundColor($r('sys.color.comp_background_tertiary'))

      Text(badge)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('sys.color.brand'))
        .margin({ top: 10 })
    }
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  bulletRow(icon: Resource, title: string, desc: string) {
    Row() {
      Stack() {
        SymbolGlyph(icon)
          .fontSize(18)
          .fontColor([$r('sys.color.brand')])
      }
      .width(36)
      .height(36)
      .borderRadius(10)
      .backgroundColor($r('sys.color.comp_background_tertiary'))

      Column() {
        Text(title)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
        Text(desc)
          .fontSize(12)
          .lineHeight(18)
          .fontColor($r('sys.color.font_secondary'))
          .margin({ top: 2 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .margin({ left: 12 })
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
  }

  @Builder
  factChip(label: string) {
    Text(label)
      .fontSize(13)
      .fontColor($r('sys.color.font_secondary'))
      .padding({ left: 13, right: 13, top: 6, bottom: 6 })
      .backgroundColor($r('sys.color.comp_background_tertiary'))
      .borderRadius(16)
  }

  @Builder
  miniMetric(title: string, sub: string) {
    Column() {
      Text(title)
        .fontSize(13)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('sys.color.font_primary'))
      Text(sub)
        .fontSize(11)
        .fontColor($r('sys.color.font_secondary'))
        .margin({ top: 2 })
    }
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  dividerLine() {
    Row()
      .width('100%')
      .height(1)
      .backgroundColor($r('sys.color.comp_divider'))
      .margin({ top: 12, bottom: 12 })
  }

  // ==================== 第 1 页：品牌欢迎与能力速览 ====================

  @Builder
  welcomePage() {
    Scroll() {
      Column() {
        Image($r('app.media.app_icon'))
          .width(96)
          .height(96)
          .borderRadius(26)
          .clip(true)

        Text(L10n.t('欢迎使用拾云', 'Welcome to Shiyun'))
          .fontSize(26)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('sys.color.font_primary'))
          .margin({ top: 20 })
        Text(L10n.t(
          `Shiyun · v${CURRENT_VERSION} · 开源免费无广告`,
          `Shiyun · v${CURRENT_VERSION} · Open source, free, no ads`
        ))
          .fontSize(14)
          .fontColor($r('sys.color.font_secondary'))
          .margin({ top: 6 })

        Row({ space: 8 }) {
          this.factChip(L10n.t('20+ 平台', '20+ services'))
          this.factChip('TurboDL ' + L10n.t('内核', 'engine'))
          this.factChip(L10n.t('本地直连', 'Direct connection'))
        }
        .margin({ top: 16 })

        Column() {
          this.bulletRow(
            $r('sys.symbol.folder'),
            L10n.t('20+ 网盘与多平台解析', '20+ cloud drives and multi-platform parsing'),
            L10n.t(
              '夸克、UC、百度、115、123、139、迅雷、阿里云、天翼等 20+ 网盘，以及视频/社交链接与 GitHub',
              'Quark, UC, Baidu, 115, 123, 139, Xunlei, Aliyun, Tianyi and more, plus video/social links and GitHub'
            )
          )
          this.dividerLine()
          this.bulletRow(
            $r('sys.symbol.arrow_down_circle'),
            L10n.t('TurboDL 原生引擎', 'TurboDL native engine'),
            L10n.t(
              '动态分片、慢连接接管与局部修复，支持最大同时任务数、限速与失败重试',
              'Dynamic segmentation, slow-connection takeover and partial repair, with concurrency, speed limit and retries'
            )
          )
          this.dividerLine()
          this.bulletRow(
            $r('sys.symbol.eye'),
            L10n.t('转存、收藏与应用内预览', 'Save, bookmark and in-app preview'),
            L10n.t(
              '文件可转存到 8 大网盘，支持收藏链接与提取码，应用内预览视频/图片/音频/文本',
              'Save files to 8 major drives, bookmark links and codes, preview video/image/audio/text in-app'
            )
          )
          this.dividerLine()
          this.bulletRow(
            $r('sys.symbol.lock'),
            L10n.t('零中转本地加密存储', 'No relay, encrypted local storage'),
            L10n.t(
              '账号凭证与直链仅保留在你的设备本地，支持口令加密备份与恢复',
              'Credentials and direct links stay on your device; password-encrypted backup and restore included'
            )
          )
        }
        .width('100%')
        .padding(16)
        .backgroundColor($r('sys.color.comp_background_list_card'))
        .borderRadius(20)
        .margin({ top: 22 })

        Row() {
          Stack() {
            SymbolGlyph($r('sys.symbol.doc_text'))
              .fontSize(19)
              .fontColor([$r('sys.color.brand')])
          }
          .width(38)
          .height(38)
          .borderRadius(19)
          .backgroundColor($r('sys.color.comp_background_tertiary'))

          Column() {
            Text(L10n.t('开源仓库 · 欢迎点亮 Star', 'Open-source repo · Star us on GitHub'))
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('sys.color.font_primary'))
            Text(GITHUB_REPO_DISPLAY)
              .fontSize(12)
              .fontColor($r('sys.color.font_secondary'))
              .margin({ top: 2 })
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
          .margin({ left: 12 })

          SymbolGlyph($r('sys.symbol.chevron_right'))
            .fontSize(18)
            .fontColor([$r('sys.color.font_tertiary')])
        }
        .width('100%')
        .padding(14)
        .backgroundColor($r('sys.color.comp_background_list_card'))
        .borderRadius(16)
        .margin({ top: 14 })
        .onClick(() => {
          this.openGithub();
        })
      }
      .width('100%')
      .padding({ left: 24, right: 24, top: 8, bottom: 16 })
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
    .align(Alignment.Center)
    .scrollBar(BarState.Off)
  }

  // ==================== 第 2 页：多网盘聚合解析 ====================

  @Builder
  drivesPage() {
    Scroll() {
      Column() {
        this.featureHeader($r('sys.symbol.cloud'), L10n.t('多网盘聚合解析', 'Multi-drive parsing'))
        Column() {
          Row() {
            SymbolGlyph($r('sys.symbol.doc_text'))
              .fontSize(20)
              .fontColor([$r('sys.color.brand')])
            Column() {
              Text('pan.quark.cn/s/2ded71cb99e0')
                .fontSize(13)
                .fontWeight(FontWeight.Medium)
                .fontColor($r('sys.color.font_primary'))
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              Text(L10n.t('已自动提取平台「夸克网盘」与提取码 qb4u', 'Detected Quark Drive with code qb4u'))
                .fontSize(11)
                .fontColor($r('sys.color.brand'))
                .margin({ top: 2 })
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
            .margin({ left: 10 })
            SymbolGlyph($r('sys.symbol.checkmark_circle'))
              .fontSize(18)
              .fontColor([$r('sys.color.brand')])
          }
          .width('100%')
          .padding({ left: 14, right: 14, top: 12, bottom: 12 })
          .backgroundColor($r('sys.color.background_secondary'))
          .borderRadius(14)
          .alignItems(VerticalAlign.Center)

          Text(L10n.t('已内置 20+ 主流网盘与直链解析', 'Built-in parsing for 20+ major drives and direct links'))
            .fontSize(12)
            .fontColor($r('sys.color.font_secondary'))
            .width('100%')
            .margin({ top: 14 })

          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(PLATFORM_CHIPS, (name: string) => {
              Text(L10n.t(name, name))
                .fontSize(12)
                .fontColor($r('sys.color.font_primary'))
                .padding({ left: 10, right: 10, top: 6, bottom: 6 })
                .backgroundColor($r('sys.color.comp_background_tertiary'))
                .borderRadius(10)
                .margin({ right: 8, bottom: 8 })
            }, (name: string) => name)
          }
          .width('100%')
          .margin({ top: 8 })

          Row()
            .width('100%')
            .height(1)
            .backgroundColor($r('sys.color.comp_divider'))
            .margin({ top: 4, bottom: 12 })

          Row() {
            this.miniMetric(L10n.t('多账号切换', 'Multi-account'), L10n.t('同盘随时切号', 'Switch anytime'))
            this.miniMetric(L10n.t('目录浏览', 'Folder browse'), L10n.t('批量勾选下载', 'Batch download'))
            this.miniMetric(L10n.t('智能容错', 'Smart fallback'), L10n.t('过期自动换链', 'Auto refresh links'))
          }
          .width('100%')
          .justifyContent(FlexAlign.SpaceBetween)
        }
        .width('100%')
        .padding(18)
        .backgroundColor($r('sys.color.comp_background_list_card'))
        .borderRadius(22)
        .margin({ top: 18 })

        Text(L10n.t('复制链接，直接开始下', 'Paste a link and download'))
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('sys.color.font_primary'))
          .textAlign(TextAlign.Center)
          .margin({ top: 26 })
        Text(L10n.t(
          '不用反复安装十几个网盘客户端。复制分享链接或整段口令后打开拾云，自动识别网盘与提取码，支持逐级目录浏览与多账号自由切换。',
          'No need to install a dozen drive apps. Copy a share link or share text and open Shiyun: it detects the drive and access code, supports folder browsing and free account switching.'
        ))
          .fontSize(14)
          .lineHeight(22)
          .fontColor($r('sys.color.font_secondary'))
          .textAlign(TextAlign.Center)
          .margin({ top: 10 })
      }
      .width('100%')
      .padding({ left: 24, right: 24, top: 10, bottom: 16 })
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
    .align(Alignment.Center)
    .scrollBar(BarState.Off)
  }

  // ==================== 第 3 页：TurboDL 引擎 ====================

  @Builder
  enginePage() {
    Scroll() {
      Column() {
        this.featureHeader($r('sys.symbol.bolt'), L10n.t('TurboDL 引擎', 'TurboDL engine'))
        Column() {
          Column() {
            Row() {
              Stack() {
                SymbolGlyph($r('sys.symbol.arrow_down_circle'))
                  .fontSize(20)
                  .fontColor([$r('sys.color.brand')])
              }
              .width(36)
              .height(36)
              .borderRadius(10)
              .backgroundColor($r('sys.color.comp_background_tertiary'))

              Column() {
                Row() {
                  Text('4K_纪录片素材归档.zip')
                    .fontSize(13)
                    .fontWeight(FontWeight.Medium)
                    .fontColor($r('sys.color.font_primary'))
                    .layoutWeight(1)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                  Text('60.4 MB/s')
                    .fontSize(14)
                    .fontWeight(FontWeight.Bold)
                    .fontColor($r('sys.color.brand'))
                    .margin({ left: 8 })
                }
                .width('100%')

                Text(L10n.t('2.96 GB / 4.00 GB · 32 线程 · 剩余 17 秒', '2.96 GB / 4.00 GB · 32 threads · 17s left'))
                  .fontSize(11)
                  .fontColor($r('sys.color.font_secondary'))
                  .width('100%')
                  .margin({ top: 2 })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              .margin({ left: 10 })
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)

            Stack({ alignContent: Alignment.Start }) {
              Row()
                .width('100%')
                .height(8)
                .borderRadius(4)
                .backgroundColor($r('sys.color.comp_divider'))
              Row()
                .width('74%')
                .height(8)
                .borderRadius(4)
                .backgroundColor($r('sys.color.brand'))
            }
            .width('100%')
            .margin({ top: 12 })
          }
          .width('100%')
          .padding(14)
          .backgroundColor($r('sys.color.background_secondary'))
          .borderRadius(16)
          .margin({ bottom: 14 })

          this.bulletRow(
            $r('sys.symbol.bolt'),
            L10n.t('动态分片与慢连接接管', 'Dynamic chunks & slow-link takeover'),
            L10n.t('自动发现拖尾慢线程并由空闲连接接管，尾部下载提速最高 3.7 倍', 'Detects slow tail threads and hands off to idle connections for up to 3.7x faster tail')
          )
          this.dividerLine()
          this.bulletRow(
            $r('sys.symbol.checkmark_circle'),
            L10n.t('SHA-256 局部坏块修复', 'SHA-256 local block repair'),
            L10n.t('大文件偶发损坏无需整包重下，仅补下受损区块即可完整恢复', 'Repairs damaged blocks of large files without re-downloading everything')
          )
          this.dividerLine()
          this.bulletRow(
            $r('sys.symbol.gearshape'),
            L10n.t('全协议统一内核', 'Unified protocol kernel'),
            L10n.t('原生支持 HTTP/1.1·2·3、HLS/DASH 媒体流、FTP/SFTP 与 BT 磁力', 'Supports HTTP/1.1·2·3, HLS/DASH, FTP/SFTP and BT magnet links')
          )
        }
        .width('100%')
        .padding(18)
        .backgroundColor($r('sys.color.comp_background_list_card'))
        .borderRadius(22)
        .margin({ top: 18 })

        Text(L10n.t('TurboDL 引擎，满速不卡尾', 'TurboDL: full speed, no slow tail'))
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('sys.color.font_primary'))
          .textAlign(TextAlign.Center)
          .margin({ top: 26 })
        Text(L10n.t(
          '鸿蒙端通过 Go 桥接同一套自研 TurboDL 下载内核，分片定位直写目标文件、免去漫长合并等待，并支持并发、限速与失败重试。',
          'HarmonyOS bridges to the same in-house TurboDL engine through Go, writing chunks directly to the target file without a long merge step, with concurrency, speed limit and retries.'
        ))
          .fontSize(14)
          .lineHeight(22)
          .fontColor($r('sys.color.font_secondary'))
          .textAlign(TextAlign.Center)
          .margin({ top: 10 })
      }
      .width('100%')
      .padding({ left: 24, right: 24, top: 10, bottom: 16 })
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
    .align(Alignment.Center)
    .scrollBar(BarState.Off)
  }

  // ==================== 第 4 页：安全本地与开放生态 ====================

  @Builder
  ecosystemPage() {
    Scroll() {
      Column() {
        this.featureHeader($r('sys.symbol.lock'), L10n.t('安全本地与开放生态', 'Local security & open ecosystem'))
        Column() {
          this.bulletRow(
            $r('sys.symbol.lock'),
            L10n.t('本机加密存储', 'Encrypted local storage'),
            L10n.t(
              '网盘凭证由系统资产存储（AssetStoreKit）加密保护；账号与下载直链均在设备本地访问目标网盘，不经过拾云中转服务器。',
              'Drive credentials are protected by the system AssetStoreKit; accounts and direct links access the target drive locally, with no Shiyun relay server.'
            )
          )
          this.dividerLine()
          this.bulletRow(
            $r('sys.symbol.key'),
            L10n.t('口令加密备份与恢复', 'Password-encrypted backup & restore'),
            L10n.t(
              '支持 PBKDF2 + AES-256-GCM 导出 / 导入加密备份，账号、下载设置、收藏与历史一键迁移。',
              'Export/import encrypted backups with PBKDF2 + AES-256-GCM to migrate accounts, download settings, bookmarks and history.'
            )
          )
          this.dividerLine()
          this.bulletRow(
            $r('sys.symbol.cloud'),
            L10n.t('网页登录与多账号切换', 'Web sign-in & multi-account'),
            L10n.t(
              '各平台对齐桌面版网页登录，同平台多账号共存并可随时切换默认账号。',
              'Desktop web sign-in per platform; multiple accounts per drive with instant default switching.'
            )
          )
          this.dividerLine()
          this.bulletRow(
            $r('sys.symbol.star'),
            L10n.t('完全开源', 'Fully open source'),
            L10n.t(
              `基于 GNU AGPL-3.0 协议开源，源码公开于 ${GITHUB_REPO_DISPLAY}，欢迎参与改进。`,
              `Open source under GNU AGPL-3.0 at ${GITHUB_REPO_DISPLAY}; contributions welcome.`
            )
          )
          this.dividerLine()
          Row() {
            this.miniMetric(L10n.t('本地直连', 'Direct'), L10n.t('不经中转', 'No relay'))
            this.miniMetric(L10n.t('加密备份', 'Encrypted'), L10n.t('本地可恢复', 'Restorable'))
            this.miniMetric(L10n.t('完全开源', 'Open source'), 'AGPL-3.0')
          }
          .width('100%')
          .justifyContent(FlexAlign.SpaceBetween)
        }
        .width('100%')
        .padding(18)
        .backgroundColor($r('sys.color.comp_background_list_card'))
        .borderRadius(22)
        .margin({ top: 18 })

        Text(L10n.t('安全全在本地，玩法任你扩展', 'Security stays local'))
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('sys.color.font_primary'))
          .textAlign(TextAlign.Center)
          .margin({ top: 26 })
        Text(L10n.t(
          '拾云不设任何文件中转服务器，账号与下载直链均由本机直接访问目标网盘；配合本地加密存储与加密备份，换机升级都省心。',
          'Shiyun runs no file relay server: accounts and direct links connect to the target drive from this device. With encrypted storage and backups, upgrading is painless.'
        ))
          .fontSize(14)
          .lineHeight(22)
          .fontColor($r('sys.color.font_secondary'))
          .textAlign(TextAlign.Center)
          .margin({ top: 10 })
      }
      .width('100%')
      .padding({ left: 24, right: 24, top: 10, bottom: 16 })
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
    .align(Alignment.Center)
    .scrollBar(BarState.Off)
  }

  // ==================== 第 5 页：协议与声明 ====================

  @Builder
  termsCard(icon: Resource, title: string, paragraphs: string[]) {
    Column() {
      Row() {
        SymbolGlyph(icon)
          .fontSize(18)
          .fontColor([$r('sys.color.brand')])
        Text(title)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
          .margin({ left: 8 })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      ForEach(paragraphs, (p: string) => {
        Text(p)
          .fontSize(12)
          .lineHeight(20)
          .fontColor($r('sys.color.font_secondary'))
          .width('100%')
          .margin({ top: 8 })
      }, (p: string) => p)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(16)
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .borderRadius(16)
  }

  @Builder
  termsPage() {
    Scroll() {
      Column() {
        Text(L10n.t('使用前请阅读', 'Please read before use'))
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('sys.color.font_primary'))
          .width('100%')
        Text(L10n.t('拾云是开源工具，以下是使用条款与隐私边界说明', 'Shiyun is an open-source tool. Here are the terms and privacy boundaries'))
          .fontSize(14)
          .fontColor($r('sys.color.font_secondary'))
          .width('100%')
          .margin({ top: 4 })

        Column() {
          this.termsCard(
            $r('sys.symbol.doc_text'),
            L10n.t('用户协议', 'Terms of Use'),
            [
              L10n.t(
                '本应用是开源的网盘分享链接解析与下载工具，仅供个人学习、技术交流使用，请勿用于任何商业用途。',
                'This app is an open-source cloud-drive link parser and downloader for personal study and technical exchange only; do not use it commercially.'
              ),
              L10n.t(
                '请遵守你所使用网盘的服务条款及当地法律法规；不得利用本应用下载、传播侵权或违法内容。',
                'Follow the terms of the drives you use and local laws; do not use this app to download or distribute infringing or illegal content.'
              ),
              L10n.t(
                '网盘账号凭证（Cookie / Token）仅保存在本机并采用系统级加密，不会上传到任何拾云服务器。',
                'Drive credentials (cookies/tokens) are stored only on this device with system-level encryption and are never uploaded to any Shiyun server.'
              ),
              L10n.t(
                '应用按「现状」提供，不保证解析成功率与下载速度，也不对你的使用结果作出任何承诺。',
                'The app is provided "as is", without guarantees of parsing success or download speed, and makes no promises about results.'
              )
            ]
          )
        }
        .margin({ top: 16 })

        Column() {
          this.termsCard(
            $r('sys.symbol.lock_shield'),
            L10n.t('免责声明', 'Disclaimer'),
            [
              L10n.t(
                '下载内容的版权归原作者所有，请于下载后 24 小时内删除。',
                'Downloaded content remains the property of its authors; delete it within 24 hours of downloading.'
              ),
              L10n.t(
                '使用本应用产生的任何后果由使用者自行承担，开发者不承担由此引起的任何责任。',
                'Users bear all consequences of using this app; developers accept no liability arising from its use.'
              )
            ]
          )
        }
        .margin({ top: 12 })

        Column() {
          this.termsCard(
            $r('sys.symbol.checkmark_circle'),
            L10n.t('开源协议', 'Open-source license'),
            [
              L10n.t(
                `本项目基于 GNU AGPL-3.0 协议开源，源码公开于 ${GITHUB_REPO_DISPLAY}。`,
                `This project is open source under GNU AGPL-3.0 at ${GITHUB_REPO_DISPLAY}.`
              )
            ]
          )
        }
        .margin({ top: 12 })

        Text(L10n.t('点击「下一步 / 开始使用」即表示你已阅读并同意以上条款', 'Tapping "Next / Get started" means you have read and agreed to the terms above'))
          .fontSize(12)
          .fontColor($r('sys.color.font_secondary'))
          .textAlign(TextAlign.Center)
          .width('100%')
          .margin({ top: 18 })
      }
      .width('100%')
      .padding({ left: 24, right: 24, top: 8, bottom: 20 })
    }
    .width('100%')
    .height('100%')
    .align(Alignment.Top)
    .scrollBar(BarState.Off)
  }

  // ==================== 第 6 页：权限准备 ====================

  @Builder
  permissionPage() {
    Scroll() {
      Column() {
        Text(L10n.t('权限准备', 'Permission setup'))
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('sys.color.font_primary'))
          .width('100%')
        Text(L10n.t(
          '拾云只用下面这几项系统授权，都可以跳过，之后也能在对应功能中使用时再开启',
          'Shiyun only uses the permissions below. All are optional and can also be granted later when you use the related feature.'
        ))
          .fontSize(14)
          .lineHeight(21)
          .fontColor($r('sys.color.font_secondary'))
          .width('100%')
          .margin({ top: 4 })

        Column() {
          PermissionCard({
            icon: $r('sys.symbol.camera'),
            title: L10n.t('相机权限', 'Camera'),
            desc: L10n.t(
              '用于扫描二维码或从相册识别分享链接；不授权不影响粘贴链接、解析与下载。',
              'Used to scan QR codes or recognize share links from photos; pasting links, parsing and downloading still work without it.'
            ),
            granted: this.cameraGranted,
            grantedText: L10n.t('已授权', 'Granted'),
            actionText: L10n.t('授权', 'Allow'),
            onAction: () => {
              this.requestCamera();
            }
          })
        }
        .margin({ top: 16 })

        Column() {
          PermissionCard({
            icon: $r('sys.symbol.bell'),
            title: L10n.t('通知权限', 'Notifications'),
            desc: L10n.t(
              '下载完成与进度提醒显示在通知栏；不授权下载照常进行，只是看不到通知。',
              'Download completion and progress appear in the notification shade; downloads still work without it.'
            ),
            granted: this.notificationGranted,
            grantedText: L10n.t('已开启', 'Enabled'),
            actionText: L10n.t('授权', 'Allow'),
            onAction: () => {
              this.requestNotification();
            }
          })
        }
        .margin({ top: 12 })

        Column() {
          PermissionCard({
            icon: $r('sys.symbol.folder'),
            title: L10n.t('存储与文件', 'Storage & files'),
            desc: L10n.t(
              '保存与导出文件使用系统文件选择器和应用沙盒，无需额外存储权限；应用仅访问你选定的文件。',
              'Saving and exporting use the system file picker and app sandbox, so no storage permission is needed; the app only accesses files you choose.'
            ),
            granted: true,
            grantedText: L10n.t('无需授权', 'Not required'),
            actionText: '',
            onAction: () => {}
          })
        }
        .margin({ top: 12 })

        Text(L10n.t(
          '跳过的影响：没有相机权限 → 扫码解析需稍后授权；没有通知权限 → 通知栏看不到下载进度；文件保存与导出不受影响。',
          'If skipped: no camera → grant it later before scanning; no notifications → no download progress in the shade; saving and exporting files are unaffected.'
        ))
          .fontSize(12)
          .lineHeight(20)
          .fontColor($r('sys.color.font_secondary'))
          .width('100%')
          .margin({ top: 18 })
      }
      .width('100%')
      .padding({ left: 24, right: 24, top: 8, bottom: 20 })
    }
    .width('100%')
    .height('100%')
    .align(Alignment.Top)
    .scrollBar(BarState.Off)
  }

  // ==================== 底部导航 ====================

  @Builder
  bottomBar() {
    Stack() {
      Row() {
        ForEach([0, 1, 2, 3, 4, 5], (i: number) => {
          Row()
            .width(this.page === i ? 22 : 7)
            .height(7)
            .borderRadius(4)
            .backgroundColor(this.page === i ? $r('sys.color.brand') : $r('sys.color.comp_divider'))
            .margin({ left: 3, right: 3 })
            .animation({ duration: 200, curve: Curve.EaseOut })
        }, (i: number) => `${i}`)
      }
      .justifyContent(FlexAlign.Center)

      Row() {
        if (this.page > 0) {
          Button() {
            Row() {
              SymbolGlyph($r('sys.symbol.chevron_left'))
                .fontSize(16)
                .fontColor([$r('sys.color.font_secondary')])
              Text(L10n.t('上一步', 'Back'))
                .fontSize(13)
                .fontColor($r('sys.color.font_secondary'))
                .margin({ left: 2 })
            }
          }
          .height(42)
          .padding({ left: 8, right: 12 })
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .onClick(() => {
            this.goPage(this.page - 1);
          })
        }
        Blank()
        Button() {
          Row() {
            if (this.page === PAGE_COUNT - 1) {
              SymbolGlyph($r('sys.symbol.checkmark'))
                .fontSize(16)
                .fontColor([$r('sys.color.font_on_primary')])
                .margin({ right: 6 })
            }
            Text(this.page === PAGE_COUNT - 1 ? L10n.t('开始使用', 'Get started') : L10n.t('下一步', 'Next'))
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('sys.color.font_on_primary'))
            if (this.page !== PAGE_COUNT - 1) {
              SymbolGlyph($r('sys.symbol.chevron_right'))
                .fontSize(16)
                .fontColor([$r('sys.color.font_on_primary')])
                .margin({ left: 2 })
            }
          }
        }
        .height(42)
        .padding({ left: 16, right: 16 })
        .backgroundColor($r('sys.color.brand'))
        .borderRadius(21)
        .onClick(() => {
          this.next();
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .padding({ left: 12, right: 16, top: 8, bottom: 16 })
  }

  build() {
    Column() {
      Row() {
        Text(`${this.page + 1} / ${PAGE_COUNT}`)
          .fontSize(13)
          .fontColor($r('sys.color.font_secondary'))
        Blank()
        if (this.page < PAGE_TERMS) {
          Button(L10n.t('跳过导览', 'Skip tour'))
            .height(32)
            .fontSize(13)
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .onClick(() => {
              this.goPage(PAGE_TERMS);
            })
        }
      }
      .width('100%')
      .padding({ left: 20, right: 12, top: 6, bottom: 2 })
      .alignItems(VerticalAlign.Center)

      Swiper(this.swiperController) {
        this.welcomePage()
        this.drivesPage()
        this.enginePage()
        this.ecosystemPage()
        this.termsPage()
        this.permissionPage()
      }
      .index(this.page)
      .loop(false)
      .indicator(false)
      .width('100%')
      .layoutWeight(1)
      .onChange((index: number) => {
        this.page = index;
        if (index === PAGE_PERMISSION) {
          this.refreshPermissions();
        }
      })

      this.bottomBar()
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('sys.color.background_secondary'))
  }
}
