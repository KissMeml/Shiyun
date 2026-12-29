import { webview } from '@kit.ArkWeb';
import { AppLog } from '../common/AppLog';
import { backDispatcher, BackListener } from '../common/BackDispatcher';
import { L10n, Lang } from '../common/L10n';
import { platformLabel, platformLogo } from '../common/Providers';
import {
  buildCookieHeader,
  isPlausibleCredential,
  WebLoginSite,
  webLoginSite
} from '../common/WebLoginConfig';
import { coreApi } from '../core/CoreBridge';

/** 主页面加载失败时自动重试次数（DNS 抖动 / 网络切换 / 连接被重置等瞬时错误）。 */
const MAX_AUTO_RETRY: number = 2;
/** net::ERR_ABORTED：重定向或新导航取消了旧请求，不代表页面加载失败。 */
const ERR_ABORTED: number = -3;

const TRANSIENT_ERROR_CODES: number[] = [
  -7,   // ERR_TIMED_OUT
  -21,  // ERR_NETWORK_CHANGED
  -100, // ERR_CONNECTION_CLOSED
  -101, // ERR_CONNECTION_RESET
  -102, // ERR_CONNECTION_REFUSED
  -105, // ERR_NAME_NOT_RESOLVED
  -106, // ERR_INTERNET_DISCONNECTED
  -109, // ERR_ADDRESS_UNREACHABLE
  -118  // ERR_CONNECTION_TIMED_OUT
];

@Component
export struct WebLoginView {
  @Prop lang: Lang = 'zh';
  @Prop platform: string = '';
  onSaved: (cookie: string, nickname: string) => void = () => {};
  onCancel: () => void = () => {};

  @State statusText: string = '';
  @State busy: boolean = false;
  @State saved: boolean = false;
  @State loading: boolean = true;
  @State loadError: string = '';
  @State popupVisible: boolean = false;
  @State popupLoading: boolean = true;
  private controller: webview.WebviewController = new webview.WebviewController();
  private popupController: webview.WebviewController = new webview.WebviewController();
  private timerId: number = -1;
  private retryTimerId: number = -1;
  private retryCount: number = 0;
  private pageLoaded: boolean = false;
  private site: WebLoginSite | undefined = undefined;
  private lastFailedCredential: string = '';
  private lastFailedAt: number = 0;
  private lastValidateAt: number = 0;
  private backListener: BackListener = (): boolean => {
    if (this.popupVisible) {
      this.closePopup();
      return true;
    }
    return false;
  };

  aboutToAppear(): void {
    this.site = webLoginSite(this.platform);
    this.statusText = this.defaultStatusText();
    // 注意：不要调用 webview.WebviewController.setHttpDns()。
    // 在部分 ArkWeb 构建（含手机模拟器）上，它会在 app 进程里触发
    // "Mojo has not been initialized in this process" 的 SIGTRAP 崩溃，登录页一打开就闪退。
    backDispatcher.register(this.backListener);
    this.timerId = setInterval(() => {
      this.checkCredential(false);
    }, 2500);
  }

  aboutToDisappear(): void {
    backDispatcher.unregister(this.backListener);
    if (this.timerId >= 0) {
      clearInterval(this.timerId);
      this.timerId = -1;
    }
    this.clearRetryTimer();
  }

  private defaultStatusText(): string {
    return L10n.t('请在下方网页完成登录，会自动检测并保存', 'Sign in on the page below; the session is detected and saved automatically');
  }

  private clearRetryTimer(): void {
    if (this.retryTimerId >= 0) {
      clearTimeout(this.retryTimerId);
      this.retryTimerId = -1;
    }
  }

  private isTransientError(code: number): boolean {
    return TRANSIENT_ERROR_CODES.indexOf(code) >= 0;
  }

  private describeLoadError(code: number, info: string): string {
    const raw = info.length > 0 ? info : `${L10n.t('错误码', 'Error code')} ${code}`;
    if (code === -105) {
      return L10n.t(
        `域名解析失败（${raw}）。请检查网络、关闭私人 DNS / 代理后重试`,
        `DNS lookup failed (${raw}). Check your network, or turn off Private DNS / proxy and retry`
      );
    }
    if (code === -106 || code === -100 || code === -101 || code === -102 || code === -109) {
      return L10n.t(
        `无法连接服务器（${raw}）。请切换 Wi-Fi / 移动数据后重试`,
        `Cannot reach the server (${raw}). Switch Wi-Fi / mobile data and retry`
      );
    }
    if (code === -7 || code === -118) {
      return L10n.t(
        `连接超时（${raw}）。请检查网络后重试`,
        `Connection timed out (${raw}). Check your network and retry`
      );
    }
    return raw;
  }

  private handleMainFrameError(code: number, info: string, url: string): void {
    // 重定向 / 新导航会以 ERR_ABORTED 取消旧请求；页面已经加载过时更不应显示失败页
    if (code === ERR_ABORTED) {
      AppLog.info('weblogin', `ignore aborted main-frame request: ${url}`);
      return;
    }
    AppLog.warn('weblogin', `load error (${code}): ${info} url=${url} loaded=${this.pageLoaded}`);
    if (this.retryCount < MAX_AUTO_RETRY && this.isTransientError(code)) {
      this.retryCount++;
      this.loading = true;
      this.loadError = '';
      const attempt = this.retryCount;
      this.statusText = L10n.t(
        `网络异常，正在自动重试（${attempt}/${MAX_AUTO_RETRY}）…`,
        `Network issue, retrying automatically (${attempt}/${MAX_AUTO_RETRY})...`
      );
      this.clearRetryTimer();
      this.retryTimerId = setTimeout(() => {
        this.retryTimerId = -1;
        const site = this.site;
        if (site === undefined) {
          this.loading = false;
          return;
        }
        this.pageLoaded = false;
        try {
          this.controller.loadUrl(site.loginUrl);
        } catch (err) {
          this.loading = false;
          this.loadError = this.describeLoadError(code, info);
        }
      }, attempt * 1200);
      return;
    }
    this.loading = false;
    this.statusText = this.defaultStatusText();
    this.loadError = this.describeLoadError(code, info.length > 0 ? info : '');
  }

  private applyUserAgent(controller: webview.WebviewController): void {
    const site = this.site;
    if (site === undefined || site.userAgent.length === 0) {
      return;
    }
    try {
      controller.setCustomUserAgent(site.userAgent);
    } catch (err) {
      AppLog.warn('weblogin', `set user agent failed: ${(err as Error).message}`);
    }
  }

  private loginSrc(): string {
    const site = this.site;
    return site !== undefined ? site.loginUrl : 'about:blank';
  }

  private retryLoad(): void {
    const site = this.site;
    if (site === undefined) {
      return;
    }
    this.clearRetryTimer();
    this.retryCount = 0;
    this.pageLoaded = false;
    this.loadError = '';
    this.loading = true;
    this.statusText = this.defaultStatusText();
    try {
      this.controller.loadUrl(site.loginUrl);
    } catch (err) {
      this.loading = false;
      this.loadError = (err as Error).message;
    }
  }

  private closePopup(): void {
    this.popupVisible = false;
    try {
      this.popupController.loadUrl('about:blank');
    } catch (err) {
      // 弹窗 Web 尚未挂载时忽略
    }
    this.checkCredential(false);
  }

  private async injectAndCheck(): Promise<void> {
    const site = this.site;
    if (site !== undefined && site.injectedScript.length > 0) {
      try {
        await this.controller.runJavaScript(site.injectedScript);
      } catch (err) {
        // 页面尚未完成渲染时忽略
      }
    }
    this.checkCredential(false);
  }

  private async extractCredential(): Promise<string> {
    const site = this.site;
    if (site === undefined) {
      return '';
    }
    if (site.tokenScript.length > 0) {
      try {
        const token = (await this.controller.runJavaScript(site.tokenScript)).trim();
        if (token.length > 0) {
          return token;
        }
      } catch (err) {
        // 页面尚未加载出可执行脚本时忽略
      }
      if (site.tokenOnly) {
        return '';
      }
    }
    if (site.cookieHosts.length === 0) {
      return '';
    }
    const rawCookies: string[] = [];
    for (const host of site.cookieHosts) {
      try {
        const raw = webview.WebCookieManager.fetchCookieSync(`https://${host}/`);
        if (raw.length > 0) {
          rawCookies.push(raw);
        }
      } catch (err) {
        // 某个域暂时没有 Cookie 则跳过
      }
    }
    return buildCookieHeader(rawCookies, site.keepKeys);
  }

  private async checkCredential(manual: boolean): Promise<void> {
    if (this.busy || this.saved || this.site === undefined) {
      return;
    }
    let credential = '';
    try {
      credential = (await this.extractCredential()).trim();
    } catch (err) {
      credential = '';
    }
    if (credential.length === 0) {
      if (manual) {
        this.statusText = L10n.t('还没有提取到登录凭证，请先完成登录', 'No login credential found yet. Finish signing in first.');
      }
      return;
    }
    if (!manual) {
      if (!isPlausibleCredential(this.platform, credential)) {
        return;
      }
      const now = Date.now();
      if (credential === this.lastFailedCredential && now - this.lastFailedAt < 10000) {
        return;
      }
      if (now - this.lastValidateAt < 5000) {
        return;
      }
      this.lastValidateAt = now;
    }
    this.busy = true;
    this.statusText = L10n.t('正在验证登录凭证…', 'Verifying the login credential...');
    try {
      const result = await coreApi().verifyLoginCookie(this.platform, credential);
      if (result.ok) {
        this.saved = true;
        this.popupVisible = false;
        this.statusText = L10n.t('登录成功，正在保存…', 'Signed in. Saving...');
        this.onSaved(credential, result.nickname);
      } else {
        this.lastFailedCredential = credential;
        this.lastFailedAt = Date.now();
        this.statusText = L10n.t('未通过登录验证，请完成登录后再试', 'Login check did not pass. Complete sign-in and try again.');
      }
    } catch (err) {
      this.lastFailedCredential = credential;
      this.lastFailedAt = Date.now();
      const error = err as Error;
      this.statusText = error.message;
    } finally {
      this.busy = false;
    }
  }

  @Builder
  mainWeb() {
    Stack() {
      if (this.site !== undefined) {
        Web({ src: this.loginSrc(), controller: this.controller })
          .width('100%')
          .height('100%')
          .javaScriptAccess(true)
          .domStorageAccess(true)
          .mixedMode(MixedMode.All)
          .zoomAccess(true)
          .overviewModeAccess(true)
          .metaViewport(true)
          .multiWindowAccess(true)
          .onControllerAttached(() => {
            // src 已直接指向登录页，这里只设置桌面 UA，避免初始 about:blank 覆盖 loadUrl
            this.applyUserAgent(this.controller);
          })
          .onPageBegin(() => {
            this.loading = true;
            this.pageLoaded = false;
            this.loadError = '';
          })
          .onProgressChange((event) => {
            if (event.newProgress >= 100) {
              this.loading = false;
              this.pageLoaded = true;
            }
          })
          .onPageEnd(() => {
            this.loading = false;
            this.pageLoaded = true;
            this.retryCount = 0;
            this.loadError = '';
            this.statusText = this.defaultStatusText();
            this.injectAndCheck();
          })
          .onErrorReceive((event) => {
            if (!event.request.isMainFrame()) {
              return;
            }
            this.handleMainFrameError(
              event.error.getErrorCode(),
              event.error.getErrorInfo(),
              event.request.getRequestUrl()
            );
          })
          .onLoadIntercept((event) => {
            if (!event.data.isMainFrame()) {
              return false;
            }
            const lower = event.data.getRequestUrl().toLowerCase();
            if (lower.startsWith('http://') || lower.startsWith('https://') ||
              lower.startsWith('about:') || lower.startsWith('data:')) {
              return false;
            }
            this.statusText = L10n.t(
              '已拦截外部应用跳转，请使用网页内的扫码或验证码登录',
              'Blocked an external app link. Use QR code or verification code sign-in on the page.'
            );
            return true;
          })
          .onWindowNew((event) => {
            this.popupVisible = true;
            this.popupLoading = true;
            event.handler.setWebController(this.popupController);
          })
      }

      if (this.loading && this.loadError.length === 0) {
        Column() {
          LoadingProgress()
            .width(40)
            .height(40)
            .color($r('sys.color.brand'))
          Text(L10n.t('正在加载登录页…', 'Loading sign-in page...'))
            .fontSize(13)
            .fontColor($r('sys.color.font_secondary'))
            .margin({ top: 8 })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor($r('sys.color.background_secondary'))
      }

      if (this.loadError.length > 0) {
        Column() {
          SymbolGlyph($r('sys.symbol.exclamationmark_circle'))
            .fontSize(40)
            .fontColor([$r('sys.color.font_tertiary')])
            .margin({ bottom: 10 })
          Text(L10n.t('登录页加载失败', 'Failed to load sign-in page'))
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.font_primary'))
          Text(this.loadError)
            .fontSize(12)
            .fontColor($r('sys.color.font_secondary'))
            .textAlign(TextAlign.Center)
            .lineHeight(18)
            .margin({ top: 6 })
          Row() {
            Button(L10n.t('重试', 'Retry'))
              .height(36)
              .fontSize(13)
              .buttonStyle(ButtonStyleMode.EMPHASIZED)
              .onClick(() => {
                this.retryLoad();
              })
            Button(L10n.t('返回', 'Back'))
              .height(36)
              .fontSize(13)
              .buttonStyle(ButtonStyleMode.NORMAL)
              .margin({ left: 10 })
              .onClick(() => {
                this.onCancel();
              })
          }
          .margin({ top: 14 })
        }
        .width('100%')
        .height('100%')
        .padding(24)
        .justifyContent(FlexAlign.Center)
        .backgroundColor($r('sys.color.background_secondary'))
      }
    }
    .width('100%')
    .layoutWeight(1)
  }

  @Builder
  popupWindow() {
    Column() {
      Row() {
        Text(L10n.t('登录窗口', 'Sign-in window'))
          .layoutWeight(1)
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
        Button(L10n.t('关闭', 'Close'))
          .height(34)
          .fontSize(13)
          .buttonStyle(ButtonStyleMode.NORMAL)
          .onClick(() => {
            this.closePopup();
          })
      }
      .width('100%')
      .padding({ left: 16, right: 12, top: 8, bottom: 8 })
      .backgroundColor($r('sys.color.background_primary'))

      Stack() {
        Web({ src: 'about:blank', controller: this.popupController })
          .width('100%')
          .height('100%')
          .javaScriptAccess(true)
          .domStorageAccess(true)
          .mixedMode(MixedMode.All)
          .zoomAccess(true)
          .overviewModeAccess(true)
          .metaViewport(true)
          .multiWindowAccess(true)
          .onControllerAttached(() => {
            this.applyUserAgent(this.popupController);
          })
          .onPageBegin(() => {
            this.popupLoading = true;
          })
          .onPageEnd(() => {
            this.popupLoading = false;
            this.checkCredential(false);
          })
          .onWindowExit(() => {
            this.closePopup();
          })
          .onLoadIntercept((event) => {
            const lower = event.data.getRequestUrl().toLowerCase();
            if (lower.startsWith('http://') || lower.startsWith('https://') ||
              lower.startsWith('about:') || lower.startsWith('data:')) {
              return false;
            }
            return true;
          })

        if (this.popupLoading) {
          Column() {
            LoadingProgress()
              .width(36)
              .height(36)
              .color($r('sys.color.brand'))
          }
          .width('100%')
          .height('100%')
          .justifyContent(FlexAlign.Center)
          .backgroundColor($r('sys.color.background_secondary'))
        }
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('sys.color.background_secondary'))
    .visibility(this.popupVisible ? Visibility.Visible : Visibility.None)
    .zIndex(10)
  }

  build() {
    Stack() {
      Column() {
        Row() {
          Button(L10n.t('返回', 'Back'))
            .height(36)
            .fontSize(13)
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .onClick(() => {
              this.onCancel();
            })
          if (platformLogo(this.platform) !== undefined) {
            Image(platformLogo(this.platform))
              .width(24)
              .height(24)
              .objectFit(ImageFit.Contain)
              .margin({ left: 6 })
          }
          Text(`${platformLabel(this.platform)} ${L10n.t('网页登录', 'Web sign-in')}`)
            .layoutWeight(1)
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.font_primary'))
            .margin({ left: 6 })
          Button(L10n.t('提取并保存', 'Extract & Save'))
            .height(36)
            .fontSize(13)
            .buttonStyle(ButtonStyleMode.EMPHASIZED)
            .enabled(!this.busy)
            .onClick(() => {
              this.checkCredential(true);
            })
        }
        .width('100%')
        .padding({ left: 12, right: 12, top: 8, bottom: 8 })
        .backgroundColor($r('sys.color.background_primary'))

        if (this.statusText.length > 0) {
          Text(this.statusText)
            .width('100%')
            .fontSize(12)
            .fontColor($r('sys.color.font_secondary'))
            .padding({ left: 16, right: 16, top: 6, bottom: 6 })
            .backgroundColor($r('sys.color.background_primary'))
        }

        if (this.site !== undefined) {
          this.mainWeb()
        } else {
          Column() {
            Text(L10n.t('该平台暂不支持网页登录，请使用 Cookie 或账号密码登录。', 'Web sign-in is not available for this provider. Use cookie or password sign-in.'))
              .fontSize(14)
              .fontColor($r('sys.color.font_secondary'))
              .textAlign(TextAlign.Center)
          }
          .width('100%')
          .layoutWeight(1)
          .padding(32)
          .justifyContent(FlexAlign.Center)
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor($r('sys.color.background_secondary'))

      this.popupWindow()
    }
    .width('100%')
    .height('100%')
  }
}
