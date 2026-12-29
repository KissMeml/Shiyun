/**
 * 解析核心桥接层。
 *
 * - NativeCore（当前默认）：调用 Go 解析核 libshiyun_core.so（经 NAPI 模块 libshiyun_napi.so），
 *   与 Windows/iOS 共用同一套网盘解析实现，入参出参与 mobilebridge 的 JSON 契约一致。
 * - LocalCore：纯 ArkTS 链接识别 + 直链解析，作为无原生核时的兜底实现。
 */
import { providers as nativeProviders } from 'libshiyun_napi.so';
import { callNative } from './NativeOffload';
import {
  createResolvedItem,
  LinkPayload,
  LoginPayload,
  ResolvedItem,
  ResolvePayload,
  SmsSendPayload,
  VerifyPayload,
  XunleiLoginPayload
} from '../model/Models';
import { guessFileNameFromUrl } from '../common/Format';
import { L10n } from '../common/L10n';
import { platformLabel } from '../common/Providers';
import { applyGithubMirror, loadDownloadSettings } from '../data/DownloadSettingsStore';
import { detectLink } from './LinkDetector';

export interface QuotaPayload {
  usedBytes: number;
  totalBytes: number;
}

export interface ShareLinkPayload {
  url: string;
  passcode: string;
}

export interface CoreApi {
  resolve(text: string, manualPwd: string, cookiesJson: string): Promise<ResolvePayload>;
  listShareDir(item: ResolvedItem, cookiesJson: string): Promise<ResolvedItem[]>;
  resolveDownloadLink(item: ResolvedItem, cookiesJson: string): Promise<LinkPayload>;
  verifyLoginCookie(platform: string, cookie: string): Promise<VerifyPayload>;
  listDriveDir(platform: string, cookie: string, parentId: string, keyword: string): Promise<ResolvedItem[]>;
  saveShareToDrive(item: ResolvedItem, cookiesJson: string, platform: string, targetDirId: string): Promise<void>;
  fetchQuota(platform: string, cookie: string): Promise<QuotaPayload>;
  deleteDriveItems(platform: string, cookie: string, items: ResolvedItem[]): Promise<void>;
  renameDriveItem(platform: string, cookie: string, item: ResolvedItem, newName: string): Promise<void>;
  createFolder(platform: string, cookie: string, parentId: string, name: string): Promise<void>;
  createShareLink(platform: string, cookie: string, items: ResolvedItem[], passcode: string, expireDays: number): Promise<ShareLinkPayload>;
  moveDriveItems(platform: string, cookie: string, items: ResolvedItem[], destParentId: string): Promise<void>;
  uploadLocalFile(platform: string, cookie: string, parentId: string, localPath: string): Promise<void>;
  loginWithPassword(platform: string, username: string, password: string): Promise<LoginPayload>;
  loginXunleiPassword(username: string, password: string): Promise<XunleiLoginPayload>;
  sendSmsCode(platform: string, phone: string): Promise<SmsSendPayload>;
  loginWithSms(platform: string, code: string): Promise<LoginPayload>;
  supportedProviders(): string[];
}

interface ErrorEnvelope {
  error?: string;
}

interface ItemsEnvelope {
  items?: ResolvedItem[];
}

interface ProvidersEnvelope {
  providers?: string[];
}

function ensureNoError(raw: string): void {
  const envelope = JSON.parse(raw) as ErrorEnvelope;
  const message: string = envelope.error ?? '';
  if (message.length > 0) {
    throw new Error(message);
  }
}

function applyGithubMirrorToItems(items: ResolvedItem[]): ResolvedItem[] {
  const mirror = loadDownloadSettings().githubMirror;
  if (mirror.length === 0) {
    return items;
  }
  for (const item of items) {
    if (item.platform === 'github' && item.url.length > 0) {
      item.url = applyGithubMirror(item.url, mirror);
    }
  }
  return items;
}

export class NativeCore implements CoreApi {
  async resolve(text: string, manualPwd: string, cookiesJson: string): Promise<ResolvePayload> {
    const raw: string = await callNative('resolve', [text, manualPwd, cookiesJson]);
    ensureNoError(raw);
    const payload = JSON.parse(raw) as ResolvePayload;
    payload.items = applyGithubMirrorToItems(payload.items ?? []);
    return payload;
  }

  async listShareDir(item: ResolvedItem, cookiesJson: string): Promise<ResolvedItem[]> {
    const raw: string = await callNative('listShareDir', [JSON.stringify(item), cookiesJson]);
    ensureNoError(raw);
    const payload = JSON.parse(raw) as ItemsEnvelope;
    return applyGithubMirrorToItems(payload.items ?? []);
  }

  async resolveDownloadLink(item: ResolvedItem, cookiesJson: string): Promise<LinkPayload> {
    const raw: string = await callNative('resolveDownloadLink', [JSON.stringify(item), cookiesJson]);
    ensureNoError(raw);
    const link = JSON.parse(raw) as LinkPayload;
    if (item.platform === 'github' && link.url.length > 0) {
      const mirror = loadDownloadSettings().githubMirror;
      if (mirror.length > 0) {
        link.url = applyGithubMirror(link.url, mirror);
      }
    }
    return link;
  }

  async verifyLoginCookie(platform: string, cookie: string): Promise<VerifyPayload> {
    const raw: string = await callNative('verifyLoginCookie', [platform, cookie]);
    ensureNoError(raw);
    return JSON.parse(raw) as VerifyPayload;
  }

  async listDriveDir(platform: string, cookie: string, parentId: string, keyword: string): Promise<ResolvedItem[]> {
    const raw: string = await callNative('listDriveDir', [platform, cookie, parentId, keyword]);
    ensureNoError(raw);
    const payload = JSON.parse(raw) as ItemsEnvelope;
    return payload.items ?? [];
  }

  async saveShareToDrive(item: ResolvedItem, cookiesJson: string, platform: string, targetDirId: string): Promise<void> {
    const raw: string = await callNative('saveShareToDrive', [JSON.stringify(item), cookiesJson, platform, targetDirId]);
    ensureNoError(raw);
  }

  async fetchQuota(platform: string, cookie: string): Promise<QuotaPayload> {
    const raw: string = await callNative('fetchQuota', [platform, cookie]);
    ensureNoError(raw);
    return JSON.parse(raw) as QuotaPayload;
  }

  async deleteDriveItems(platform: string, cookie: string, items: ResolvedItem[]): Promise<void> {
    const raw: string = await callNative('deleteDriveItems', [platform, cookie, JSON.stringify(items)]);
    ensureNoError(raw);
  }

  async renameDriveItem(platform: string, cookie: string, item: ResolvedItem, newName: string): Promise<void> {
    const raw: string = await callNative('renameDriveItem', [platform, cookie, JSON.stringify(item), newName]);
    ensureNoError(raw);
  }

  async createFolder(platform: string, cookie: string, parentId: string, name: string): Promise<void> {
    const raw: string = await callNative('createFolder', [platform, cookie, parentId, name]);
    ensureNoError(raw);
  }

  async createShareLink(platform: string, cookie: string, items: ResolvedItem[], passcode: string, expireDays: number): Promise<ShareLinkPayload> {
    const raw: string = await callNative('createShareLink', [platform, cookie, JSON.stringify(items), passcode, `${expireDays}`]);
    ensureNoError(raw);
    return JSON.parse(raw) as ShareLinkPayload;
  }

  async moveDriveItems(platform: string, cookie: string, items: ResolvedItem[], destParentId: string): Promise<void> {
    const raw: string = await callNative('moveDriveItems', [platform, cookie, JSON.stringify(items), destParentId]);
    ensureNoError(raw);
  }

  async uploadLocalFile(platform: string, cookie: string, parentId: string, localPath: string): Promise<void> {
    const raw: string = await callNative('uploadLocalFile', [platform, cookie, parentId, localPath]);
    ensureNoError(raw);
  }

  async loginWithPassword(platform: string, username: string, password: string): Promise<LoginPayload> {
    const raw: string = await callNative('loginWithPassword', [platform, username, password]);
    ensureNoError(raw);
    return JSON.parse(raw) as LoginPayload;
  }

  async loginXunleiPassword(username: string, password: string): Promise<XunleiLoginPayload> {
    const raw: string = await callNative('loginXunleiPassword', [username, password]);
    ensureNoError(raw);
    return JSON.parse(raw) as XunleiLoginPayload;
  }

  async sendSmsCode(platform: string, phone: string): Promise<SmsSendPayload> {
    const raw: string = await callNative('sendSmsCode', [platform, phone]);
    ensureNoError(raw);
    return JSON.parse(raw) as SmsSendPayload;
  }

  async loginWithSms(platform: string, code: string): Promise<LoginPayload> {
    const raw: string = await callNative('loginWithSms', [platform, code]);
    ensureNoError(raw);
    return JSON.parse(raw) as LoginPayload;
  }

  supportedProviders(): string[] {
    try {
      const raw: string = nativeProviders();
      const payload = JSON.parse(raw) as ProvidersEnvelope;
      return payload.providers ?? [];
    } catch (err) {
      return [];
    }
  }
}

export class LocalCore implements CoreApi {
  async resolve(text: string, manualPwd: string, cookiesJson: string): Promise<ResolvePayload> {
    const parsed = detectLink(text);
    if (!parsed) {
      throw new Error(L10n.t(
        '没有识别到链接。口令文本识别将在后续版本接入。',
        'No link detected. Kouling text detection is coming in a later version.'
      ));
    }
    if (manualPwd.length > 0 && parsed.password.length === 0) {
      parsed.password = manualPwd;
    }
    if (parsed.kind === 'direct') {
      const name = guessFileNameFromUrl(parsed.rawUrl);
      const item = createResolvedItem(parsed.rawUrl, name, parsed.rawUrl, 'direct');
      return {
        parsed: parsed,
        items: [item],
        note: L10n.t('直链已就绪，可点击下载。', 'Direct link is ready to download.')
      };
    }
    const label = platformLabel(parsed.platform);
    return {
      parsed: parsed,
      items: [],
      note: L10n.t(
        `已识别为${label}链接。当前未启用原生解析核。`,
        `Detected a ${label} link. The native resolver is not active.`
      )
    };
  }

  async listShareDir(item: ResolvedItem, cookiesJson: string): Promise<ResolvedItem[]> {
    throw new Error(L10n.t(
      '目录浏览需要原生解析核心。',
      'Directory browsing needs the native resolver.'
    ));
  }

  async resolveDownloadLink(item: ResolvedItem, cookiesJson: string): Promise<LinkPayload> {
    if (!item.url || item.url.length === 0) {
      throw new Error(L10n.t('该条目没有可用的下载地址。', 'This item has no download URL.'));
    }
    return { url: item.url, headers: item.headers };
  }

  async verifyLoginCookie(platform: string, cookie: string): Promise<VerifyPayload> {
    throw new Error(L10n.t('Cookie 验证需要原生解析核心。', 'Cookie verification needs the native resolver.'));
  }

  async listDriveDir(platform: string, cookie: string, parentId: string, keyword: string): Promise<ResolvedItem[]> {
    throw new Error(L10n.t('网盘目录浏览需要原生解析核心。', 'Drive browsing needs the native resolver.'));
  }

  async loginWithPassword(platform: string, username: string, password: string): Promise<LoginPayload> {
    throw new Error(L10n.t('账号密码登录需要原生解析核心。', 'Password sign-in needs the native resolver.'));
  }

  async loginXunleiPassword(username: string, password: string): Promise<XunleiLoginPayload> {
    throw new Error(L10n.t('迅雷密码登录需要原生解析核心。', 'Xunlei password sign-in needs the native resolver.'));
  }

  async sendSmsCode(platform: string, phone: string): Promise<SmsSendPayload> {
    throw new Error(L10n.t('短信验证码需要原生解析核心。', 'SMS verification needs the native resolver.'));
  }

  async loginWithSms(platform: string, code: string): Promise<LoginPayload> {
    throw new Error(L10n.t('短信登录需要原生解析核心。', 'SMS sign-in needs the native resolver.'));
  }

  async saveShareToDrive(item: ResolvedItem, cookiesJson: string, platform: string, targetDirId: string): Promise<void> {
    throw new Error(L10n.t('当前解析核心不支持转存到网盘', 'Current resolver does not support saving to a drive'));
  }

  async fetchQuota(platform: string, cookie: string): Promise<QuotaPayload> {
    return { usedBytes: 0, totalBytes: 0 };
  }

  async deleteDriveItems(platform: string, cookie: string, items: ResolvedItem[]): Promise<void> {
    throw new Error(L10n.t('当前解析核心不支持删除网盘文件', 'Current resolver does not support deleting drive items'));
  }

  async renameDriveItem(platform: string, cookie: string, item: ResolvedItem, newName: string): Promise<void> {
    throw new Error(L10n.t('当前解析核心不支持重命名', 'Current resolver does not support renaming'));
  }

  async createFolder(platform: string, cookie: string, parentId: string, name: string): Promise<void> {
    throw new Error(L10n.t('当前解析核心不支持新建文件夹', 'Current resolver does not support creating folders'));
  }

  async createShareLink(platform: string, cookie: string, items: ResolvedItem[], passcode: string, expireDays: number): Promise<ShareLinkPayload> {
    throw new Error(L10n.t('当前解析核心不支持创建分享', 'Current resolver does not support creating share links'));
  }

  async moveDriveItems(platform: string, cookie: string, items: ResolvedItem[], destParentId: string): Promise<void> {
    throw new Error(L10n.t('当前解析核心不支持移动文件', 'Current resolver does not support moving files'));
  }

  async uploadLocalFile(platform: string, cookie: string, parentId: string, localPath: string): Promise<void> {
    throw new Error(L10n.t('当前解析核心不支持上传文件', 'Current resolver does not support uploading files'));
  }

  supportedProviders(): string[] {
    return ['direct'];
  }
}

let activeApi: CoreApi = new NativeCore();

export function coreApi(): CoreApi {
  return activeApi;
}

export function setCoreApi(api: CoreApi): void {
  activeApi = api;
}
