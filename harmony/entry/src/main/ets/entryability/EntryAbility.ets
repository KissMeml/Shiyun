import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { PreferencesStore } from '../data/PreferencesStore';
import { AppLog } from '../common/AppLog';
import { DeepLinkStore } from '../common/DeepLink';
import { initDownloadService } from '../service/DownloadService';

const DOMAIN: number = 0x0001;
const TAG: string = 'Shiyun';

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    PreferencesStore.init(this.context);
    AppLog.info('app', 'EntryAbility onCreate');
    initDownloadService(this.context);
    DeepLinkStore.handleWant(want);
    hilog.info(DOMAIN, TAG, 'Shiyun ability onCreate');
  }

  onNewWant(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    AppLog.info('app', 'EntryAbility onNewWant');
    DeepLinkStore.handleWant(want);
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, TAG, 'Failed to load content: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, TAG, 'Shiyun content loaded');
    });
  }
}
