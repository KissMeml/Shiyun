import { promptAction, SymbolGlyphModifier } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { AppLog } from '../common/AppLog';
import { backDispatcher } from '../common/BackDispatcher';
import { DeepLinkPayload, DeepLinkStore } from '../common/DeepLink';
import { L10n, Lang, parseLang } from '../common/L10n';
import { platformLabel } from '../common/Providers';
import { applyGithubMirror, loadDownloadSettings } from '../data/DownloadSettingsStore';
import { PreferenceKeys, PreferencesStore } from '../data/PreferencesStore';
import { DownloadListener, downloadService } from '../service/DownloadService';
import { CURRENT_VERSION, UpdateChecker, UpdateCheckResult, UpdateInfo } from '../service/UpdateChecker';
import { createResolvedItem, DownloadTask, ResolvedItem } from '../model/Models';
import { AccountsView } from '../view/AccountsView';
import { DownloadsView } from '../view/DownloadsView';
import { DriveBrowserPage, DriveView } from '../view/DriveView';
import { OnboardingView } from '../view/OnboardingView';
import { ResolveView } from '../view/ResolveView';
import { SettingsView } from '../view/SettingsView';
import { SplashOverlay } from '../view/SplashOverlay';
import { UpdateDialogView } from '../view/UpdateDialog';


function tabSymbol(icon: Resource): TabBarSymbol {
  return {
    normal: new SymbolGlyphModifier(icon),
    selected: new SymbolGlyphModifier(icon)
  };
}

@Entry
@Component
struct Index {
  @State currentIndex: number = 0;
  @State lang: Lang = 'zh';
  @State tasks: DownloadTask[] = [];
  @State accountVersion: number = 0;
  @State isWide: boolean = false;
  @State showSplash: boolean = true;
  @State showOnboarding: boolean = false;
  @State showUpdateDialog: boolean = false;
  @State updateDownloading: boolean = false;
  @State updateInfo: UpdateInfo = {
    version: '',
    tag: '',
    pageUrl: '',
    notes: '',
    hapUrl: '',
    hapName: '',
    hapSize: 0
  };
  private rootStack: NavPathStack = new NavPathStack();
  private tabsController: TabsController = new TabsController();

  private taskListener: DownloadListener = (tasks: DownloadTask[]) => {
    this.tasks = tasks;
  };

  private deepLinkListener: (payload: DeepLinkPayload) => void = (payload: DeepLinkPayload) => {
    this.currentIndex = 0;
  };

  aboutToAppear(): void {
    this.lang = parseLang(PreferencesStore.getString(PreferenceKeys.LANG, 'zh'));
    L10n.setLang(this.lang);
    downloadService().addListener(this.taskListener);
    DeepLinkStore.addListener(this.deepLinkListener);
    if (DeepLinkStore.hasPending()) {
      this.currentIndex = 0;
    }
    // 首次启动（未完成引导）在开屏后展示 6 页引导；否则开屏结束后直接做自动更新检查
    this.showOnboarding = PreferencesStore.getString(PreferenceKeys.ONBOARDED, '') !== '1';
  }

  private onSplashFinished(): void {
    this.showSplash = false;
    if (!this.showOnboarding) {
      this.scheduleAutoCheck();
    }
  }

  private onOnboardingFinished(): void {
    this.showOnboarding = false;
    PreferencesStore.putString(PreferenceKeys.ONBOARDED, '1');
    AppLog.info('onboarding', 'finished');
    this.scheduleAutoCheck();
  }

  private scheduleAutoCheck(): void {
    setTimeout(() => {
      this.autoCheckUpdate();
    }, 300);
  }

  aboutToDisappear(): void {
    downloadService().removeListener(this.taskListener);
    DeepLinkStore.removeListener(this.deepLinkListener);
  }

  /** 系统返回键：先交给已注册的拦截层（如全屏预览）消费，未消费时保持系统默认行为。 */
  onBackPress(): boolean {
    return backDispatcher.dispatch();
  }

  private openUpdateUrl(url: string): void {
    try {
      const context = getContext(this) as common.UIAbilityContext;
      UpdateChecker.openUrl(context, url).catch((err: Error) => {
        promptAction.showToast({ message: err.message });
      });
    } catch (err) {
      const error = err as Error;
      promptAction.showToast({ message: error.message });
    }
  }

  private async autoCheckUpdate(): Promise<void> {
    try {
      const result: UpdateCheckResult = await UpdateChecker.check();
      AppLog.info('update', `auto check: ${result.status}${result.info !== undefined ? ` v${result.info.version}` : ''}`);
      if (result.status !== 'update' || result.info === undefined) {
        return;
      }
      const info = result.info;
      const ignored = PreferencesStore.getString(PreferenceKeys.UPDATE_IGNORED, '');
      if (ignored === info.version) {
        return;
      }
      // 「稍后」不落盘，下次启动会再次提醒；只有「忽略本次」写入 UPDATE_IGNORED
      this.updateInfo = info;
      this.showUpdateDialog = true;
    } catch (err) {
      AppLog.warn('update', 'auto check failed');
    }
  }

  private async downloadUpdatePackage(): Promise<void> {
    if (this.updateDownloading || this.updateInfo.hapUrl.length === 0) {
      return;
    }
    this.updateDownloading = true;
    try {
      const settings = loadDownloadSettings();
      const url = applyGithubMirror(this.updateInfo.hapUrl, settings.githubMirror);
      const name = this.updateInfo.hapName.length > 0
        ? this.updateInfo.hapName
        : `Shiyun-${this.updateInfo.version}.hap`;
      const item = createResolvedItem(`update-${Date.now()}`, name, url, 'direct');
      await downloadService().start(item);
      AppLog.info('update', `downloaded update asset ${name}`);
      promptAction.showToast({
        message: L10n.t('更新包已加入下载列表，可在「下载」页导出', 'Update package added to Downloads')
      });
      this.showUpdateDialog = false;
    } catch (err) {
      const error = err as Error;
      promptAction.showToast({
        message: L10n.t(`下载更新包失败：${error.message}`, `Failed to download update: ${error.message}`)
      });
    } finally {
      this.updateDownloading = false;
    }
  }

  private ignoreUpdate(): void {
    if (this.updateInfo.version.length > 0) {
      PreferencesStore.putString(PreferenceKeys.UPDATE_IGNORED, this.updateInfo.version);
      AppLog.info('update', `ignored v${this.updateInfo.version}`);
      promptAction.showToast({
        message: L10n.t(`已忽略 v${this.updateInfo.version}，可在设置中手动检查更新`, `Ignored v${this.updateInfo.version}; check manually in Settings`)
      });
    }
    this.showUpdateDialog = false;
  }

  private changeLang(lang: Lang): void {
    L10n.setLang(lang);
    this.lang = lang;
    PreferencesStore.putString(PreferenceKeys.LANG, lang);
  }

  private async downloadItem(item: ResolvedItem, name: string = ''): Promise<void> {
    try {
      await downloadService().start(item, name);
      promptAction.showToast({ message: L10n.t('已加入下载列表', 'Added to downloads') });
    } catch (err) {
      const error = err as Error;
      promptAction.showToast({ message: error.message });
    }
  }

  private async pauseTask(id: string): Promise<void> {
    try {
      await downloadService().suspend(id);
    } catch (err) {
      const error = err as Error;
      promptAction.showToast({ message: error.message });
    }
  }

  private async resumeTask(id: string): Promise<void> {
    try {
      await downloadService().resume(id);
    } catch (err) {
      const error = err as Error;
      promptAction.showToast({ message: error.message });
    }
  }

  private async addManualDownload(url: string, name: string): Promise<void> {
    await downloadService().addManual(url, name);
    promptAction.showToast({ message: L10n.t('已加入下载列表', 'Added to downloads') });
  }

  private async renameTask(id: string, newName: string): Promise<void> {
    const updated = await downloadService().renameCompletedTask(id, newName);
    promptAction.showToast({
      message: L10n.t(`已重命名为 ${updated}`, `Renamed to ${updated}`)
    });
  }

  private async retryTask(id: string): Promise<void> {
    try {
      await downloadService().retry(id);
    } catch (err) {
      const error = err as Error;
      promptAction.showToast({ message: error.message });
    }
  }

  private async exportTask(id: string): Promise<void> {
    try {
      const uri = await downloadService().exportToUserStorage(id);
      if (uri.length > 0) {
        promptAction.showToast({ message: L10n.t('已导出', 'Exported') });
      }
    } catch (err) {
      const error = err as Error;
      promptAction.showToast({ message: error.message });
    }
  }

  private openAccounts(platform: string): void {
    this.rootStack.pushPath({ name: 'accounts', param: platform });
  }

  private openBrowser(platform: string): void {
    this.rootStack.pushPath({ name: 'browser', param: platform });
  }

  private async removeTask(id: string, deleteFile: boolean): Promise<void> {
    try {
      await downloadService().remove(id, deleteFile);
    } catch (err) {
      const error = err as Error;
      promptAction.showToast({ message: error.message });
    }
  }

  private async openLocalTask(id: string): Promise<void> {
    try {
      await downloadService().openLocalFile(id);
    } catch (err) {
      const error = err as Error;
      promptAction.showToast({ message: error.message });
    }
  }

  @Builder
  rootPageMap(name: string, param: Object) {
    if (name === 'accounts') {
      NavDestination() {
        AccountsView({
          lang: this.lang,
          showHeader: false,
          isWide: this.isWide,
          initialPlatform: param as string,
          onChanged: () => {
            this.accountVersion++;
          },
          onLoginDone: () => {
            this.rootStack.pop();
          }
        })
      }
      .title((param as string).length > 0
        ? L10n.t(`${platformLabel(param as string)} 登录`, `${platformLabel(param as string)} sign-in`)
        : L10n.t('账号管理', 'Accounts'))
      .onBackPressed(() => {
        return backDispatcher.dispatch();
      })
    } else if (name === 'browser') {
      NavDestination() {
        DriveBrowserPage({
          lang: this.lang,
          platform: param as string,
          accountVersion: this.accountVersion,
          onDownload: (item: ResolvedItem) => {
            this.downloadItem(item);
          },
          onAddAccount: (platform: string) => {
            this.openAccounts(platform);
          },
          onManageAccounts: () => {
            this.openAccounts('');
          },
          onChanged: () => {
            this.accountVersion++;
          }
        })
      }
      .title(platformLabel(param as string))
      .onBackPressed(() => {
        return backDispatcher.dispatch();
      })
    }
  }

  @Builder
  resolveTab() {
    ResolveView({
      lang: this.lang,
      isWide: this.isWide,
      active: this.currentIndex === 0,
      onDownload: (item: ResolvedItem, name: string) => {
        this.downloadItem(item, name);
      },
      onSwitchToDownloads: () => {
        this.currentIndex = 2;
      }
    })
  }

  @Builder
  driveTab() {
    DriveView({
      lang: this.lang,
      isWide: this.isWide,
      accountVersion: this.accountVersion,
      onDownload: (item: ResolvedItem) => {
        this.downloadItem(item);
      },
      onOpenAccounts: (platform: string) => {
        this.openAccounts(platform);
      },
      onOpenBrowser: (platform: string) => {
        this.openBrowser(platform);
      }
    })
  }

  @Builder
  downloadsTab() {
    DownloadsView({
      lang: this.lang,
      isWide: this.isWide,
      // @Link 双向绑定：保持 @Observed 任务对象身份，任务卡才能原地刷新而不重建
      tasks: $tasks,
      onPause: (id: string) => {
        this.pauseTask(id);
      },
      onResume: (id: string) => {
        this.resumeTask(id);
      },
      onRetry: (id: string) => {
        this.retryTask(id);
      },
      onAddManual: (url: string, name: string): Promise<void> => {
        return this.addManualDownload(url, name);
      },
      onRename: (id: string, newName: string): Promise<void> => {
        return this.renameTask(id, newName);
      },
      onExport: (id: string) => {
        this.exportTask(id);
      },
      onOpenLocal: (id: string) => {
        this.openLocalTask(id);
      },
      onRemove: (id: string, deleteFile: boolean) => {
        this.removeTask(id, deleteFile);
      }
    })
  }

  @Builder
  settingsTab() {
    SettingsView({
      lang: this.lang,
      isWide: this.isWide,
      onLangChange: (lang: Lang) => {
        this.changeLang(lang);
      },
      onDataRestored: () => {
        this.accountVersion++;
      }
    })
  }

  @Builder
  railItem(icon: Resource, title: string, index: number) {
    Column() {
      SymbolGlyph(icon)
        .fontSize(24)
        .fontColor([this.currentIndex === index ? $r('sys.color.brand') : $r('sys.color.font_secondary')])
        .scale({
          x: this.currentIndex === index ? 1.08 : 1,
          y: this.currentIndex === index ? 1.08 : 1
        })
        .animation({ duration: 180, curve: Curve.Friction })
      Text(title)
        .fontSize(12)
        .fontWeight(this.currentIndex === index ? FontWeight.Medium : FontWeight.Regular)
        .fontColor(this.currentIndex === index ? $r('sys.color.brand') : $r('sys.color.font_secondary'))
        .margin({ top: 4 })
    }
    .width(72)
    .height(64)
    .justifyContent(FlexAlign.Center)
    .backgroundColor(this.currentIndex === index ? $r('sys.color.comp_background_tertiary') : Color.Transparent)
    .borderRadius(16)
    .margin({ top: 8 })
    .animation({ duration: 200, curve: Curve.EaseOut })
  }

  @Builder
  wideTabs() {
    Tabs({ barPosition: BarPosition.Start, index: this.currentIndex }) {
      TabContent() {
        this.resolveTab()
      }
      .tabBar(this.railItem($r('sys.symbol.magnifyingglass'), L10n.t('解析', 'Resolve'), 0))

      TabContent() {
        this.driveTab()
      }
      .tabBar(this.railItem($r('sys.symbol.folder'), L10n.t('网盘', 'Drive'), 1))

      TabContent() {
        this.downloadsTab()
      }
      .tabBar(this.railItem($r('sys.symbol.arrow_down_circle'), L10n.t('下载', 'Downloads'), 2))

      TabContent() {
        this.settingsTab()
      }
      .tabBar(this.railItem($r('sys.symbol.gearshape'), L10n.t('设置', 'Settings'), 3))
    }
    .vertical(true)
    .animationDuration(220)
    .barWidth(92)
    .barHeight('100%')
    .barBackgroundColor($r('sys.color.background_primary'))
    .onChange((index: number) => {
      this.currentIndex = index;
    })
    .width('100%')
    .height('100%')
    .backgroundColor($r('sys.color.background_secondary'))
  }

  private switchTab(index: number): void {
    // 点击 Dock 时若正停留在压栈子页（网盘浏览 / 账号管理 / 网页登录），先回到主标签页
    if (this.rootStack.size() > 0) {
      this.rootStack.clear();
    }
    if (this.currentIndex === index) {
      return;
    }
    this.currentIndex = index;
    this.tabsController.changeIndex(index);
  }

  @Builder
  narrowTabs() {
    Tabs({ barPosition: BarPosition.End, index: this.currentIndex, controller: this.tabsController }) {
      TabContent() {
        this.resolveTab()
      }

      TabContent() {
        this.driveTab()
      }

      TabContent() {
        this.downloadsTab()
      }

      TabContent() {
        this.settingsTab()
      }
    }
    .barHeight(0)
    .animationDuration(220)
    .onChange((index: number) => {
      this.currentIndex = index;
    })
    .width('100%')
    .height('100%')
    .backgroundColor($r('sys.color.background_secondary'))
  }

  @Builder
  dockItem(icon: Resource, title: string, index: number) {
    Column() {
      SymbolGlyph(icon)
        .fontSize(22)
        .fontColor([this.currentIndex === index ? $r('sys.color.brand') : $r('sys.color.font_secondary')])
        .scale({
          x: this.currentIndex === index ? 1.08 : 1,
          y: this.currentIndex === index ? 1.08 : 1
        })
        .animation({ duration: 180, curve: Curve.Friction })
      Text(title)
        .fontSize(11)
        .fontWeight(this.currentIndex === index ? FontWeight.Medium : FontWeight.Regular)
        .fontColor(this.currentIndex === index ? $r('sys.color.brand') : $r('sys.color.font_secondary'))
        .margin({ top: 3 })
        .maxLines(1)
    }
    .layoutWeight(1)
    .height(54)
    .justifyContent(FlexAlign.Center)
    .borderRadius(27)
    .backgroundColor(this.currentIndex === index ? $r('sys.color.comp_background_tertiary') : Color.Transparent)
    .animation({ duration: 200, curve: Curve.EaseOut })
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.94 })
    .onClick(() => {
      this.switchTab(index);
    })
  }

  /** 窄屏悬浮 Dock：浮在内容底部，导航压栈页（网盘浏览 / 账号管理）上方只占内容区，Dock 常驻可见。 */
  @Builder
  dockBar() {
    Row({ space: 4 }) {
      this.dockItem($r('sys.symbol.magnifyingglass'), L10n.t('解析', 'Resolve'), 0)
      this.dockItem($r('sys.symbol.folder'), L10n.t('网盘', 'Drive'), 1)
      this.dockItem($r('sys.symbol.arrow_down_circle'), L10n.t('下载', 'Downloads'), 2)
      this.dockItem($r('sys.symbol.gearshape'), L10n.t('设置', 'Settings'), 3)
    }
    .width('92%')
    .height(62)
    .padding({ left: 6, right: 6 })
    .borderRadius(31)
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .border({ width: 1, color: $r('sys.color.comp_divider') })
    .shadow({ radius: 18, color: '#26000000', offsetX: 0, offsetY: 6 })
    .margin({ top: 4, bottom: 10 })
  }

  build() {
    Stack() {
      // 以语言为 key 重建整棵主界面：切换语言后让所有 L10n.t 文案（含 Tab 标题、分类胶囊）立即刷新
      ForEach([this.lang], (langKey: Lang) => {
        Column() {
          Navigation(this.rootStack) {
            if (this.isWide) {
              this.wideTabs()
            } else {
              this.narrowTabs()
            }
          }
          .hideTitleBar(true)
          .mode(NavigationMode.Stack)
          .navDestination(this.rootPageMap)
          .onAreaChange((oldValue: Area, newValue: Area) => {
            const width = parseFloat(newValue.width.toString());
            if (!Number.isNaN(width)) {
              this.isWide = width >= 600;
            }
          })
          .width('100%')
          .layoutWeight(1)
          .backgroundColor($r('sys.color.background_secondary'))

          if (!this.isWide) {
            this.dockBar()
          }
        }
        .width('100%')
        .height('100%')
        .alignItems(HorizontalAlign.Center)
        .backgroundColor($r('sys.color.background_secondary'))
      }, (langKey: Lang) => `nav-${langKey}`)

      if (this.showOnboarding) {
        OnboardingView({
          onFinish: () => {
            this.onOnboardingFinished();
          }
        })
          .width('100%')
          .height('100%')
          .zIndex(90)
      }

      if (this.showSplash) {
        SplashOverlay({
          onFinished: () => {
            this.onSplashFinished();
          }
        })
          .width('100%')
          .height('100%')
          .zIndex(100)
      }

      if (this.showUpdateDialog) {
        UpdateDialogView({
          version: this.updateInfo.version,
          currentVersion: CURRENT_VERSION,
          notes: this.updateInfo.notes,
          pageUrl: this.updateInfo.pageUrl,
          hasHap: this.updateInfo.hapUrl.length > 0,
          downloading: this.updateDownloading,
          onDownload: () => {
            this.downloadUpdatePackage();
          },
          onOpenPage: () => {
            this.openUpdateUrl(this.updateInfo.pageUrl);
          },
          onLater: () => {
            this.showUpdateDialog = false;
          },
          onIgnore: () => {
            this.ignoreUpdate();
          }
        })
          .width('100%')
          .height('100%')
          .zIndex(120)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('sys.color.background_secondary'))
  }
}
