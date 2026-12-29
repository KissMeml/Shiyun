import { formatBytes } from '../common/Format';
import { L10n, Lang } from '../common/L10n';
import { platformLabel, platformLogo } from '../common/Providers';
import { coreApi } from '../core/CoreBridge';
import { Account, accountStore } from '../data/AccountStore';
import { PreferenceKeys, PreferencesStore } from '../data/PreferencesStore';
import { ResolvedItem } from '../model/Models';
import { DriveBrowserView } from './DriveBrowserView';

const DRIVE_PLATFORMS: string[] = [
  'quark', 'uc', 'baidu', 'pan123', 'pan115', 'c139', 'xunlei',
  'aliyun', 'tianyi', 'weiyun', 'wopan', 'ctfile', 'pikpak'
];

interface PlatformQuota {
  platform: string;
  usedBytes: number;
  totalBytes: number;
}

@Component
export struct DriveView {
  @Prop lang: Lang = 'zh';
  @Prop isWide: boolean = false;
  @Prop @Watch('syncAccounts') accountVersion: number = 0;
  onDownload: (item: ResolvedItem) => void = () => {};
  onOpenAccounts: (platform: string) => void = () => {};
  onOpenBrowser: (platform: string) => void = () => {};
  @State accounts: Account[] = [];
  @State selectedPlatform: string = '';
  @State browsingId: string = '';
  @State primaryVersion: number = 0;
  @State quotas: PlatformQuota[] = [];
  @State hideUnlogged: boolean = false;
  private quotaKeys: string[] = [];

  aboutToAppear(): void {
    this.hideUnlogged = PreferencesStore.getString(PreferenceKeys.DRIVE_HIDE_UNLOGGED, '0') === '1';
    this.refreshAccounts();
  }

  private setHideUnlogged(value: boolean): void {
    this.hideUnlogged = value;
    PreferencesStore.putString(PreferenceKeys.DRIVE_HIDE_UNLOGGED, value ? '1' : '0');
  }

  syncAccounts(): void {
    this.refreshAccounts();
  }

  private refreshAccounts(): void {
    this.accounts = accountStore().list().filter((item: Account) => DRIVE_PLATFORMS.indexOf(item.platform) >= 0);
    this.loadQuotas();
    if (this.isWide) {
      const stillLogged = this.accounts.find((item: Account) => item.platform === this.selectedPlatform);
      if (stillLogged === undefined) {
        this.selectedPlatform = this.accounts.length > 0 ? this.accounts[0].platform : '';
      }
      return;
    }
    this.selectedPlatform = '';
    const current = this.accounts.find((item: Account) => item.id === this.browsingId);
    if (current === undefined) {
      const nextId = this.accounts.length > 0 ? this.accounts[0].id : '';
      const changed = nextId !== this.browsingId;
      this.browsingId = nextId;
      if (changed && nextId.length > 0) {
        this.primaryVersion++;
      }
    }
  }

  private browsingAccount(): Account | undefined {
    const current = this.accounts.find((item: Account) => item.id === this.browsingId);
    if (current !== undefined) {
      return current;
    }
    return this.accounts.length > 0 ? this.accounts[0] : undefined;
  }

  private browsingPlatform(): string {
    const account = this.browsingAccount();
    return account !== undefined ? account.platform : '';
  }

  private isBrowsing(account: Account): boolean {
    const current = this.browsingAccount();
    return current !== undefined && current.id === account.id;
  }

  private selectBrowsing(account: Account): void {
    if (this.isBrowsing(account)) {
      return;
    }
    this.browsingId = account.id;
    accountStore().setActive(account.id);
    this.primaryVersion++;
    this.refreshAccounts();
  }

  private headerSubtitle(): string {
    if (this.isWide) {
      return L10n.t('管理账号、浏览个人网盘文件', 'Manage accounts and browse personal cloud files');
    }
    if (this.accounts.length === 0) {
      return L10n.t('点击平台直接登录，登录后浏览个人网盘文件', 'Tap a provider to sign in and browse your files');
    }
    return L10n.t('管理账号、浏览个人网盘文件', 'Manage accounts and browse personal cloud files');
  }

  private loadQuotas(): void {
    for (const account of this.accounts) {
      if (!account.active) {
        continue;
      }
      const key = `${account.platform}|${account.updatedAt}`;
      if (this.quotaKeys.indexOf(key) >= 0) {
        continue;
      }
      this.quotaKeys.push(key);
      this.fetchQuota(account.platform, account.cookie);
    }
  }

  private async fetchQuota(platform: string, cookie: string): Promise<void> {
    if (cookie.length === 0) {
      return;
    }
    try {
      const quota = await coreApi().fetchQuota(platform, cookie);
      if (quota.totalBytes > 0) {
        const next = this.quotas.filter((item: PlatformQuota) => item.platform !== platform);
        next.push({ platform: platform, usedBytes: quota.usedBytes, totalBytes: quota.totalBytes });
        this.quotas = next;
      }
    } catch (err) {
      // 部分平台/游客 Cookie 不支持配额查询，静默忽略
    }
  }

  private quotaFor(platform: string): PlatformQuota | undefined {
    return this.quotas.find((item: PlatformQuota) => item.platform === platform);
  }

  private hasQuota(platform: string): boolean {
    const quota = this.quotaFor(platform);
    return quota !== undefined && quota.totalBytes > 0;
  }

  private quotaUsed(platform: string): number {
    const quota = this.quotaFor(platform);
    return quota !== undefined ? quota.usedBytes : 0;
  }

  private quotaTotal(platform: string): number {
    const quota = this.quotaFor(platform);
    return quota !== undefined ? quota.totalBytes : 0;
  }

  private quotaText(platform: string): string {
    return `${formatBytes(this.quotaUsed(platform))} / ${formatBytes(this.quotaTotal(platform))}`;
  }

  private quotaPercent(platform: string): number {
    const total = this.quotaTotal(platform);
    if (total <= 0) {
      return 0;
    }
    const pct = Math.round((this.quotaUsed(platform) / total) * 100);
    return pct < 0 ? 0 : (pct > 100 ? 100 : pct);
  }

  private platformCount(): number {
    const platforms: string[] = [];
    for (const account of this.accounts) {
      if (platforms.indexOf(account.platform) < 0) {
        platforms.push(account.platform);
      }
    }
    return platforms.length;
  }

  private setPrimary(account: Account): void {
    if (accountStore().setActive(account.id)) {
      this.selectedPlatform = account.platform;
      this.primaryVersion++;
      this.refreshAccounts();
    }
  }

  private otherPlatforms(): string[] {
    const logged: string[] = [];
    for (const account of this.accounts) {
      if (logged.indexOf(account.platform) < 0) {
        logged.push(account.platform);
      }
    }
    return DRIVE_PLATFORMS.filter((platform: string) => logged.indexOf(platform) < 0);
  }

  private openAccounts(platform: string): void {
    this.onOpenAccounts(platform);
  }

  private openBrowser(platform: string): void {
    if (this.isWide) {
      this.selectedPlatform = platform;
    } else {
      this.onOpenBrowser(platform);
    }
  }

  private avatarText(account: Account): string {
    const label = account.nickname.length > 0 ? account.nickname : platformLabel(account.platform);
    return label.substring(0, 1);
  }

  @Builder
  driveList() {
    List({ space: 12 }) {
      ListItem() {
        Row() {
          Column() {
            Text(this.accounts.length === 0
              ? L10n.t(
                `0 / ${DRIVE_PLATFORMS.length} 个平台已登录`,
                `0 / ${DRIVE_PLATFORMS.length} providers signed in`
              )
              : L10n.t(
                `${this.platformCount()} / ${DRIVE_PLATFORMS.length} 个平台已登录 · ${this.accounts.length} 个账号`,
                `${this.platformCount()} / ${DRIVE_PLATFORMS.length} providers signed in · ${this.accounts.length} account(s)`
              ))
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('sys.color.font_primary'))
            Text(this.accounts.length === 0
              ? L10n.t('选择平台登录后浏览与下载', 'Sign in to a provider to browse and download')
              : L10n.t('浏览文件或管理账号，也可以登录其他网盘', 'Browse files, manage accounts, or sign in to more providers'))
              .fontSize(13)
              .fontColor($r('sys.color.font_secondary'))
              .margin({ top: 4 })
            Progress({
              value: this.platformCount(),
              total: DRIVE_PLATFORMS.length,
              type: ProgressType.Linear
            })
              .width('100%')
              .color($r('sys.color.brand'))
              .style({ enableSmoothEffect: true })
              .margin({ top: 10 })
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)

          if (this.accounts.length > 0) {
            Button(L10n.t('管理账号', 'Manage accounts'))
              .height(38)
              .fontSize(13)
              .buttonStyle(ButtonStyleMode.NORMAL)
              .onClick(() => {
                this.openAccounts('');
              })
          }
        }
        .width('100%')
        .padding(16)
        .backgroundColor($r('sys.color.comp_background_list_card'))
        .borderRadius(16)
      }

      if (this.accounts.length > 0) {
        ListItem() {
          Row() {
            Text(L10n.t('隐藏未登录网盘', 'Hide signed-out drives'))
              .fontSize(14)
              .fontColor($r('sys.color.font_primary'))
            Blank()
            Toggle({ type: ToggleType.Switch, isOn: this.hideUnlogged })
              .onChange((isOn: boolean) => {
                this.setHideUnlogged(isOn);
              })
          }
          .width('100%')
          .padding({ left: 16, right: 12, top: 8, bottom: 8 })
          .backgroundColor($r('sys.color.comp_background_list_card'))
          .borderRadius(16)
          .alignItems(VerticalAlign.Center)
        }

        ListItem() {
          Text(L10n.t('已登录', 'Signed in'))
            .width('100%')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.font_secondary'))
            .padding({ left: 4 })
        }

        ForEach(this.accounts, (account: Account) => {
          ListItem() {
            Row() {
              if (platformLogo(account.platform) !== undefined) {
                Image(platformLogo(account.platform))
                  .width(42)
                  .height(42)
                  .objectFit(ImageFit.Contain)
              } else {
                Text(this.avatarText(account))
                  .width(40)
                  .height(40)
                  .borderRadius(20)
                  .textAlign(TextAlign.Center)
                  .fontSize(16)
                  .fontColor($r('sys.color.brand'))
                  .backgroundColor($r('sys.color.comp_background_tertiary'))
              }

              Column() {
                Row() {
                  Text(`${platformLabel(account.platform)} · ${account.nickname}`)
                    .fontSize(15)
                    .fontColor($r('sys.color.font_primary'))
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                  if (account.active) {
                    Text(L10n.t('默认', 'Default'))
                      .fontSize(10)
                      .fontColor($r('sys.color.brand'))
                      .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                      .backgroundColor($r('sys.color.comp_background_tertiary'))
                      .borderRadius(8)
                      .margin({ left: 6 })
                  }
                }
                .width('100%')
                Text(this.isWide && account.active && this.selectedPlatform === account.platform
                  ? L10n.t('正在右侧浏览', 'Browsing on the right')
                  : account.active
                    ? L10n.t('默认账号，点击浏览文件', 'Default account. Tap to browse files')
                    : L10n.t('非默认账号，设为默认后用于解析与浏览', 'Not default. Set as default to use for resolving and browsing'))
                  .fontSize(12)
                  .fontColor($r('sys.color.font_secondary'))
                  .margin({ top: 3 })
                  .maxLines(2)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                if (this.hasQuota(account.platform)) {
                  Row() {
                    Text(L10n.t(
                      `容量 ${this.quotaText(account.platform)} · ${this.quotaPercent(account.platform)}%`,
                      `Storage ${this.quotaText(account.platform)} · ${this.quotaPercent(account.platform)}%`
                    ))
                      .fontSize(11)
                      .fontColor($r('sys.color.font_secondary'))
                  }
                  .width('100%')
                  .margin({ top: 6 })
                  Progress({
                    value: this.quotaUsed(account.platform),
                    total: this.quotaTotal(account.platform),
                    type: ProgressType.Linear
                  })
                    .width('100%')
                    .color($r('sys.color.brand'))
                    .style({ enableSmoothEffect: true })
                    .margin({ top: 3 })
                }
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
              .margin({ left: 12 })

              if (account.active) {
                Button(L10n.t('浏览', 'Browse'))
                  .height(34)
                  .fontSize(13)
                  .buttonStyle(this.isWide && this.selectedPlatform === account.platform
                    ? ButtonStyleMode.EMPHASIZED
                    : ButtonStyleMode.NORMAL)
                  .onClick(() => {
                    this.openBrowser(account.platform);
                  })
              } else {
                Button(L10n.t('设为默认', 'Set default'))
                  .height(34)
                  .fontSize(12)
                  .buttonStyle(ButtonStyleMode.NORMAL)
                  .onClick(() => {
                    this.setPrimary(account);
                  })
              }
            }
            .width('100%')
            .padding(14)
            .backgroundColor($r('sys.color.comp_background_list_card'))
            .borderRadius(16)
            .shadow({ radius: 14, color: '#0F000000', offsetX: 0, offsetY: 4 })
            .border({
              width: 1,
              color: account.active ? $r('sys.color.brand') : $r('sys.color.comp_background_list_card')
            })
            .animation({ duration: 180, curve: Curve.EaseOut })
            .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.98 })
            .onClick(() => {
              if (account.active) {
                this.openBrowser(account.platform);
              }
            })
          }
        }, (account: Account) => `${account.id}|${account.active}|${account.updatedAt}`)
      }

      if (!this.hideUnlogged) {
        ListItem() {
          Text(this.accounts.length === 0
            ? L10n.t('全部网盘', 'All drives')
            : L10n.t('待登录', 'Not signed in'))
            .width('100%')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.font_secondary'))
            .padding({ left: 4 })
        }
      }

      if (this.hideUnlogged && this.accounts.length === 0) {
        ListItem() {
          Column() {
            Text(L10n.t('还没有已登录账号', 'No signed-in accounts yet'))
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('sys.color.font_primary'))
            Text(L10n.t(
              '显示全部网盘，选择一个平台登录后即可浏览文件与下载。',
              'Show all drives, then pick a provider to sign in and browse files.'
            ))
              .fontSize(13)
              .fontColor($r('sys.color.font_secondary'))
              .lineHeight(18)
              .margin({ top: 6 })
            Button(L10n.t('显示全部网盘', 'Show all drives'))
              .height(38)
              .fontSize(13)
              .buttonStyle(ButtonStyleMode.NORMAL)
              .margin({ top: 12 })
              .onClick(() => {
                this.setHideUnlogged(false);
              })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .padding(16)
          .backgroundColor($r('sys.color.comp_background_list_card'))
          .borderRadius(16)
        }
      }

      if (!this.hideUnlogged) {
        ForEach(this.otherPlatforms(), (platform: string) => {
        ListItem() {
          Row() {
            if (platformLogo(platform) !== undefined) {
              Image(platformLogo(platform))
                .width(32)
                .height(32)
                .objectFit(ImageFit.Contain)
            } else {
              Stack() {
                SymbolGlyph($r('sys.symbol.folder'))
                  .fontSize(20)
                  .fontColor([$r('sys.color.font_secondary')])
              }
              .width(32)
              .height(32)
              .borderRadius(8)
              .backgroundColor($r('sys.color.comp_background_tertiary'))
            }
            Text(platformLabel(platform))
              .fontSize(15)
              .fontColor($r('sys.color.font_primary'))
              .margin({ left: 10 })
            Blank()
            Button(L10n.t('登录', 'Sign in'))
              .height(34)
              .fontSize(13)
              .buttonStyle(ButtonStyleMode.NORMAL)
              .onClick(() => {
                this.openAccounts(platform);
              })
          }
          .width('100%')
          .padding(14)
          .backgroundColor($r('sys.color.comp_background_list_card'))
          .borderRadius(16)
        }
        }, (platform: string) => platform)
      }
    }
    .width('100%')
    .height('100%')
    .padding({ left: 16, right: this.isWide ? 8 : 16, bottom: 24 })
    .scrollBar(BarState.Off)
  }

  @Builder
  wideBrowserPane() {
    Column() {
      if (this.selectedPlatform.length > 0) {
        DriveBrowserView({
          lang: this.lang,
          platform: this.selectedPlatform,
          accountVersion: this.primaryVersion,
          showTitle: true,
          onDownload: (item: ResolvedItem) => {
            this.onDownload(item);
          }
        })
      } else {
        Column() {
          SymbolGlyph($r('sys.symbol.folder'))
            .fontSize(48)
            .fontColor([$r('sys.color.font_tertiary')])
            .margin({ bottom: 12 })
          Text(L10n.t(
            '从左侧选择已登录账号浏览文件，或先点击「登录」添加账号',
            'Select a signed-in account on the left to browse files, or sign in first'
          ))
            .fontSize(14)
            .fontColor($r('sys.color.font_secondary'))
            .textAlign(TextAlign.Center)
            .lineHeight(20)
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
    Column() {
      Column() {
        Text(L10n.t('网盘', 'Drive'))
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('sys.color.font_primary'))
        Text(this.headerSubtitle())
          .fontSize(14)
          .fontColor($r('sys.color.font_secondary'))
          .margin({ top: 4 })
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .padding({ left: 20, right: 20, top: 16, bottom: 8 })

      if (this.isWide) {
        Row() {
          Column() {
            this.driveList()
          }
          .width(380)
          .height('100%')

          this.wideBrowserPane()
        }
        .layoutWeight(1)
        .width('100%')
      } else {
        Column() {
          this.driveList()
        }
        .layoutWeight(1)
        .width('100%')
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('sys.color.background_secondary'))
  }
}

@Component
export struct DriveAccountStrip {
  @Prop lang: Lang = 'zh';
  @Prop platform: string = '';
  @Prop @Watch('reload') version: number = 0;
  onAddAccount: (platform: string) => void = () => {};
  onManageAccounts: () => void = () => {};
  onSwitched: () => void = () => {};
  @State accounts: Account[] = [];

  aboutToAppear(): void {
    this.reload();
  }

  reload(): void {
    this.accounts = accountStore().list().filter((item: Account) =>
      item.platform === this.platform && DRIVE_PLATFORMS.indexOf(item.platform) >= 0);
  }

  private switchTo(account: Account): void {
    if (account.active) {
      return;
    }
    accountStore().setActive(account.id);
    this.onSwitched();
    this.reload();
  }

  build() {
    if (this.accounts.length > 1) {
      Row() {
        Scroll() {
          Row() {
            ForEach(this.accounts, (account: Account) => {
              Row() {
                if (platformLogo(account.platform) !== undefined) {
                  Image(platformLogo(account.platform))
                    .width(18)
                    .height(18)
                    .objectFit(ImageFit.Contain)
                    .margin({ right: 5 })
                }
                Text(account.nickname.length > 0
                  ? account.nickname
                  : platformLabel(account.platform))
                  .fontSize(12)
                  .fontWeight(account.active ? FontWeight.Medium : FontWeight.Regular)
                  .fontColor(account.active ? $r('sys.color.brand') : $r('sys.color.font_primary'))
                  .maxLines(1)
              }
              .height(34)
              .padding({ left: 10, right: 12 })
              .borderRadius(17)
              .backgroundColor(account.active
                ? $r('sys.color.comp_background_tertiary')
                : $r('sys.color.comp_background_list_card'))
              .border({
                width: 1,
                color: account.active ? $r('sys.color.brand') : $r('sys.color.comp_divider')
              })
              .animation({ duration: 180, curve: Curve.EaseOut })
              .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.96 })
              .margin({ right: 8 })
              .onClick(() => {
                this.switchTo(account);
              })
            }, (account: Account) => `${account.id}|${account.nickname}|${account.updatedAt}|${account.active}`)

            Row() {
              Text('＋')
                .fontSize(14)
                .fontColor($r('sys.color.brand'))
                .margin({ right: 4 })
              Text(L10n.t('添加账号', 'Add account'))
                .fontSize(12)
                .fontColor($r('sys.color.brand'))
                .maxLines(1)
            }
            .height(34)
            .padding({ left: 10, right: 12 })
            .borderRadius(17)
            .backgroundColor($r('sys.color.comp_background_list_card'))
            .border({ width: 1, color: $r('sys.color.comp_divider') })
            .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.96 })
            .margin({ right: 8 })
            .onClick(() => {
              this.onAddAccount(this.platform);
            })
          }
          .padding({ left: 16 })
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .layoutWeight(1)
        .align(Alignment.Start)

        Button(L10n.t('管理', 'Manage'))
          .height(34)
          .fontSize(12)
          .buttonStyle(ButtonStyleMode.NORMAL)
          .margin({ left: 8, right: 16 })
          .onClick(() => {
            this.onManageAccounts();
          })
      }
      .width('100%')
      .padding({ top: 4, bottom: 8 })
    }
  }
}

@Component
export struct DriveBrowserPage {
  @Prop lang: Lang = 'zh';
  @Prop platform: string = '';
  @Prop accountVersion: number = 0;
  onDownload: (item: ResolvedItem) => void = () => {};
  onAddAccount: (platform: string) => void = () => {};
  onManageAccounts: () => void = () => {};
  onChanged: () => void = () => {};
  @State localVersion: number = 0;

  private totalVersion(): number {
    return this.accountVersion + this.localVersion;
  }

  build() {
    Column() {
      DriveAccountStrip({
        lang: this.lang,
        platform: this.platform,
        version: this.totalVersion(),
        onAddAccount: (platform: string) => {
          this.onAddAccount(platform);
        },
        onManageAccounts: () => {
          this.onManageAccounts();
        },
        onSwitched: () => {
          this.localVersion++;
          this.onChanged();
        }
      })
      DriveBrowserView({
        lang: this.lang,
        platform: this.platform,
        accountVersion: this.totalVersion(),
        showTitle: false,
        onDownload: (item: ResolvedItem) => {
          this.onDownload(item);
        }
      })
        .layoutWeight(1)
        .width('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('sys.color.background_secondary'))
  }
}
