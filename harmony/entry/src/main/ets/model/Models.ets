/**
 * 与 Go 解析核（shiyun-mygo/internal/parser）及 iOS 端保持一致的 JSON 模型。
 * 字段名即协议字段名，不要随意改名。
 */

export type LinkKind = 'share' | 'video' | 'github' | 'direct' | 'magnet' | 'command';

export interface ParsedLink {
  kind: LinkKind;
  platform: string;
  shareId: string;
  password: string;
  rawUrl: string;
  initialDir: string;
}

export interface ResolvedItem {
  id: string;
  name: string;
  size: number;
  isDir: boolean;
  url: string;
  platform: string;
  path?: string;
  modTime?: string;
  headers?: Record<string, string>;
  isHls?: boolean;
  quality?: string;
  fidToken?: string;
  shareId?: string;
  shareToken?: string;
  userId?: string;
  parentId?: string;
  coverUrl?: string;
  author?: string;
  summary?: string;
  audioUrl?: string;
}

export interface ResolvePayload {
  parsed: ParsedLink;
  items: ResolvedItem[];
  note: string;
}

export interface VerifyPayload {
  ok: boolean;
  nickname: string;
}

export interface LoginPayload {
  security: string;
  nickname: string;
}

export interface XunleiLoginPayload {
  needSms?: boolean;
  security?: string;
  nickname?: string;
  message?: string;
  reviewUrl?: string;
  deviceId?: string;
}

export interface SmsSendPayload {
  needSms?: boolean;
  message?: string;
}

export interface LinkPayload {
  url: string;
  headers?: Record<string, string>;
}

export function createParsedLink(
  kind: LinkKind,
  platform: string,
  rawUrl: string,
  shareId: string = '',
  password: string = '',
  initialDir: string = ''
): ParsedLink {
  return {
    kind: kind,
    platform: platform,
    shareId: shareId,
    password: password,
    rawUrl: rawUrl,
    initialDir: initialDir
  };
}

export function createResolvedItem(
  id: string,
  name: string,
  url: string,
  platform: string
): ResolvedItem {
  return {
    id: id,
    name: name,
    size: 0,
    isDir: false,
    url: url,
    platform: platform
  };
}

export type DownloadStatus = 'queued' | 'running' | 'paused' | 'completed' | 'failed';

/**
 * @Observed：下载任务由 DownloadService 原地更新字段，下载页任务卡以 @ObjectLink 订阅，
 * 每 250ms 进度刷新只重绘数值，不会重建卡片（重建会重放入场动画，表现为图标/进度条乱跳）。
 */
@Observed
export class DownloadTask {
  id: string = '';
  name: string = '';
  url: string = '';
  platform: string = '';
  status: DownloadStatus = 'queued';
  totalBytes: number = 0;
  downloadedBytes: number = 0;
  speedBps: number = 0;
  /** 最近约 30 秒的每秒速度采样（字节/秒），供任务详情画速度曲线。 */
  speedHistory: number[] = [];
  activeRequests: number = 0;
  error: string = '';
  filePath: string = '';
  createdAt: number = 0;
  engineTaskId: number = -1;

  get progress(): number {
    if (this.totalBytes <= 0) {
      return 0;
    }
    const ratio = this.downloadedBytes / this.totalBytes;
    if (ratio < 0) {
      return 0;
    }
    return ratio > 1 ? 1 : ratio;
  }
}

export function cloneDownloadTask(source: DownloadTask): DownloadTask {
  const copy = new DownloadTask();
  copy.id = source.id;
  copy.name = source.name;
  copy.url = source.url;
  copy.platform = source.platform;
  copy.status = source.status;
  copy.totalBytes = source.totalBytes;
  copy.downloadedBytes = source.downloadedBytes;
  copy.speedBps = source.speedBps;
  copy.speedHistory = source.speedHistory.slice();
  copy.activeRequests = source.activeRequests;
  copy.error = source.error;
  copy.filePath = source.filePath;
  copy.createdAt = source.createdAt;
  copy.engineTaskId = source.engineTaskId;
  return copy;
}
