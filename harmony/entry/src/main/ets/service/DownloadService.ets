/**
 * 下载服务：由内置 TurboDL C++20 引擎（libturbodl_engine.so）驱动。
 * - 多连接分段并发、直接按偏移写目标文件、无合并阶段
 * - 断点续传（checkpoint 目录持久化）
 * - 进度/状态通过引擎事件轮询同步到 UI
 * - 完成后通过系统文件选择器导出到用户目录
 */
import { common, Want, wantConstant } from '@kit.AbilityKit';
import { fileIo, fileUri, picker } from '@kit.CoreFileKit';
import { EngineEvent, EngineSnapshot, SubmitOptions } from 'libshiyun_download.so';
import { coreApi } from '../core/CoreBridge';
import { AppLog } from '../common/AppLog';
import { formatSpeed } from '../common/Format';
import { accountStore } from '../data/AccountStore';
import {
  DownloadSettings,
  loadDownloadSettings,
  normalizeDownloadSettings,
  saveDownloadSettings
} from '../data/DownloadSettingsStore';
import { PreferenceKeys, PreferencesStore } from '../data/PreferencesStore';
import { guessFileNameFromUrl, sanitizeFileName } from '../common/Format';
import { L10n } from '../common/L10n';
import { cloneDownloadTask, createResolvedItem, DownloadTask, DownloadStatus, LinkPayload, ResolvedItem } from '../model/Models';
import { EngineCommand, EngineTaskState, TurboDownloadEngine } from './TurboDownloadEngine';

export type DownloadListener = (tasks: DownloadTask[]) => void;

const POLL_INTERVAL_MS: number = 250;
const SPEED_HISTORY_SECONDS: number = 30;
const EVENT_BATCH: number = 128;

function statusFromEngine(state: number): DownloadStatus {
  switch (state) {
    case EngineTaskState.QUEUED:
      return 'queued';
    case EngineTaskState.PAUSED:
      return 'paused';
    case EngineTaskState.COMPLETED:
      return 'completed';
    case EngineTaskState.FAILED:
    case EngineTaskState.CANCELLED:
      return 'failed';
    default:
      return 'running';
  }
}

function openMimeType(name: string): string {
  const lower = name.toLowerCase();
  if (lower.endsWith('.mp4') || lower.endsWith('.m4v')) {
    return 'video/mp4';
  }
  if (lower.endsWith('.mkv')) {
    return 'video/x-matroska';
  }
  if (lower.endsWith('.webm')) {
    return 'video/webm';
  }
  if (lower.endsWith('.mov')) {
    return 'video/quicktime';
  }
  if (lower.endsWith('.mp3')) {
    return 'audio/mpeg';
  }
  if (lower.endsWith('.m4a') || lower.endsWith('.aac')) {
    return 'audio/mp4';
  }
  if (lower.endsWith('.flac')) {
    return 'audio/flac';
  }
  if (lower.endsWith('.wav')) {
    return 'audio/wav';
  }
  if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) {
    return 'image/jpeg';
  }
  if (lower.endsWith('.png')) {
    return 'image/png';
  }
  if (lower.endsWith('.gif')) {
    return 'image/gif';
  }
  if (lower.endsWith('.webp')) {
    return 'image/webp';
  }
  if (lower.endsWith('.pdf')) {
    return 'application/pdf';
  }
  if (lower.endsWith('.txt') || lower.endsWith('.md') || lower.endsWith('.log')) {
    return 'text/plain';
  }
  if (lower.endsWith('.zip')) {
    return 'application/zip';
  }
  return 'application/octet-stream';
}

const DEFAULT_DOWNLOAD_UA: string =
  'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.0.0 Safari/537.36';

/**
 * 与安卓端 TurboDownloadManager.buildConfig 一致：没有显式 UA 时补桌面 Chrome UA。
 * C++ 引擎默认只发 "TurboDL/0.7.1"，部分网盘 CDN 会因此限速或拒绝。
 */
function withDefaultDownloadHeaders(headers?: Record<string, string>): Record<string, string> {
  const merged: Record<string, string> = {};
  let hasUserAgent = false;
  if (headers) {
    for (const key of Object.keys(headers)) {
      merged[key] = headers[key];
      if (key.toLowerCase() === 'user-agent') {
        hasUserAgent = true;
      }
    }
  }
  if (!hasUserAgent) {
    merged['User-Agent'] = DEFAULT_DOWNLOAD_UA;
  }
  return merged;
}

function hostOfUrl(url: string): string {
  const match = /^[a-zA-Z][a-zA-Z0-9+.-]*:\/\/([^/?#]+)/.exec(url);
  if (!match || match.length < 2) {
    return '';
  }
  const authority = match[1];
  const at = authority.lastIndexOf('@');
  return at >= 0 ? authority.substring(at + 1) : authority;
}

export class DownloadService {
  private context: common.UIAbilityContext;
  private engine: TurboDownloadEngine = new TurboDownloadEngine();
  private engineError: string = '';
  private tasks: DownloadTask[] = [];
  private listeners: DownloadListener[] = [];
  private timerId: number = -1;
  private seq: number = 0;
  private settings: DownloadSettings = loadDownloadSettings();
  private lastPersistAt: number = 0;
  private sampleBytes: Map<string, number> = new Map();
  private sampleAt: Map<string, number> = new Map();
  private speedBytes: Map<string, number> = new Map();
  private speedAt: Map<string, number> = new Map();
  private speedLogAt: Map<string, number> = new Map();

  constructor(context: common.UIAbilityContext) {
    this.context = context;
    this.settings = loadDownloadSettings();
    try {
      this.engine.init(context);
    } catch (err) {
      const error = err as Error;
      this.engineError = error.message;
    }
    if (this.engine.isReady()) {
      this.applySettingsToEngine();
      this.restoreTasks();
      AppLog.info('download', `engine ready, restored ${this.tasks.length} task(s), limit=${this.settings.speedLimitBps}B/s, maxActive=${this.settings.maxActiveTasks}`);
      this.timerId = setInterval(() => {
        this.pollEngine();
      }, POLL_INTERVAL_MS);
    } else {
      AppLog.error('download', `engine init failed: ${this.engineError}`);
    }
  }

  getSettings(): DownloadSettings {
    return {
      maxActiveTasks: this.settings.maxActiveTasks,
      connections: this.settings.connections,
      retries: this.settings.retries,
      speedLimitBps: this.settings.speedLimitBps,
      dohUrl: this.settings.dohUrl,
      proxyUrl: this.settings.proxyUrl,
      githubMirror: this.settings.githubMirror
    };
  }

  updateSettings(settings: DownloadSettings): DownloadSettings {
    this.settings = normalizeDownloadSettings(settings);
    saveDownloadSettings(this.settings);
    this.applySettingsToEngine();
    AppLog.info('download', `settings updated: maxActive=${this.settings.maxActiveTasks}, connections=${this.settings.connections}, retries=${this.settings.retries}, limit=${this.settings.speedLimitBps}B/s, doh=${this.settings.dohUrl || 'system'}, proxy=${this.settings.proxyUrl || 'direct'}, mirror=${this.settings.githubMirror || 'off'}`);
    return this.getSettings();
  }

  private applySettingsToEngine(): void {
    if (!this.engine.isReady()) {
      return;
    }
    try {
      this.engine.setMaxActiveTasks(this.settings.maxActiveTasks);
    } catch (err) {
      // 设置失败保留旧值，不影响已有任务
    }
    try {
      this.engine.setSpeedLimit(this.settings.speedLimitBps);
    } catch (err) {
      // 同上
    }
  }

  private buildOptions(task: DownloadTask): SubmitOptions {
    const connections = this.settings.connections;
    // 对齐安卓原生引擎预览（NativePreview.policy/network）：
    // - windowBytes=16 MiB（安卓 blockSize 默认值；引擎默认仅 4 MiB，3 GB 文件会切成 768 段、RTT 开销大）
    // - 并发 >= 8 才开自适应并发；< 8 开自适应没有意义
    // - 无 expectedSha256 时跳过收尾整文件 SHA-256（3 GB 文件可省数秒收尾时间）
    // - 多连接强制 HTTP/1.1，避免每路分片挤在一条 TCP 上
    // - cooldownGroup 用 host，限流退避按站点隔离
    const options: SubmitOptions = {
      url: task.url,
      destination: task.filePath,
      stableKey: task.id,
      connections: connections,
      windowBytes: 16 * 1024 * 1024,
      connectTimeoutMs: 15000,
      readTimeoutMs: 30000,
      retries: this.settings.retries,
      autoConcurrency: connections >= 8,
      skipFinalHash: true,
      httpVersion: connections > 1 ? 1 : 0,
      cooldownGroup: hostOfUrl(task.url),
      caBundle: this.engine.caBundlePath()
    };
    if (this.settings.dohUrl.length > 0) {
      options.dohUrl = this.settings.dohUrl;
    }
    if (this.settings.proxyUrl.length > 0) {
      options.proxy = this.settings.proxyUrl;
    }
    return options;
  }

  /** 启动时从 preferences 恢复任务，并利用引擎 checkpoint 续传未完成任务。 */
  private restoreTasks(): void {
    const raw = PreferencesStore.getString(PreferenceKeys.DOWNLOAD_TASKS, '');
    if (raw.length === 0) {
      return;
    }
    let saved: DownloadTask[] = [];
    try {
      saved = JSON.parse(raw) as DownloadTask[];
    } catch (err) {
      return;
    }
    if (!Array.isArray(saved)) {
      return;
    }
    let index = 0;
    for (const entry of saved) {
      index++;
      const task = new DownloadTask();
      try {
        task.id = entry.id && entry.id.length > 0 ? entry.id : `dl-restored-${Date.now()}-${index}`;
        task.name = entry.name ?? '';
        task.url = entry.url ?? '';
        task.platform = entry.platform ?? '';
        task.status = entry.status ?? 'failed';
        task.totalBytes = typeof entry.totalBytes === 'number' ? entry.totalBytes : 0;
        task.downloadedBytes = typeof entry.downloadedBytes === 'number' ? entry.downloadedBytes : 0;
        task.speedBps = 0;
        task.activeRequests = 0;
        task.error = entry.error ?? '';
        task.filePath = entry.filePath ?? '';
        task.createdAt = typeof entry.createdAt === 'number' ? entry.createdAt : Date.now();
        task.engineTaskId = -1;
      } catch (err) {
        continue;
      }
      if (task.status === 'completed') {
        let exists = false;
        try {
          exists = task.filePath.length > 0 && fileIo.accessSync(task.filePath);
        } catch (err) {
          exists = false;
        }
        if (!exists) {
          task.status = 'failed';
          task.error = L10n.t('本地文件已不存在，可重试重新下载', 'Local file is gone; retry to download again');
        }
        this.tasks.push(task);
        continue;
      }
      if ((task.status === 'running' || task.status === 'queued' || task.status === 'paused') &&
        task.url.length > 0 && task.filePath.length > 0) {
        const wasPaused = task.status === 'paused';
        try {
          task.engineTaskId = this.engine.submitDownload(this.buildOptions(task));
          if (wasPaused) {
            task.status = 'paused';
            this.engine.sendControl(task.engineTaskId, EngineCommand.PAUSE);
          } else {
            task.status = 'queued';
          }
        } catch (err) {
          task.engineTaskId = -1;
          task.status = 'failed';
          const error = err as Error;
          task.error = error.message;
        }
      }
      this.tasks.push(task);
    }
    if (this.tasks.length > 0) {
      this.persistTasks();
    }
  }

  private persistTasks(): void {
    PreferencesStore.putString(PreferenceKeys.DOWNLOAD_TASKS, JSON.stringify(this.tasks));
    this.lastPersistAt = Date.now();
  }

  private maybePersistTasks(): void {
    if (Date.now() - this.lastPersistAt >= 1000) {
      this.persistTasks();
    }
  }

  addListener(listener: DownloadListener): void {
    this.listeners.push(listener);
    listener(this.uiSnapshot());
  }

  removeListener(listener: DownloadListener): void {
    const index = this.listeners.indexOf(listener);
    if (index >= 0) {
      this.listeners.splice(index, 1);
    }
  }

  getTasks(): DownloadTask[] {
    return this.snapshot();
  }

  getEngineError(): string {
    return this.engineError;
  }

  engineCapabilities(): string {
    return this.engine.getCapabilities();
  }

  private snapshot(): DownloadTask[] {
    return this.tasks.map((task: DownloadTask) => cloneDownloadTask(task));
  }

  /**
   * 给 UI 的列表：只浅拷贝数组，元素保持同一个 @Observed 任务对象。
   * 这样任务卡 @ObjectLink 能在字段原地更新时只重绘局部，而不是因为 key 变化整卡重建。
   */
  private uiSnapshot(): DownloadTask[] {
    return this.tasks.slice();
  }

  private emit(): void {
    const data = this.uiSnapshot();
    for (const listener of this.listeners) {
      listener(data);
    }
  }

  private find(id: string): DownloadTask | undefined {
    return this.tasks.find((task: DownloadTask) => task.id === id);
  }

  private ensureDownloadDir(): string {
    const dir = `${this.context.filesDir}/downloads`;
    let exists = false;
    try {
      exists = fileIo.accessSync(dir);
    } catch (err) {
      exists = false;
    }
    if (!exists) {
      fileIo.mkdirSync(dir, true);
    }
    return dir;
  }

  async start(item: ResolvedItem, nameOverride: string = '', relativeDir: string = ''): Promise<DownloadTask> {
    if (!this.engine.isReady()) {
      const reason = this.engineError.length > 0
        ? this.engineError
        : L10n.t('下载引擎未初始化', 'Download engine is not initialized');
      throw new Error(reason);
    }
    if (item.isDir) {
      throw new Error(L10n.t('文件夹不能直接下载', 'Folders cannot be downloaded directly'));
    }
    const rawUrl = (item.url ?? '').trim();
    if (rawUrl.length === 0 && item.platform === 'direct') {
      throw new Error(L10n.t('下载地址为空', 'Download URL is empty'));
    }
    let url = rawUrl;
    let headers = item.headers;
    if (item.platform !== 'direct' || url.length === 0) {
      const link: LinkPayload = await coreApi().resolveDownloadLink(item, accountStore().cookiesJson());
      if (link.url.length > 0) {
        url = link.url;
      }
      if (link.headers) {
        headers = link.headers;
      }
    }
    if (url.length === 0) {
      throw new Error(L10n.t('解析核心没有返回下载地址', 'The resolver returned no download URL'));
    }
    const rawName = nameOverride.length > 0 ? nameOverride : (item.name ?? '');
    const name = sanitizeFileName(rawName.length > 0 ? rawName : guessFileNameFromUrl(url));
    const dir = this.ensureDownloadDir();
    const safeRel = this.sanitizeRelativeDir(relativeDir);
    const targetDir = safeRel.length > 0 ? `${dir}/${safeRel}` : dir;
    if (targetDir !== dir) {
      let dirExists = false;
      try {
        dirExists = fileIo.accessSync(targetDir);
      } catch (err) {
        dirExists = false;
      }
      if (!dirExists) {
        fileIo.mkdirSync(targetDir, true);
      }
    }
    const filePath = `${targetDir}/${name}`;
    const duplicate = this.tasks.find((task: DownloadTask) => task.filePath === filePath &&
      (task.status === 'running' || task.status === 'queued' || task.status === 'paused'));
    if (duplicate) {
      throw new Error(L10n.t('该文件已在下载列表中', 'This file is already in the download queue'));
    }

    this.seq++;
    const task = new DownloadTask();
    task.id = `dl-${Date.now()}-${this.seq}`;
    task.name = safeRel.length > 0 ? `${safeRel}/${name}` : name;
    task.url = url;
    task.platform = item.platform ?? '';
    task.status = 'queued';
    task.filePath = filePath;
    task.createdAt = Date.now();
    task.speedBps = 0;
    task.activeRequests = 0;
    this.resetSpeedSample(task.id);

    const options: SubmitOptions = this.buildOptions(task);
    options.headers = withDefaultDownloadHeaders(headers);
    task.engineTaskId = this.engine.submitDownload(options);
    this.tasks.unshift(task);
    this.persistTasks();
    AppLog.info('download', `start ${name} platform=${task.platform} id=${task.id} connections=${options.connections} window=${options.windowBytes} auto=${options.autoConcurrency} http=${options.httpVersion}`);
    this.emit();
    return cloneDownloadTask(task);
  }

  /** 把相对子目录规整为安全的若干段（例如「文件夹A/子目录」）；非法段丢弃。 */
  private sanitizeRelativeDir(raw: string): string {
    const parts = (raw ?? '').split('/');
    const safe: string[] = [];
    for (const part of parts) {
      const trimmed = part.trim();
      if (trimmed.length === 0 || trimmed === '.' || trimmed === '..') {
        continue;
      }
      const cleaned = sanitizeFileName(trimmed);
      if (cleaned.length === 0 || cleaned === '.' || cleaned === '..') {
        continue;
      }
      safe.push(cleaned);
    }
    return safe.join('/');
  }

  /** 手动添加直链下载任务（对应 Android 下载页「手动添加下载」）。 */
  async addManual(url: string, fileName: string): Promise<DownloadTask> {
    const cleanUrl = url.trim();
    if (!cleanUrl.startsWith('http://') && !cleanUrl.startsWith('https://')) {
      throw new Error(L10n.t('请输入 http:// 或 https:// 开头的文件直链', 'Enter a direct http:// or https:// file URL'));
    }
    const cleanName = fileName.trim();
    const fallbackName = cleanName.length > 0 ? cleanName : guessFileNameFromUrl(cleanUrl);
    const item = createResolvedItem(`manual-${Date.now()}`, fallbackName, cleanUrl, 'direct');
    return this.start(item, cleanName);
  }

  /** 重命名已完成的下载文件（对应 Android renameCompletedTask）。 */
  async renameCompletedTask(id: string, newName: string): Promise<string> {
    const task = this.find(id);
    if (!task) {
      throw new Error(L10n.t('任务不存在', 'Task not found'));
    }
    if (task.status !== 'completed' || task.filePath.length === 0) {
      throw new Error(L10n.t('仅支持重命名已下载完成的文件', 'Only completed downloads can be renamed'));
    }
    const raw = newName.trim();
    if (raw.length === 0 || raw === '.' || raw === '..' || raw.indexOf('/') >= 0 || raw.indexOf('\\') >= 0) {
      throw new Error(L10n.t('文件名不能为空或包含非法字符', 'File name cannot be empty or contain invalid characters'));
    }
    const safe = sanitizeFileName(raw);
    const dir = this.ensureDownloadDir();
    const newPath = `${dir}/${safe}`;
    if (newPath !== task.filePath) {
      let exists = false;
      try {
        exists = fileIo.accessSync(newPath);
      } catch (err) {
        exists = false;
      }
      if (exists) {
        throw new Error(L10n.t('同名文件已存在', 'A file with this name already exists'));
      }
      fileIo.renameSync(task.filePath, newPath);
    }
    task.name = safe;
    task.filePath = newPath;
    AppLog.info('download', `renamed task ${task.id} to ${safe}`);
    this.persistTasks();
    this.emit();
    return safe;
  }

  async suspend(id: string): Promise<void> {
    const task = this.find(id);
    if (!task || task.engineTaskId < 0) {
      return;
    }
    this.engine.sendControl(task.engineTaskId, EngineCommand.PAUSE);
    task.status = 'paused';
    task.speedBps = 0;
    task.activeRequests = 0;
    this.resetSpeedSample(task.id);
    AppLog.info('download', `pause ${task.name}`);
    this.persistTasks();
    this.emit();
  }

  async resume(id: string): Promise<void> {
    const task = this.find(id);
    if (!task || task.engineTaskId < 0) {
      return;
    }
    this.engine.sendControl(task.engineTaskId, EngineCommand.RESUME);
    task.status = 'running';
    task.error = '';
    task.speedBps = 0;
    this.resetSpeedSample(task.id);
    AppLog.info('download', `resume ${task.name}`);
    this.persistTasks();
    this.emit();
  }

  /** 重新尝试失败的任务：优先恢复引擎内任务，其次用同一 stableKey 重新提交以复用 checkpoint。 */
  async retry(id: string): Promise<void> {
    const task = this.find(id);
    if (!task) {
      throw new Error('Task not found');
    }
    if (!this.engine.isReady()) {
      throw new Error(this.engineError.length > 0
        ? this.engineError
        : L10n.t('下载引擎未初始化', 'Download engine is not initialized'));
    }
    if (task.url.length === 0 || task.filePath.length === 0) {
      throw new Error(L10n.t('缺少下载地址，无法重试', 'Missing download URL; cannot retry'));
    }
    if (task.engineTaskId >= 0) {
      try {
        this.engine.sendControl(task.engineTaskId, EngineCommand.RESUME);
        task.status = 'queued';
        task.error = '';
        this.persistTasks();
        this.emit();
        return;
      } catch (err) {
        try {
          this.engine.forgetTask(task.engineTaskId);
        } catch (forgetErr) {
          // 忽略并尝试重新提交
        }
        task.engineTaskId = -1;
      }
    }
    task.engineTaskId = this.engine.submitDownload(this.buildOptions(task));
    task.status = 'queued';
    task.error = '';
    task.speedBps = 0;
    this.resetSpeedSample(task.id);
    AppLog.info('download', `retry ${task.name}`);
    this.persistTasks();
    this.emit();
  }

  async remove(id: string, deleteFile: boolean = false): Promise<void> {
    const task = this.find(id);
    if (task && task.engineTaskId >= 0 && this.engine.isReady()) {
      try {
        if (task.status === 'running' || task.status === 'queued' || task.status === 'paused') {
          this.engine.sendControl(task.engineTaskId, EngineCommand.CANCEL);
        }
      } catch (err) {
        // 引擎里任务可能已结束，忽略取消错误。
      }
      try {
        this.engine.forgetTask(task.engineTaskId);
      } catch (err) {
        // 任务仍活跃时 forget 会失败，等待下次轮询再处理。
      }
    }
    const index = this.tasks.findIndex((item: DownloadTask) => item.id === id);
    if (index >= 0) {
      AppLog.info('download', `remove ${this.tasks[index].name}${deleteFile ? ' (with local file)' : ''}`);
      this.resetSpeedSample(id);
      this.tasks.splice(index, 1);
      this.persistTasks();
      this.emit();
    }
    if (deleteFile && task && task.filePath.length > 0) {
      try {
        if (fileIo.accessSync(task.filePath)) {
          fileIo.unlinkSync(task.filePath);
          AppLog.info('download', `deleted local file ${task.filePath}`);
        }
      } catch (err) {
        const error = err as Error;
        AppLog.warn('download', `delete local file failed: ${error.message}`);
      }
    }
  }

  /** 用系统应用（文件管理/图库/视频播放器等）打开已下载的本地文件。 */
  async openLocalFile(id: string): Promise<void> {
    const task = this.find(id);
    if (!task) {
      throw new Error(L10n.t('任务不存在', 'Task not found'));
    }
    if (task.filePath.length === 0) {
      throw new Error(L10n.t('任务还没有本地文件', 'No local file for this task'));
    }
    let exists = false;
    try {
      exists = fileIo.accessSync(task.filePath);
    } catch (err) {
      exists = false;
    }
    if (!exists) {
      throw new Error(L10n.t('本地文件已不存在', 'Local file is missing'));
    }
    const want: Want = {
      action: 'ohos.want.action.viewData',
      uri: fileUri.getUriFromPath(task.filePath),
      type: openMimeType(task.name),
      flags: wantConstant.Flags.FLAG_AUTH_READ_URI_PERMISSION
    };
    try {
      await this.context.startAbility(want);
    } catch (err) {
      throw new Error(L10n.t('没有可以打开此文件的应用', 'No app can open this file'));
    }
  }

  /** 清空内存与持久化任务记录（不删除沙盒内已下载文件）。 */
  async clearTasks(): Promise<void> {
    const ids = this.tasks.map((task: DownloadTask) => task.id);
    for (const id of ids) {
      await this.remove(id);
    }
    AppLog.info('download', 'cleared all task records');
  }

  /** 把已完成任务的文件通过系统文件选择器导出到用户指定位置。取消选择时返回空字符串。 */
  async exportToUserStorage(id: string): Promise<string> {
    const task = this.find(id);
    if (!task) {
      throw new Error('Task not found');
    }
    if (task.status !== 'completed') {
      throw new Error('Task is not completed');
    }
    const options = new picker.DocumentSaveOptions();
    options.newFileNames = [sanitizeFileName(task.name)];
    const documentPicker = new picker.DocumentViewPicker(this.context);
    const uris = await documentPicker.save(options);
    if (uris.length === 0) {
      return '';
    }
    const targetUri = uris[0];
    const sourceFile = fileIo.openSync(task.filePath, fileIo.OpenMode.READ_ONLY);
    const targetFile = fileIo.openSync(
      targetUri,
      fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC
    );
    try {
      fileIo.copyFileSync(sourceFile.fd, targetFile.fd);
    } finally {
      fileIo.closeSync(sourceFile);
      fileIo.closeSync(targetFile);
    }
    return targetUri;
  }

  private pollEngine(): void {
    if (!this.engine.isReady()) {
      return;
    }
    try {
      const events: EngineEvent[] = this.engine.pollEvents(EVENT_BATCH);
      const now = Date.now();
      if (events.length === 0) {
        // 引擎没有新事件时，超过 2 秒没有进度就把运行中任务的速度归零，避免界面显示陈旧速度。
        let stale = false;
        for (const task of this.tasks) {
          if (task.status === 'running') {
            const at = this.sampleAt.get(task.id);
            if ((at === undefined || now - at > 2000) && task.speedBps > 0) {
              task.speedBps = 0;
              task.activeRequests = 0;
              stale = true;
            }
          }
        }
        if (stale) {
          this.emit();
        }
        return;
      }
      const latest: Map<number, EngineEvent> = new Map<number, EngineEvent>();
      for (const event of events) {
        latest.set(event.taskId, event);
      }
      let changed = false;
      let statusChanged = false;
      latest.forEach((event: EngineEvent, taskId: number) => {
        const task = this.tasks.find((item: DownloadTask) => item.engineTaskId === taskId);
        if (task) {
          const oldStatus = task.status;
          this.applySnapshot(task, event);
          this.updateSpeed(task, now);
          if (oldStatus !== task.status) {
            statusChanged = true;
            if (task.status === 'failed') {
              AppLog.warn('download', `${task.name} failed: ${task.error}`);
            } else {
              AppLog.info('download', `${task.name} ${oldStatus} -> ${task.status}`);
            }
          }
          changed = true;
        }
      });
      if (changed) {
        if (statusChanged) {
          this.persistTasks();
        } else {
          this.maybePersistTasks();
        }
        this.emit();
      }
    } catch (err) {
      // 轮询失败不打断下载，下个周期继续。
    }
  }

  private resetSpeedSample(id: string): void {
    this.sampleBytes.delete(id);
    this.sampleAt.delete(id);
    this.speedBytes.delete(id);
    this.speedAt.delete(id);
    this.speedLogAt.delete(id);
  }

  private updateSpeed(task: DownloadTask, now: number): void {
    if (task.status !== 'running') {
      task.speedBps = 0;
      task.activeRequests = 0;
      if (task.speedHistory.length > 0) {
        task.speedHistory = [];
      }
      this.resetSpeedSample(task.id);
      return;
    }
    // sampleAt 记录最近一次收到引擎事件的时刻，供 pollEngine 的 2 秒无进度归零判断使用
    this.sampleBytes.set(task.id, task.downloadedBytes);
    this.sampleAt.set(task.id, now);
    const winBytes = this.speedBytes.get(task.id);
    const winAt = this.speedAt.get(task.id);
    if (winBytes === undefined || winAt === undefined) {
      this.speedBytes.set(task.id, task.downloadedBytes);
      this.speedAt.set(task.id, now);
      return;
    }
    const elapsed = (now - winAt) / 1000;
    if (elapsed < 1) {
      return;
    }
    // 显示速度用约 1 秒窗口均速再平滑：250ms 瞬时值抖动很大（CDN 分段返回本身一阵一阵的），
    // 直接上屏会让数字疯狂跳变，看起来像「速度不稳定」。
    const delta = Math.max(0, task.downloadedBytes - winBytes);
    const instant = delta / elapsed;
    if (instant > 0) {
      task.speedBps = task.speedBps > 0 ? task.speedBps * 0.45 + instant * 0.55 : instant;
    } else {
      task.speedBps = task.speedBps * 0.5;
    }
    this.speedBytes.set(task.id, task.downloadedBytes);
    this.speedAt.set(task.id, now);
    // 保留最近 30 个秒级采样（整体替换数组，@ObjectLink 才能感知到变化）
    task.speedHistory = task.speedHistory.concat([task.speedBps]).slice(-SPEED_HISTORY_SECONDS);
    const lastLog = this.speedLogAt.get(task.id) ?? 0;
    if (now - lastLog >= 2000) {
      this.speedLogAt.set(task.id, now);
      AppLog.info('download',
        `speed ${formatSpeed(task.speedBps)} active=${task.activeRequests} bytes=${task.downloadedBytes}/${task.totalBytes} (${task.name})`);
    }
  }

  private applySnapshot(task: DownloadTask, snapshot: EngineSnapshot): void {
    task.status = statusFromEngine(snapshot.state);
    task.activeRequests = snapshot.activeRequests >= 0 ? snapshot.activeRequests : 0;
    if (snapshot.downloadedBytes >= 0) {
      // 恢复暂停任务时引擎尚未加载 checkpoint，快照可能暂时为 0；保留持久化的 bytes 避免进度闪回。
      const keepPersisted = snapshot.state === EngineTaskState.PAUSED &&
        snapshot.downloadedBytes === 0 && task.downloadedBytes > 0;
      if (!keepPersisted) {
        task.downloadedBytes = snapshot.downloadedBytes;
      }
    }
    if (snapshot.totalBytes >= 0) {
      task.totalBytes = snapshot.totalBytes;
    }
    if (snapshot.state === EngineTaskState.COMPLETED) {
      task.error = '';
      if (task.totalBytes > 0) {
        task.downloadedBytes = task.totalBytes;
      }
    } else if (snapshot.state === EngineTaskState.FAILED || snapshot.state === EngineTaskState.CANCELLED) {
      task.error = snapshot.message.length > 0
        ? snapshot.message
        : `engine error ${snapshot.error}`;
    } else {
      task.error = '';
    }
  }
}

let instance: DownloadService | null = null;

export function initDownloadService(context: common.UIAbilityContext): void {
  instance = new DownloadService(context);
}

export function downloadService(): DownloadService {
  if (!instance) {
    throw new Error('DownloadService is not initialized');
  }
  return instance;
}
