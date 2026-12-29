import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';

export class PreferenceKeys {
  static readonly LANG: string = 'lang';
  static readonly ACCOUNTS: string = 'accounts';
  static readonly DOWNLOAD_SETTINGS: string = 'download_settings';
  static readonly DOWNLOAD_TASKS: string = 'download_tasks';
  static readonly BOOKMARKS: string = 'bookmarks_v1';
  static readonly RESOLVE_HISTORY: string = 'resolve_history_v1';
  static readonly DIAG_HISTORY: string = 'diag_history_v1';
  static readonly UPDATE_NOTIFIED: string = 'update_notified_version';
  static readonly UPDATE_IGNORED: string = 'update_ignored_version';
  static readonly ONBOARDED: string = 'onboarding_done';
  static readonly DRIVE_HIDE_UNLOGGED: string = 'drive_hide_unlogged';
}

export class PreferencesStore {
  private static store: preferences.Preferences | null = null;

  static init(context: common.Context): void {
    PreferencesStore.store = preferences.getPreferencesSync(context, { name: 'shiyun_prefs' });
  }

  static getString(key: string, fallback: string): string {
    const store = PreferencesStore.store;
    if (!store) {
      return fallback;
    }
    const value = store.getSync(key, fallback);
    return typeof value === 'string' ? value : fallback;
  }

  static putString(key: string, value: string): void {
    const store = PreferencesStore.store;
    if (!store) {
      return;
    }
    store.putSync(key, value);
    store.flush().catch((err: Error) => {
      console.error(`[Shiyun] preferences flush failed: ${err.message}`);
    });
  }
}
