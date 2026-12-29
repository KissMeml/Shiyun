import { Want } from '@kit.AbilityKit';
import { detectLink } from '../core/LinkDetector';
import { AppLog } from './AppLog';

export interface DeepLinkPayload {
  text: string;
  password: string;
}

function safeDecode(value: string): string {
  try {
    return decodeURIComponent(value.replace(/\+/g, ' '));
  } catch (err) {
    return value;
  }
}

function queryParam(uri: string, key: string): string {
  const question = uri.indexOf('?');
  if (question < 0) {
    return '';
  }
  const hash = uri.indexOf('#', question);
  const query = hash >= 0 ? uri.substring(question + 1, hash) : uri.substring(question + 1);
  const parts = query.split('&');
  for (const part of parts) {
    const eq = part.indexOf('=');
    if (eq < 0) {
      continue;
    }
    const name = safeDecode(part.substring(0, eq));
    if (name === key) {
      return safeDecode(part.substring(eq + 1)).trim();
    }
  }
  return '';
}

function parseResolveUri(uri: string): DeepLinkPayload | null {
  let text = queryParam(uri, 'url');
  if (text.length === 0) {
    text = queryParam(uri, 'text');
  }
  if (text.length === 0) {
    text = queryParam(uri, 'link');
  }
  let password = queryParam(uri, 'pwd');
  if (password.length === 0) {
    password = queryParam(uri, 'password');
  }
  if (password.length === 0) {
    password = queryParam(uri, 'code');
  }
  if (text.length === 0) {
    return null;
  }
  return { text: text, password: password };
}

export function parseDeepLinkWant(want: Want): DeepLinkPayload | null {
  const uri = (want.uri ?? '').trim();
  if (uri.length > 0) {
    const lower = uri.toLowerCase();
    if (lower.startsWith('yung://resolve') || lower.startsWith('shiyun://resolve')) {
      const parsed = parseResolveUri(uri);
      if (parsed !== null) {
        return parsed;
      }
    }
    if ((lower.startsWith('http://') || lower.startsWith('https://')) && detectLink(uri) !== null) {
      return { text: uri, password: '' };
    }
  }
  const params = want.parameters;
  if (params !== undefined && params !== null) {
    try {
      const record = params as Record<string, Object>;
      const keys = Object.keys(record);
      for (const key of keys) {
        const value = record[key];
        if (typeof value === 'string') {
          const text = value.trim();
          if (text.length > 0 && detectLink(text) !== null) {
            return { text: text, password: '' };
          }
        }
      }
    } catch (err) {
      // 忽略无法读取的参数
    }
  }
  return null;
}

export class DeepLinkStore {
  private static pending: DeepLinkPayload | null = null;
  private static listeners: ((payload: DeepLinkPayload) => void)[] = [];

  static handleWant(want: Want): boolean {
    const payload = parseDeepLinkWant(want);
    if (payload === null) {
      return false;
    }
    DeepLinkStore.pending = payload;
    AppLog.info('deeplink', `received ${payload.text.substring(0, 80)}${payload.text.length > 80 ? '…' : ''}`);
    for (const listener of DeepLinkStore.listeners) {
      try {
        listener(payload);
      } catch (err) {
        AppLog.warn('deeplink', 'listener failed');
      }
    }
    return true;
  }

  static addListener(listener: (payload: DeepLinkPayload) => void): void {
    if (DeepLinkStore.listeners.indexOf(listener) < 0) {
      DeepLinkStore.listeners.push(listener);
    }
  }

  static removeListener(listener: (payload: DeepLinkPayload) => void): void {
    const index = DeepLinkStore.listeners.indexOf(listener);
    if (index >= 0) {
      DeepLinkStore.listeners.splice(index, 1);
    }
  }

  static hasPending(): boolean {
    return DeepLinkStore.pending !== null;
  }

  static consumePending(): DeepLinkPayload | null {
    const payload = DeepLinkStore.pending;
    DeepLinkStore.pending = null;
    return payload;
  }
}
