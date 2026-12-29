import { L10n } from '../common/L10n';
import { platformLabel } from '../common/Providers';
import { detectLink } from '../core/LinkDetector';
import { PreferenceKeys, PreferencesStore } from './PreferencesStore';

/** 解析页收藏的链接（对应 Android 网盘书签 / iOS SavedBookmark）。 */
export interface SavedBookmark {
  id: string;
  link: string;
  pwd: string;
  title: string;
  platform: string;
  homePinned: boolean;
  createdAt: number;
}

/** 解析历史条目（与 Android ResolveHistoryStore 对齐，最多保留 15 条）。 */
export interface ResolveHistoryEntry {
  link: string;
  pwd: string;
  label: string;
  platform: string;
  ts: number;
}

const MAX_HISTORY: number = 15;

function normalize(value: string): string {
  return (value ?? '').trim();
}

function inferPlatform(link: string): string {
  const parsed = detectLink(link);
  return parsed !== null ? parsed.platform : '';
}

function inferLabel(link: string): string {
  const parsed = detectLink(link);
  if (parsed === null) {
    return L10n.t('链接', 'Link');
  }
  return platformLabel(parsed.platform);
}

export class ResolveStore {
  static loadBookmarks(): SavedBookmark[] {
    const raw = PreferencesStore.getString(PreferenceKeys.BOOKMARKS, '');
    if (raw.length === 0) {
      return [];
    }
    try {
      const parsed = JSON.parse(raw) as SavedBookmark[];
      if (!Array.isArray(parsed)) {
        return [];
      }
      const result: SavedBookmark[] = [];
      for (const item of parsed) {
        const link = normalize(item.link);
        if (link.length === 0) {
          continue;
        }
        result.push({
          id: item.id && item.id.length > 0 ? item.id : `bm-${Date.now()}-${result.length}`,
          link: link,
          pwd: normalize(item.pwd),
          title: normalize(item.title),
          platform: normalize(item.platform),
          homePinned: item.homePinned === true,
          createdAt: typeof item.createdAt === 'number' ? item.createdAt : Date.now()
        });
      }
      return result;
    } catch (err) {
      return [];
    }
  }

  static saveBookmarks(items: SavedBookmark[]): void {
    PreferencesStore.putString(PreferenceKeys.BOOKMARKS, JSON.stringify(items));
  }

  static isBookmarked(link: string): boolean {
    const target = normalize(link);
    if (target.length === 0) {
      return false;
    }
    return ResolveStore.loadBookmarks().some((item: SavedBookmark) => item.link === target);
  }

  /** 已收藏则移除，未收藏则新增；返回操作后是否处于已收藏状态。 */
  static toggleBookmark(link: string, pwd: string, title: string, platform: string): boolean {
    const target = normalize(link);
    if (target.length === 0) {
      return false;
    }
    const items = ResolveStore.loadBookmarks();
    const existingIndex = items.findIndex((item: SavedBookmark) => item.link === target);
    if (existingIndex >= 0) {
      items.splice(existingIndex, 1);
      ResolveStore.saveBookmarks(items);
      return false;
    }
    const inferredPlatform = normalize(platform).length > 0 ? normalize(platform) : inferPlatform(target);
    let displayTitle = normalize(title);
    if (displayTitle.length === 0) {
      displayTitle = inferredPlatform.length > 0 ? platformLabel(inferredPlatform) : L10n.t('链接', 'Link');
    }
    const bookmark: SavedBookmark = {
      id: `bm-${Date.now()}-${Math.floor(Math.random() * 100000)}`,
      link: target,
      pwd: normalize(pwd),
      title: displayTitle,
      platform: inferredPlatform,
      homePinned: false,
      createdAt: Date.now()
    };
    items.unshift(bookmark);
    ResolveStore.saveBookmarks(items);
    return true;
  }

  static removeBookmark(id: string): void {
    const items = ResolveStore.loadBookmarks().filter((item: SavedBookmark) => item.id !== id);
    ResolveStore.saveBookmarks(items);
  }

  static toggleHomePinned(id: string): boolean {
    const items = ResolveStore.loadBookmarks();
    let pinned = false;
    for (const item of items) {
      if (item.id === id) {
        item.homePinned = !item.homePinned;
        pinned = item.homePinned;
        break;
      }
    }
    ResolveStore.saveBookmarks(items);
    return pinned;
  }

  /** 解析成功后把收藏标题更新为解析到的首个条目名，便于辨认。 */
  static updateBookmarkTitle(link: string, title: string): void {
    const target = normalize(link);
    const nextTitle = normalize(title);
    if (target.length === 0 || nextTitle.length === 0) {
      return;
    }
    const items = ResolveStore.loadBookmarks();
    let changed = false;
    for (const item of items) {
      if (item.link === target && item.title !== nextTitle) {
        item.title = nextTitle;
        changed = true;
        break;
      }
    }
    if (changed) {
      ResolveStore.saveBookmarks(items);
    }
  }

  static loadHistory(): ResolveHistoryEntry[] {
    const raw = PreferencesStore.getString(PreferenceKeys.RESOLVE_HISTORY, '');
    if (raw.length === 0) {
      return [];
    }
    try {
      const parsed = JSON.parse(raw) as ResolveHistoryEntry[];
      if (!Array.isArray(parsed)) {
        return [];
      }
      const result: ResolveHistoryEntry[] = [];
      for (const item of parsed) {
        const link = normalize(item.link);
        if (link.length === 0) {
          continue;
        }
        result.push({
          link: link,
          pwd: normalize(item.pwd),
          label: normalize(item.label).length > 0 ? normalize(item.label) : inferLabel(link),
          platform: normalize(item.platform).length > 0 ? normalize(item.platform) : inferPlatform(link),
          ts: typeof item.ts === 'number' ? item.ts : 0
        });
      }
      return result.slice(0, MAX_HISTORY);
    } catch (err) {
      return [];
    }
  }

  static recordHistory(link: string, pwd: string): ResolveHistoryEntry[] {
    const target = normalize(link);
    if (target.length === 0) {
      return ResolveStore.loadHistory();
    }
    const platform = inferPlatform(target);
    const entry: ResolveHistoryEntry = {
      link: target,
      pwd: normalize(pwd),
      label: platform.length > 0 ? platformLabel(platform) : L10n.t('链接', 'Link'),
      platform: platform,
      ts: Date.now()
    };
    const existing = ResolveStore.loadHistory().filter((item: ResolveHistoryEntry) => item.link !== target);
    const updated: ResolveHistoryEntry[] = [entry];
    for (const item of existing) {
      updated.push(item);
    }
    const limited = updated.slice(0, MAX_HISTORY);
    PreferencesStore.putString(PreferenceKeys.RESOLVE_HISTORY, JSON.stringify(limited));
    return limited;
  }

  static removeHistory(link: string): ResolveHistoryEntry[] {
    const target = normalize(link);
    const updated = ResolveStore.loadHistory().filter((item: ResolveHistoryEntry) => item.link !== target);
    PreferencesStore.putString(PreferenceKeys.RESOLVE_HISTORY, JSON.stringify(updated));
    return updated;
  }

  static clearHistory(): void {
    PreferencesStore.putString(PreferenceKeys.RESOLVE_HISTORY, '[]');
  }

  static replaceHistory(entries: ResolveHistoryEntry[]): void {
    const limited: ResolveHistoryEntry[] = [];
    for (const item of entries) {
      const link = normalize(item.link);
      if (link.length === 0) {
        continue;
      }
      limited.push({
        link: link,
        pwd: normalize(item.pwd),
        label: normalize(item.label).length > 0 ? normalize(item.label) : inferLabel(link),
        platform: normalize(item.platform).length > 0 ? normalize(item.platform) : inferPlatform(link),
        ts: typeof item.ts === 'number' ? item.ts : Date.now()
      });
      if (limited.length >= MAX_HISTORY) {
        break;
      }
    }
    PreferencesStore.putString(PreferenceKeys.RESOLVE_HISTORY, JSON.stringify(limited));
  }
}
