import { common } from '@kit.AbilityKit';
import { http } from '@kit.NetworkKit';
import { L10n } from '../common/L10n';
import { applyGithubMirror, loadDownloadSettings } from '../data/DownloadSettingsStore';

export const CURRENT_VERSION: string = '1.4.46';
const LATEST_RELEASE_API: string = 'https://api.github.com/repos/KissMeml/Shiyun/releases/latest';
const RELEASES_PAGE: string = 'https://github.com/KissMeml/Shiyun/releases';

interface GithubAsset {
  name?: string;
  browser_download_url?: string;
  size?: number;
}

interface GithubRelease {
  tag_name?: string;
  html_url?: string;
  body?: string;
  assets?: GithubAsset[];
}

export interface UpdateInfo {
  version: string;
  tag: string;
  pageUrl: string;
  notes: string;
  hapUrl: string;
  hapName: string;
  hapSize: number;
}

export interface UpdateCheckResult {
  status: string;
  info?: UpdateInfo;
  message: string;
}

function parseVersionParts(raw: string): number[] {
  const trimmed = raw.trim().replace(/^[vV]/, '');
  const parts: number[] = [];
  for (const piece of trimmed.split('.')) {
    let digits = '';
    for (let i = 0; i < piece.length; i++) {
      const ch = piece.charAt(i);
      if (ch >= '0' && ch <= '9') {
        digits += ch;
      } else {
        break;
      }
    }
    parts.push(digits.length > 0 ? Number.parseInt(digits, 10) : 0);
  }
  return parts;
}

export function compareVersions(candidate: string, current: string): number {
  const a = parseVersionParts(candidate);
  const b = parseVersionParts(current);
  const count = Math.max(a.length, b.length);
  for (let i = 0; i < count; i++) {
    const x = i < a.length ? a[i] : 0;
    const y = i < b.length ? b[i] : 0;
    if (x !== y) {
      return x > y ? 1 : -1;
    }
  }
  return 0;
}

function trimNotes(raw: string): string {
  const text = (raw ?? '').trim();
  if (text.length <= 6000) {
    return text;
  }
  return `${text.substring(0, 6000)}…`;
}

export class UpdateChecker {
  static async check(): Promise<UpdateCheckResult> {
    const mirror = loadDownloadSettings().githubMirror;
    const candidates: string[] = [LATEST_RELEASE_API];
    if (mirror.length > 0) {
      const mirrored = applyGithubMirror(LATEST_RELEASE_API, mirror);
      if (mirrored !== LATEST_RELEASE_API) {
        candidates.push(mirrored);
      }
    }
    let release: GithubRelease | null = null;
    let lastError = '';
    for (const url of candidates) {
      const request = http.createHttp();
      try {
        const response = await request.request(url, {
          method: http.RequestMethod.GET,
          header: {
            'Accept': 'application/vnd.github+json',
            'User-Agent': `Shiyun-Harmony/${CURRENT_VERSION}`
          },
          expectDataType: http.HttpDataType.STRING,
          connectTimeout: 8000,
          readTimeout: 10000,
          usingCache: false
        });
        if (response.responseCode < 200 || response.responseCode >= 300) {
          lastError = `HTTP ${response.responseCode}`;
          continue;
        }
        const text = typeof response.result === 'string' ? response.result : JSON.stringify(response.result);
        const parsed = JSON.parse(text) as GithubRelease;
        if (parsed && parsed.tag_name && parsed.tag_name.trim().length > 0) {
          release = parsed;
          break;
        }
        lastError = L10n.t('响应缺少版本信息', 'Response has no tag_name');
      } catch (err) {
        const error = err as Error;
        lastError = error.message;
      } finally {
        request.destroy();
      }
    }
    if (release === null) {
      return {
        status: 'failed',
        message: L10n.t(
          `检查更新失败，请检查网络${lastError.length > 0 ? `（${lastError}）` : ''}`,
          `Update check failed; check your network${lastError.length > 0 ? ` (${lastError})` : ''}`
        )
      };
    }
    const tag = (release.tag_name ?? '').trim();
    const version = tag.replace(/^[vV]/, '');
    const pageUrl = (release.html_url ?? '').length > 0 ? release.html_url! : RELEASES_PAGE;
    if (compareVersions(version, CURRENT_VERSION) <= 0) {
      return {
        status: 'uptodate',
        message: L10n.t(
          `当前已是最新版本（v${CURRENT_VERSION}）`,
          `You are up to date (v${CURRENT_VERSION})`
        )
      };
    }
    let hapUrl = '';
    let hapName = '';
    let hapSize = 0;
    let fallbackUrl = '';
    let fallbackName = '';
    let fallbackSize = 0;
    if (Array.isArray(release.assets)) {
      for (const asset of release.assets) {
        const name = asset.name ?? '';
        const url = asset.browser_download_url ?? '';
        if (name.length === 0 || url.length === 0) {
          continue;
        }
        const lower = name.toLowerCase();
        if (!lower.endsWith('.hap')) {
          continue;
        }
        if (lower.indexOf('harmony') >= 0 || lower.indexOf('ohos') >= 0) {
          hapUrl = url;
          hapName = name;
          hapSize = typeof asset.size === 'number' ? asset.size : 0;
          break;
        }
        if (fallbackUrl.length === 0) {
          fallbackUrl = url;
          fallbackName = name;
          fallbackSize = typeof asset.size === 'number' ? asset.size : 0;
        }
      }
    }
    if (hapUrl.length === 0 && fallbackUrl.length > 0) {
      hapUrl = fallbackUrl;
      hapName = fallbackName;
      hapSize = fallbackSize;
    }
    const info: UpdateInfo = {
      version: version,
      tag: tag,
      pageUrl: pageUrl,
      notes: trimNotes(release.body ?? ''),
      hapUrl: hapUrl,
      hapName: hapName,
      hapSize: hapSize
    };
    return {
      status: 'update',
      info: info,
      message: L10n.t(`发现新版本 v${version}`, `New version v${version} available`)
    };
  }

  static async openUrl(context: common.UIAbilityContext, url: string): Promise<void> {
    await context.openLink(url);
  }
}
