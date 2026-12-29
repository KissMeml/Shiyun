import { L10n, Lang } from '../common/L10n';
import { platformLabel, platformLogo } from '../common/Providers';
import { supportsWebLogin } from '../common/WebLoginConfig';
import { Account, accountStore } from '../data/AccountStore';
import { WebLoginView } from './WebLoginView';

const WEB_LOGIN_PLATFORMS: string[] = [
  'quark', 'uc', 'xunlei', 'baidu', 'c139', 'pan123', 'pan115',
  'aliyun', 'tianyi', 'weiyun', 'wopan', 'ctfile', 'pikpak', 'bilibili', 'xhs'
];

@Component
export struct AccountsView {
  @Prop lang: Lang = 'zh';
  @Prop showHeader: boolean = true;
  @Prop isWide: boolean = false;
  @Prop initialPlatform: string = '';
  onChanged: () => void = () => {};
  onLoginDone: () => void = () => {};
  @State accounts: Account[] = [];
  @State selectedPlatform: string = 'quark';
  @State webActive: boolean = false;
  @State loginTargetId: string = '';
  @State statusText: string = '';
  @State statusOk: boolean = false;
  private openedForPlatform: boolean = false;

  aboutToAppear(): void {
    this.refreshAccounts();
    if (this.initialPlatform.length > 0 && this.supportsWeb(this.initialPlatform)) {
      // 从网盘页点具体平台的「登录」进入：直接打开该平台网页登录，不再让用户二次选择
      this.openedForPlatform = true;
      this.openWebLogin(this.initialPlatform);
      return;
    }
    this.selectPlatform('quark');
  }

  private refreshAccounts(): void {
    this.accounts = accountStore().list();
  }

  private supportsWeb(platform: string): boolean {
    return supportsWebLogin(platform);
  }

  private selectPlatform(platform: string): void {
    this.webActive = false;
    this.loginTargetId = '';
    this.selectedPlatform = platform;
    this.statusText = '';
    this.statusOk = false;
  }

  private openWebLogin(platform: string, targetId: string = ''): void {
    this.selectedPlatform = platform;
    this.loginTargetId = targetId;
    this.statusText = '';
    this.statusOk = false;
    this.webActive = true;
  }

  private finishWebLogin(cookie: string, nickname: string): void {
    const platform = this.selectedPlatform;
    const target = this.loginTargetId.length > 0 ? accountStore().getById(this.loginTargetId) : undefined;
    let displayName = nickname.trim();
    if (displayName.length === 0 && target !== undefined) {
      displayName = target.nickname;
    }
    if (displayName.length === 0) {
      displayName = platformLabel(platform);
    }
    if (target !== undefined) {
      accountStore().updateAccount(target.id, displayName, cookie);
    } else {
      accountStore().addAccount(platform, displayName, cookie);
    }
    const updatedExisting = target !== undefined;
    this.webActive = false;
    this.loginTargetId = '';
    this.refreshAccounts();
    this.onChanged();
    this.statusText = updatedExisting
      ? L10n.t('账号已重新登录并加密保存。', 'Account re-signed in and stored encrypted.')
      : L10n.t('网页登录成功并已加密保存。', 'Web sign-in succeeded and is stored encrypted.');
    this.statusOk = true;
    if (this.openedForPlatform) {
      this.openedForPlatform = false;
      this.onLoginDone();
    }
  }

  private setActiveAccount(account: Account): void {
    if (accountStore().setActive(account.id)) {
      this.refreshAccounts();
      this.onChanged();
      this.statusText = L10n.t(
        `已将 ${account.nickname} 设为 ${platformLabel(account.platform)} 默认账号。`,
        `Set ${account.nickname} as the default ${platformLabel(account.platform)} account.`
      );
      this.statusOk = true;
    }
  }

  private removeAccount(account: Account): void {
    const platform = account.platform;
    accountStore().remove(account.id);
    this.refreshAccounts();
    this.onChanged();
    if (this.selectedPlatform === platform) {
      this.statusText = L10n.t('已删除该平台账号。', 'Account removed.');
      this.statusOk = true;
    }
  }

  private cookiePreview(cookie: string): string {
    if (cookie.length <= 12) {
      return '••••';
    }
    return `${cookie.substring(0, 4)}…${cookie.substring(cookie.length - 4)} (${cookie.length})`;
  }

  @Builder
  accountCard(account: Account) {
    Column() {
      Row() {
        Column() {
          Row() {
            if (platformLogo(account.platform) !== undefined) {
              Image(platformLogo(account.platform))
                .width(22)
                .height(22)
                .objectFit(ImageFit.Contain)
                .margin({ right: 6 })
            }
            Text(`${platformLabel(account.platform)} · ${account.nickname}`)
              .fontSize(14)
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
          Text(this.cookiePreview(account.cookie))
            .fontSize(12)
            .fontColor($r('sys.color.font_secondary'))
            .margin({ top: 3 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')

      Row() {
        if (!account.active) {
          Button(L10n.t('设为默认', 'Set default'))
            .height(30)
            .fontSize(11)
            .buttonStyle(ButtonStyleMode.EMPHASIZED)
            .onClick(() => {
              this.setActiveAccount(account);
            })
        }
        Blank()
        Button(L10n.t('重新登录', 'Re-sign in'))
          .height(30)
          .fontSize(11)
          .buttonStyle(ButtonStyleMode.NORMAL)
          .onClick(() => {
            this.openWebLogin(account.platform, account.id);
          })
        Button(L10n.t('删除', 'Delete'))
          .height(30)
          .fontSize(11)
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .fontColor($r('sys.color.warning'))
          .margin({ left: 4 })
          .onClick(() => {
            this.removeAccount(account);
          })
      }
      .width('100%')
      .margin({ top: 8 })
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
  }

  @Builder
  platformOption(platform: string) {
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
        .fontColor(platform === this.selectedPlatform ? $r('sys.color.brand') : $r('sys.color.font_primary'))
    }
    .height(36)
    .padding({ left: 10, right: 12 })
    .borderRadius(18)
    .backgroundColor(platform === this.selectedPlatform
      ? $r('sys.color.comp_background_tertiary')
      : $r('sys.color.comp_background_list_card'))
    .border({
      width: 1,
      color: platform === this.selectedPlatform ? $r('sys.color.brand') : $r('sys.color.comp_divider')
    })
    .animation({ duration: 160, curve: Curve.EaseOut })
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.96 })
    .margin({ right: 8, bottom: 8 })
    .onClick(() => {
      this.selectPlatform(platform);
    })
  }

  @Builder
  loginCard() {
    Column() {
      Text(L10n.t('网页登录', 'Web sign-in'))
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('sys.color.font_primary'))

      Text(L10n.t('选择平台', 'Provider'))
        .fontSize(12)
        .fontColor($r('sys.color.font_secondary'))
        .margin({ top: 12 })
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(WEB_LOGIN_PLATFORMS, (platform: string) => {
          this.platformOption(platform)
        }, (platform: string) => platform)
      }
      .width('100%')
      .margin({ top: 8 })

      Button(L10n.t('添加账号并打开网页登录', 'Add account & open web sign-in'))
        .width('100%')
        .height(44)
        .fontSize(14)
        .buttonStyle(ButtonStyleMode.EMPHASIZED)
        .margin({ top: 6 })
        .onClick(() => {
          this.openWebLogin(this.selectedPlatform);
        })

      if (this.statusText.length > 0) {
        Text(this.statusText)
          .width('100%')
          .fontSize(13)
          .fontColor(this.statusOk ? $r('sys.color.confirm') : $r('sys.color.warning'))
          .lineHeight(19)
          .margin({ top: 10 })
      }

      Text(L10n.t(
        '提示：登录页使用 ArkWeb 加载平台官网，登录完成后自动提取凭证、调用解析核校验，并通过 HarmonyOS Asset Store Kit 加密保存到本机系统资产库。同一平台可添加多个账号，新登录的账号会成为默认账号；解析、浏览与下载默认使用默认账号。',
        'The official provider page is shown in ArkWeb. Once signed in, credentials are extracted, verified and stored encrypted with HarmonyOS Asset Store Kit. You can add multiple accounts per provider; the newest becomes the default used for resolving, browsing and downloading.'
      ))
        .fontSize(12)
        .fontColor($r('sys.color.font_secondary'))
        .lineHeight(18)
        .margin({ top: 12 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(16)
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .borderRadius(16)
    .shadow({ radius: 16, color: '#10000000', offsetX: 0, offsetY: 4 })
  }

  @Builder
  savedAccountsList() {
    List({ space: 12 }) {
      ListItem() {
        Text(L10n.t('已保存账号', 'Saved accounts'))
          .width('100%')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_secondary'))
          .padding({ left: 4 })
      }

      if (this.accounts.length === 0) {
        ListItem() {
          Text(L10n.t(
            '还没有保存任何账号，请在右侧选择平台网页登录。',
            'No accounts yet. Pick a provider on the right to sign in.'
          ))
            .width('100%')
            .fontSize(13)
            .fontColor($r('sys.color.font_secondary'))
            .padding(16)
            .backgroundColor($r('sys.color.comp_background_list_card'))
            .borderRadius(16)
        }
      }

      ForEach(this.accounts, (account: Account) => {
        ListItem() {
          this.accountCard(account)
        }
      }, (account: Account) => `${account.id}|${account.active}|${account.updatedAt}`)
    }
    .layoutWeight(1)
    .width('100%')
    .padding({ left: 16, right: 12, top: this.showHeader ? 0 : 12, bottom: 24 })
    .scrollBar(BarState.Off)
  }

  @Builder
  wideLayout() {
    Row() {
      Column() {
        if (this.showHeader) {
          Column() {
            Text(L10n.t('账号管理', 'Accounts'))
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('sys.color.font_primary'))
            Text(L10n.t('已登录平台可浏览与下载文件', 'Signed-in providers can browse and download'))
              .fontSize(13)
              .fontColor($r('sys.color.font_secondary'))
              .margin({ top: 4 })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .padding({ left: 20, right: 16, top: 20, bottom: 8 })
        }

        this.savedAccountsList()
      }
      .width(420)
      .height('100%')
      .backgroundColor($r('sys.color.background_secondary'))

      Scroll() {
        Column() {
          this.loginCard()
        }
        .width('100%')
        .padding({ left: 16, right: 20, top: 20, bottom: 24 })
      }
      .layoutWeight(1)
      .height('100%')
      .align(Alignment.TopStart)
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('sys.color.background_secondary'))
  }

  @Builder
  narrowLayout() {
    Column() {
      List({ space: 12 }) {
        ListItem() {
          Text(L10n.t('已保存账号', 'Saved accounts'))
            .width('100%')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.font_secondary'))
            .padding({ left: 4 })
        }

        if (this.accounts.length === 0) {
          ListItem() {
            Text(L10n.t(
              '还没有保存任何账号，在下方选择平台网页登录。',
              'No accounts yet. Pick a provider below to sign in on its web page.'
            ))
              .width('100%')
              .fontSize(13)
              .fontColor($r('sys.color.font_secondary'))
              .padding(16)
              .backgroundColor($r('sys.color.comp_background_list_card'))
              .borderRadius(16)
          }
        }

        ForEach(this.accounts, (account: Account) => {
          ListItem() {
            this.accountCard(account)
          }
        }, (account: Account) => `${account.id}|${account.active}|${account.updatedAt}`)

        ListItem() {
          this.loginCard()
        }
      }
      .layoutWeight(1)
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 24 })
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('sys.color.background_secondary'))
  }

  build() {
    Column() {
      if (this.webActive) {
        WebLoginView({
          lang: this.lang,
          platform: this.selectedPlatform,
          onSaved: (cookie: string, nickname: string): void => {
            this.finishWebLogin(cookie, nickname);
          },
          onCancel: (): void => {
            if (this.openedForPlatform) {
              // 从具体平台直接进入的登录页：取消后回到网盘页，不再停在账号管理中间页
              this.openedForPlatform = false;
              this.onLoginDone();
              return;
            }
            this.webActive = false;
          }
        })
          .width('100%')
          .height('100%')
      } else if (this.isWide) {
        this.wideLayout()
      } else {
        this.narrowLayout()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('sys.color.background_secondary'))
  }
}
