import { common } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { fileIo, picker } from '@kit.CoreFileKit';
import { AppLog } from '../common/AppLog';
import { L10n } from '../common/L10n';
import { Account, accountStore } from '../data/AccountStore';
import { DownloadSettings, normalizeDownloadSettings, saveDownloadSettings } from '../data/DownloadSettingsStore';
import { PreferenceKeys, PreferencesStore } from '../data/PreferencesStore';
import { ResolveHistoryEntry, ResolveStore, SavedBookmark } from '../data/ResolveStore';
import { downloadService } from './DownloadService';

const BACKUP_FORMAT: string = 'shiyun-harmony-backup';
const BACKUP_VERSION: number = 1;
const KDF_ITERATIONS: number = 10000;
const APP_VERSION: string = '1.4.27';

interface BackupAccount {
  id?: string;
  platform: string;
  nickname: string;
  cookie: string;
  updatedAt: number;
  active?: boolean;
}

interface BackupPayload {
  version: number;
  exportedAt: number;
  lang: string;
  downloadSettings: DownloadSettings;
  bookmarks: SavedBookmark[];
  history: ResolveHistoryEntry[];
  accounts: BackupAccount[];
}

interface EncryptedBackup {
  format: string;
  version: number;
  createdAt: number;
  kdf: string;
  iterations: number;
  salt: string;
  iv: string;
  cipher: string;
  data: string;
}

export interface RestoreSummary {
  accounts: number;
  bookmarks: number;
  history: number;
  lang: string;
}

function pad2(value: number): string {
  return `${value}`.padStart(2, '0');
}

function fileStamp(): string {
  const date = new Date();
  return `${date.getFullYear()}${pad2(date.getMonth() + 1)}${pad2(date.getDate())}-` +
    `${pad2(date.getHours())}${pad2(date.getMinutes())}`;
}

function deriveKey(password: string, salt: Uint8Array): cryptoFramework.SymKey {
  const kdf = cryptoFramework.createKdf('PBKDF2|SHA256');
  const spec: cryptoFramework.PBKDF2Spec = {
    algName: 'PBKDF2',
    password: password,
    salt: salt,
    iterations: KDF_ITERATIONS,
    keySize: 32
  };
  const secret = kdf.generateSecretSync(spec);
  const keyGen = cryptoFramework.createSymKeyGenerator('AES256');
  const keyBlob: cryptoFramework.DataBlob = { data: secret.data };
  return keyGen.convertKeySync(keyBlob);
}

function encryptText(plainText: string, password: string): EncryptedBackup {
  const helper = new util.Base64Helper();
  const salt = cryptoFramework.createRandom().generateRandomSync(16).data;
  const iv = cryptoFramework.createRandom().generateRandomSync(12).data;
  const key = deriveKey(password, salt);
  const cipher = cryptoFramework.createCipher('AES256|GCM|NoPadding');
  const params: cryptoFramework.GcmParamsSpec = {
    algName: 'GcmParamsSpec',
    iv: { data: iv },
    aad: { data: new Uint8Array() },
    authTag: { data: new Uint8Array() }
  };
  cipher.initSync(cryptoFramework.CryptoMode.ENCRYPT_MODE, key, params);
  const plainBytes = new util.TextEncoder().encodeInto(plainText);
  const encrypted = cipher.doFinalSync({ data: plainBytes });
  return {
    format: BACKUP_FORMAT,
    version: BACKUP_VERSION,
    createdAt: Date.now(),
    kdf: 'PBKDF2|SHA256',
    iterations: KDF_ITERATIONS,
    salt: helper.encodeToStringSync(salt),
    iv: helper.encodeToStringSync(iv),
    cipher: 'AES256|GCM|NoPadding',
    data: helper.encodeToStringSync(encrypted.data)
  };
}

function decryptText(record: EncryptedBackup, password: string): string {
  if (record.format !== BACKUP_FORMAT || record.cipher !== 'AES256|GCM|NoPadding') {
    throw new Error(L10n.t('不支持的备份文件格式', 'Unsupported backup format'));
  }
  const helper = new util.Base64Helper();
  let salt: Uint8Array;
  let iv: Uint8Array;
  let combined: Uint8Array;
  try {
    salt = helper.decodeSync(record.salt);
    iv = helper.decodeSync(record.iv);
    combined = helper.decodeSync(record.data);
  } catch (err) {
    throw new Error(L10n.t('备份文件内容损坏', 'Backup file is corrupted'));
  }
  if (combined.length <= 16) {
    throw new Error(L10n.t('备份文件内容损坏', 'Backup file is corrupted'));
  }
  const cipherBytes = combined.slice(0, combined.length - 16);
  const authTag = combined.slice(combined.length - 16);
  try {
    const key = deriveKey(password, salt);
    const cipher = cryptoFramework.createCipher('AES256|GCM|NoPadding');
    const params: cryptoFramework.GcmParamsSpec = {
      algName: 'GcmParamsSpec',
      iv: { data: iv },
      aad: { data: new Uint8Array() },
      authTag: { data: authTag }
    };
    cipher.initSync(cryptoFramework.CryptoMode.DECRYPT_MODE, key, params);
    const plain = cipher.doFinalSync({ data: cipherBytes });
    return util.TextDecoder.create('utf-8').decodeToString(plain.data);
  } catch (err) {
    throw new Error(L10n.t('解密失败：密码错误或备份文件损坏', 'Decryption failed: wrong password or corrupted backup'));
  }
}

async function writeTextToUri(uri: string, text: string): Promise<void> {
  const file = fileIo.openSync(
    uri,
    fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC
  );
  try {
    const encoded = new util.TextEncoder().encodeInto(text);
    const copy = new Uint8Array(encoded.length);
    copy.set(encoded);
    fileIo.writeSync(file.fd, copy.buffer as ArrayBuffer);
  } finally {
    fileIo.closeSync(file);
  }
}

function readTextFromUri(uri: string): string {
  const file = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
  try {
    const stat = fileIo.statSync(file.fd);
    const buffer = new ArrayBuffer(stat.size);
    const read = fileIo.readSync(file.fd, buffer);
    const bytes = new Uint8Array(buffer, 0, read);
    return util.TextDecoder.create('utf-8').decodeToString(bytes);
  } finally {
    fileIo.closeSync(file);
  }
}

export class BackupService {
  static validatePassword(password: string): void {
    if (password.length < 8) {
      throw new Error(L10n.t('备份密码至少需要 8 位', 'Backup password must be at least 8 characters'));
    }
  }

  static async exportBackup(context: common.UIAbilityContext, password: string): Promise<string> {
    BackupService.validatePassword(password);
    const accounts: BackupAccount[] = [];
    for (const account of accountStore().list()) {
      accounts.push({
        id: account.id,
        platform: account.platform,
        nickname: account.nickname,
        cookie: account.cookie,
        updatedAt: account.updatedAt,
        active: account.active
      });
    }
    let lang = PreferencesStore.getString(PreferenceKeys.LANG, 'zh');
    if (lang !== 'en' && lang !== 'zh') {
      lang = 'zh';
    }
    let settings: DownloadSettings;
    try {
      settings = downloadService().getSettings();
    } catch (err) {
      settings = normalizeDownloadSettings({
        maxActiveTasks: 1,
        connections: 32,
        retries: 3,
        speedLimitBps: 0,
        dohUrl: '',
        proxyUrl: '',
        githubMirror: ''
      });
    }
    const payload: BackupPayload = {
      version: BACKUP_VERSION,
      exportedAt: Date.now(),
      lang: lang,
      downloadSettings: settings,
      bookmarks: ResolveStore.loadBookmarks(),
      history: ResolveStore.loadHistory(),
      accounts: accounts
    };
    const encrypted = encryptText(JSON.stringify(payload), password);

    const options = new picker.DocumentSaveOptions();
    options.newFileNames = [`shiyun-backup-${fileStamp()}.json`];
    const documentPicker = new picker.DocumentViewPicker(context);
    const uris = await documentPicker.save(options);
    if (uris.length === 0) {
      return '';
    }
    await writeTextToUri(uris[0], JSON.stringify(encrypted));
    AppLog.info('backup', `exported backup: accounts=${accounts.length}, bookmarks=${payload.bookmarks.length}, history=${payload.history.length}`);
    return uris[0];
  }

  static async importBackup(context: common.UIAbilityContext, password: string): Promise<RestoreSummary | null> {
    BackupService.validatePassword(password);
    const options = new picker.DocumentSelectOptions();
    options.maxSelectNumber = 1;
    const documentPicker = new picker.DocumentViewPicker(context);
    const uris = await documentPicker.select(options);
    if (uris.length === 0) {
      return null;
    }
    let raw: string;
    try {
      raw = readTextFromUri(uris[0]);
    } catch (err) {
      const error = err as Error;
      throw new Error(L10n.t(`读取备份文件失败：${error.message}`, `Failed to read backup file: ${error.message}`));
    }
    let record: EncryptedBackup;
    try {
      record = JSON.parse(raw) as EncryptedBackup;
    } catch (err) {
      throw new Error(L10n.t('备份文件不是有效的 JSON', 'Backup file is not valid JSON'));
    }
    const plainText = decryptText(record, password);
    let payload: BackupPayload;
    try {
      payload = JSON.parse(plainText) as BackupPayload;
    } catch (err) {
      throw new Error(L10n.t('备份内容无法解析', 'Backup content could not be parsed'));
    }
    if (payload === null || typeof payload !== 'object') {
      throw new Error(L10n.t('备份内容无法解析', 'Backup content could not be parsed'));
    }

    let restoredAccounts = 0;
    if (Array.isArray(payload.accounts)) {
      const imported: Account[] = [];
      for (const item of payload.accounts) {
        const platform = (item.platform ?? '').trim();
        const cookie = (item.cookie ?? '').trim();
        if (platform.length === 0 || cookie.length === 0) {
          continue;
        }
        const nickname = (item.nickname ?? '').trim().length > 0 ? item.nickname.trim() : platform;
        imported.push({
          id: (item.id ?? '').trim(),
          platform: platform,
          nickname: nickname,
          cookie: cookie,
          updatedAt: typeof item.updatedAt === 'number' ? item.updatedAt : Date.now(),
          active: item.active === true,
          secure: false
        });
      }
      restoredAccounts = accountStore().replaceAll(imported);
    }

    const bookmarks: SavedBookmark[] = Array.isArray(payload.bookmarks) ? payload.bookmarks : [];
    ResolveStore.saveBookmarks(bookmarks);
    const history: ResolveHistoryEntry[] = Array.isArray(payload.history) ? payload.history : [];
    ResolveStore.replaceHistory(history);

    if (payload.downloadSettings !== undefined && payload.downloadSettings !== null) {
      const normalized = normalizeDownloadSettings(payload.downloadSettings);
      try {
        downloadService().updateSettings(normalized);
      } catch (err) {
        saveDownloadSettings(normalized);
      }
    }

    let lang = payload.lang === 'en' ? 'en' : (payload.lang === 'zh' ? 'zh' : '');
    if (lang.length > 0) {
      PreferencesStore.putString(PreferenceKeys.LANG, lang);
    }
    AppLog.info('backup', `imported backup: accounts=${restoredAccounts}, bookmarks=${bookmarks.length}, history=${history.length}`);
    return {
      accounts: restoredAccounts,
      bookmarks: bookmarks.length,
      history: history.length,
      lang: lang
    };
  }

  static async exportLogs(context: common.UIAbilityContext): Promise<string> {
    const options = new picker.DocumentSaveOptions();
    options.newFileNames = [`shiyun-logs-${fileStamp()}.txt`];
    const documentPicker = new picker.DocumentViewPicker(context);
    const uris = await documentPicker.save(options);
    if (uris.length === 0) {
      return '';
    }
    await writeTextToUri(uris[0], AppLog.exportText(APP_VERSION));
    AppLog.info('log', `exported ${AppLog.list().length} log entries`);
    return uris[0];
  }
}
