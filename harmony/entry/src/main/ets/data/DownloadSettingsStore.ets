import { PreferenceKeys, PreferencesStore } from './PreferencesStore';

/** 下载引擎的全局设置，持久化在 preferences 中。 */
export interface DownloadSettings {
  maxActiveTasks: number;
  connections: number;
  retries: number;
  /** 全局下载限速，0 表示不限速。 */
  speedLimitBps: number;
  /** 下载引擎使用的 DoH 地址，空字符串表示使用系统 DNS。 */
  dohUrl: string;
  /** 下载引擎代理地址（http/https/socks5），空字符串表示直连。 */
  proxyUrl: string;
  /** GitHub 镜像前缀（空字符串表示直连），解析后拼接到 GitHub 下载地址前。 */
  githubMirror: string;
}

export interface DohPreset {
  label: string;
  url: string;
}

export const MAX_ACTIVE_CHOICES: number[] = [1, 2, 3, 5, 8];
// 与安卓端一致：支持到引擎上限 512 线程
export const CONNECTION_CHOICES: number[] = [1, 2, 4, 8, 16, 32, 64, 128, 192, 256, 512];
export const RETRY_CHOICES: number[] = [0, 1, 2, 3, 5, 8, 10];
export const DEFAULT_MAX_ACTIVE_TASKS: number = 1;
export const DEFAULT_DOWNLOAD_THREADS: number = 32;
export const DEFAULT_DOWNLOAD_RETRY_COUNT: number = 3;
export const SPEED_LIMIT_CHOICES_BPS: number[] = [0, 512 * 1024, 1024 * 1024, 2 * 1024 * 1024, 5 * 1024 * 1024, 10 * 1024 * 1024];
export const SPEED_LIMIT_CHOICES_KBPS: number[] = [0, 512, 1024, 2048, 5120, 10240];
export const DOH_PRESETS: DohPreset[] = [
  { label: '系统 DNS', url: '' },
  { label: 'Cloudflare', url: 'https://cloudflare-dns.com/dns-query' },
  { label: 'Google', url: 'https://dns.google/dns-query' },
  { label: '阿里 DNS', url: 'https://dns.alidns.com/dns-query' },
  { label: 'DNSPod', url: 'https://doh.pub/dns-query' }
];

export function defaultDownloadSettings(): DownloadSettings {
  return {
    maxActiveTasks: DEFAULT_MAX_ACTIVE_TASKS,
    connections: DEFAULT_DOWNLOAD_THREADS,
    retries: DEFAULT_DOWNLOAD_RETRY_COUNT,
    speedLimitBps: 0,
    dohUrl: '',
    proxyUrl: '',
    githubMirror: ''
  };
}

function closestInt(value: number, choices: number[], fallback: number): number {
  if (!Number.isFinite(value)) {
    return fallback;
  }
  if (choices.indexOf(value) >= 0) {
    return value;
  }
  // 旧版本保存的值（如并发下载 4/6、线程 16）落到最接近的合法选项
  let best = choices[0];
  let bestDiff = Math.abs(value - best);
  for (const choice of choices) {
    const diff = Math.abs(value - choice);
    if (diff < bestDiff) {
      best = choice;
      bestDiff = diff;
    }
  }
  return best;
}

export function normalizeDownloadSettings(settings: DownloadSettings): DownloadSettings {
  let speed = Number(settings.speedLimitBps);
  if (!Number.isFinite(speed) || speed < 0) {
    speed = 0;
  }
  const doh = typeof settings.dohUrl === 'string' ? settings.dohUrl.trim() : '';
  const proxy = typeof settings.proxyUrl === 'string' ? settings.proxyUrl.trim() : '';
  const mirror = typeof settings.githubMirror === 'string' ? settings.githubMirror.trim() : '';
  return {
    maxActiveTasks: closestInt(Number(settings.maxActiveTasks), MAX_ACTIVE_CHOICES, DEFAULT_MAX_ACTIVE_TASKS),
    connections: closestInt(Number(settings.connections), CONNECTION_CHOICES, DEFAULT_DOWNLOAD_THREADS),
    retries: closestInt(Number(settings.retries), RETRY_CHOICES, DEFAULT_DOWNLOAD_RETRY_COUNT),
    speedLimitBps: Math.round(speed),
    dohUrl: doh,
    proxyUrl: proxy,
    githubMirror: mirror
  };
}

/** 应用 GitHub 镜像前缀：与 Go 端 applyGitHubMirror 行为一致（前缀末尾补 / 后拼接原始地址）。 */
export function applyGithubMirror(rawUrl: string, mirrorPrefix: string): string {
  const prefix = (mirrorPrefix ?? '').trim();
  if (prefix.length === 0 || rawUrl.length === 0) {
    return rawUrl;
  }
  if (rawUrl.startsWith(prefix)) {
    return rawUrl;
  }
  const base = prefix.endsWith('/') ? prefix : `${prefix}/`;
  return `${base}${rawUrl}`;
}

export function loadDownloadSettings(): DownloadSettings {
  const raw = PreferencesStore.getString(PreferenceKeys.DOWNLOAD_SETTINGS, '');
  if (raw.length === 0) {
    return defaultDownloadSettings();
  }
  try {
    const parsed = JSON.parse(raw) as DownloadSettings;
    return normalizeDownloadSettings(parsed);
  } catch (err) {
    return defaultDownloadSettings();
  }
}

export function saveDownloadSettings(settings: DownloadSettings): DownloadSettings {
  const normalized = normalizeDownloadSettings(settings);
  PreferencesStore.putString(PreferenceKeys.DOWNLOAD_SETTINGS, JSON.stringify(normalized));
  return normalized;
}

export function speedLimitLabel(bps: number): string {
  if (bps <= 0) {
    return '不限速';
  }
  const mb = bps / (1024 * 1024);
  if (mb >= 1 && Math.abs(mb - Math.round(mb)) < 0.01) {
    return `${Math.round(mb)} MB/s`;
  }
  return `${Math.round(bps / 1024)} KB/s`;
}
