import { BusinessError, pasteboard } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { fileIo } from '@kit.CoreFileKit';
import { image } from '@kit.ImageKit';
import { inputMethod } from '@kit.IMEKit';
import { media } from '@kit.MediaKit';
import { http } from '@kit.NetworkKit';
import { util } from '@kit.ArkTS';
import { AppLog } from '../common/AppLog';
import { backDispatcher, BackListener } from '../common/BackDispatcher';
import { L10n, Lang } from '../common/L10n';
import { isMarkdownFile, MdBlock, MdInline, absolutizeMarkdownLinks, parseMarkdown } from '../common/Markdown';
import { previewKindLabel, PreviewKind, previewKindOf } from '../common/PreviewTypes';
import { coreApi } from '../core/CoreBridge';
import { accountStore } from '../data/AccountStore';
import { LinkPayload, ResolvedItem } from '../model/Models';

const TEXT_PREVIEW_LIMIT_BYTES: number = 512 * 1024;
const TEXT_PREVIEW_LIMIT_CHARS: number = 512 * 1024;
const IMAGE_PREVIEW_LIMIT_BYTES: number = 40 * 1024 * 1024;

/** 根据 URL 路径后缀判断是否为 HLS（m3u8/m3u），忽略查询参数与锚点 */
function isHlsUrl(url: string): boolean {
  const path = url.split('#')[0].split('?')[0].toLowerCase();
  return path.endsWith('.m3u8') || path.endsWith('.m3u');
}

/**
 * 应用内文件预览：图片（缩放）、视频/音频（AVPlayer，支持 HLS/请求头与本地文件）、文本（前 512KB）。
 * 远程条目先经 Go 解析核取直链与请求头，再按类型加载；本地文件直接读取沙盒路径。
 */
@Component
export struct PreviewView {
  @Prop lang: Lang = 'zh';
  item: ResolvedItem = { id: '', name: '', size: 0, isDir: false, url: '', platform: '' };
  title: string = '';
  localPath: string = '';
  canDownload: boolean = false;
  onDownload: () => void = () => {};
  onClose: () => void = () => {};

  @State kind: PreviewKind = '';
  @State loading: boolean = true;
  @State errorText: string = '';
  @State pixelMap: image.PixelMap | null = null;
  @State imageScale: number = 1;
  @State textContent: string = '';
  @State textTruncated: boolean = false;
  @State playerLoading: boolean = true;
  @State playerPrepared: boolean = false;
  @State playerPlaying: boolean = false;
  @State playerDuration: number = 0;
  @State playerProgress: number = 0;
  @State playerLive: boolean = false;
  @State sliderDragging: boolean = false;
  @State controlsVisible: boolean = true;
  @State playerBuffering: boolean = false;
  @State playbackRate: number = 1;
  @State speedMenuVisible: boolean = false;
  @State fullscreenVideo: boolean = false;
  @State immersive: boolean = false;
  @State mdBlocks: MdBlock[] = [];
  @State isMarkdown: boolean = false;

  private mediaUrl: string = '';
  private mediaHeaders: Record<string, string> = {};
  private isHlsSource: boolean = false;
  private surfaceId: string = '';
  private surfaceReady: boolean = false;
  private playerStarted: boolean = false;
  private avPlayer: media.AVPlayer | null = null;
  private localFd: fileIo.File | null = null;
  private baseScale: number = 1;
  private xController: XComponentController = new XComponentController();
  private controlsTimer: number = -1;
  private readonly speeds: number[] = [0.75, 1, 1.25, 1.5, 2];
  private backListener: BackListener = (): boolean => {
    return this.handleBack();
  };

  aboutToAppear(): void {
    // 打开预览时收起输入法，避免键盘遮挡图片/视频
    try {
      inputMethod.getController().stopInputSession().catch(() => {
        // 没有输入会话时忽略
      });
    } catch (err) {
      // 忽略输入法异常
    }
    backDispatcher.register(this.backListener);
    this.load();
  }

  aboutToDisappear(): void {
    backDispatcher.unregister(this.backListener);
    this.clearControlsTimer();
    this.exitFullscreen(false);
    this.releasePlayer();
    if (this.pixelMap !== null) {
      try {
        this.pixelMap.release();
      } catch (err) {
        // 忽略释放失败
      }
      this.pixelMap = null;
    }
  }

  private displayTitle(): string {
    if (this.title.length > 0) {
      return this.title;
    }
    if (this.item.name.length > 0) {
      return this.item.name;
    }
    return this.localPath;
  }

  private async resolveSource(): Promise<LinkPayload> {
    const directUrl = (this.item.url ?? '').trim();
    const directHeaders = this.item.headers;
    if (directUrl.length > 0 && (this.item.platform === 'direct' || this.item.platform === 'github')) {
      return { url: directUrl, headers: directHeaders };
    }
    try {
      const link = await coreApi().resolveDownloadLink(this.item, accountStore().cookiesJson());
      if (link.url.length > 0) {
        return link;
      }
    } catch (err) {
      if (directUrl.length > 0) {
        return { url: directUrl, headers: directHeaders };
      }
      throw err as Error;
    }
    if (directUrl.length > 0) {
      return { url: directUrl, headers: directHeaders };
    }
    throw new Error(L10n.t('解析核心没有返回可预览的直链', 'The resolver returned no preview URL'));
  }

  private async load(): Promise<void> {
    this.releasePlayer();
    this.pixelMap = null;
    this.textContent = '';
    this.textTruncated = false;
    this.mdBlocks = [];
    this.isMarkdown = isMarkdownFile(this.displayTitle().length > 0 ? this.displayTitle() : this.localPath);
    this.errorText = '';
    this.loading = true;
    this.playerLoading = true;
    this.playerPrepared = false;
    this.playerPlaying = false;
    this.playerDuration = 0;
    this.playerProgress = 0;
    this.playerLive = false;
    this.mediaUrl = '';
    this.mediaHeaders = {};
    this.isHlsSource = false;
    this.imageScale = 1;
    this.baseScale = 1;
    this.controlsVisible = true;
    this.playerBuffering = false;
    this.playbackRate = 1;
    this.speedMenuVisible = false;
    this.immersive = false;

    const name = this.displayTitle();
    const classifyName = name.length > 0 ? name : this.localPath;
    const kind = previewKindOf(classifyName);
    this.kind = kind;
    AppLog.info('preview', `open name=${classifyName} kind=${kind} local=${this.localPath.length > 0}`);
    if (kind === '') {
      this.loading = false;
      this.playerLoading = false;
      this.errorText = L10n.t('暂不支持预览此文件类型', 'Preview is not supported for this file type');
      return;
    }

    if (this.localPath.length === 0) {
      try {
        const link = await this.resolveSource();
        this.mediaUrl = link.url;
        this.mediaHeaders = link.headers ?? {};
        this.isHlsSource = isHlsUrl(this.mediaUrl);
        if (this.mediaUrl.length === 0) {
          throw new Error(L10n.t('没有可用的预览地址', 'No preview URL available'));
        }
      } catch (err) {
        const error = err as Error;
        this.loading = false;
        this.playerLoading = false;
        this.errorText = error.message;
        AppLog.warn('preview', `resolve failed: ${error.message}`);
        return;
      }
    }

    if (kind === 'image') {
      await this.loadImage();
    } else if (kind === 'text') {
      await this.loadText();
    } else {
      this.loading = false;
      this.maybeStartPlayer();
    }
  }

  private mergedHeaders(extra: Record<string, string>): Record<string, string> {
    const headers: Record<string, string> = {};
    for (const key of Object.keys(extra)) {
      headers[key] = extra[key];
    }
    for (const key of Object.keys(this.mediaHeaders)) {
      headers[key] = this.mediaHeaders[key];
    }
    return headers;
  }

  private async loadImage(): Promise<void> {
    this.loading = true;
    try {
      let pixelMap: image.PixelMap;
      if (this.localPath.length > 0) {
        const file = fileIo.openSync(this.localPath, fileIo.OpenMode.READ_ONLY);
        try {
          pixelMap = await image.createImageSource(file.fd).createPixelMap();
        } finally {
          fileIo.closeSync(file);
        }
      } else {
        const request = http.createHttp();
        try {
          const response = await request.request(this.mediaUrl, {
            method: http.RequestMethod.GET,
            header: this.mediaHeaders,
            expectDataType: http.HttpDataType.ARRAY_BUFFER,
            connectTimeout: 15000,
            readTimeout: 30000,
            usingCache: false
          });
          if (response.responseCode < 200 || response.responseCode >= 300) {
            throw new Error(L10n.t(`图片请求失败（HTTP ${response.responseCode}）`, `Image request failed (HTTP ${response.responseCode})`));
          }
          const data = response.result as ArrayBuffer;
          if (!data || data.byteLength === 0) {
            throw new Error(L10n.t('图片内容为空', 'Image content is empty'));
          }
          if (data.byteLength > IMAGE_PREVIEW_LIMIT_BYTES) {
            throw new Error(L10n.t('图片过大，暂不支持应用内预览', 'Image is too large to preview in the app'));
          }
          pixelMap = await image.createImageSource(data).createPixelMap();
        } finally {
          request.destroy();
        }
      }
      this.pixelMap = pixelMap;
      this.errorText = '';
    } catch (err) {
      const error = err as Error;
      this.errorText = error.message.length > 0
        ? error.message
        : L10n.t('图片加载失败', 'Failed to load image');
      AppLog.warn('preview', `image failed: ${this.errorText}`);
    } finally {
      this.loading = false;
    }
  }

  private strictDecode(bytes: Uint8Array, encoding: string): string {
    let end = bytes.length;
    let attempts = 0;
    while (end > 0 && attempts <= 3) {
      try {
        const view = end === bytes.length ? bytes : bytes.subarray(0, end);
        const decoder = util.TextDecoder.create(encoding, { fatal: true, ignoreBOM: false });
        const text = decoder.decodeToString(view);
        return text.startsWith('\uFEFF') ? text.substring(1) : text;
      } catch (err) {
        attempts++;
        end--;
      }
    }
    return '';
  }

  private decodeTextBytes(bytes: Uint8Array): string {
    if (bytes.length === 0) {
      return '';
    }
    const utf8 = this.strictDecode(bytes, 'utf-8');
    if (utf8.length > 0) {
      return utf8;
    }
    const gbk = this.strictDecode(bytes, 'gbk');
    if (gbk.length > 0) {
      return gbk;
    }
    try {
      return util.TextDecoder.create('iso-8859-1').decodeToString(bytes);
    } catch (err) {
      return '';
    }
  }

  private async loadText(): Promise<void> {
    this.loading = true;
    try {
      let text = '';
      let truncated = false;
      if (this.localPath.length > 0) {
        const stat = fileIo.statSync(this.localPath);
        const limit = Math.min(stat.size, TEXT_PREVIEW_LIMIT_BYTES);
        if (limit > 0) {
          const file = fileIo.openSync(this.localPath, fileIo.OpenMode.READ_ONLY);
          try {
            const buffer = new ArrayBuffer(limit);
            const read = fileIo.readSync(file.fd, buffer);
            text = this.decodeTextBytes(new Uint8Array(buffer, 0, read));
          } finally {
            fileIo.closeSync(file);
          }
        }
        truncated = stat.size > TEXT_PREVIEW_LIMIT_BYTES;
      } else {
        const request = http.createHttp();
        try {
          const response = await request.request(this.mediaUrl, {
            method: http.RequestMethod.GET,
            header: this.mergedHeaders({ 'Range': `bytes=0-${TEXT_PREVIEW_LIMIT_BYTES - 1}` }),
            expectDataType: http.HttpDataType.ARRAY_BUFFER,
            connectTimeout: 15000,
            readTimeout: 30000,
            usingCache: false,
            maxLimit: TEXT_PREVIEW_LIMIT_BYTES + 1
          });
          if (response.responseCode < 200 || response.responseCode >= 300) {
            throw new Error(L10n.t(`文本请求失败（HTTP ${response.responseCode}）`, `Text request failed (HTTP ${response.responseCode})`));
          }
          let bytes: Uint8Array;
          if (response.result instanceof ArrayBuffer) {
            bytes = new Uint8Array(response.result as ArrayBuffer);
          } else {
            bytes = new Uint8Array(0);
          }
          if (bytes.length > TEXT_PREVIEW_LIMIT_BYTES) {
            bytes = bytes.subarray(0, TEXT_PREVIEW_LIMIT_BYTES);
          }
          text = this.decodeTextBytes(bytes);
          let totalBytes = -1;
          const rawHeaders = response.header as Record<string, string>;
          if (rawHeaders) {
            for (const key of Object.keys(rawHeaders)) {
              const lower = key.toLowerCase();
              const value = rawHeaders[key];
              if (lower === 'content-range') {
                const slash = value.lastIndexOf('/');
                if (slash >= 0) {
                  totalBytes = Number(value.substring(slash + 1));
                }
              } else if (lower === 'content-length' && totalBytes < 0) {
                totalBytes = Number(value);
              }
            }
          }
          truncated = response.responseCode === 206 || totalBytes > TEXT_PREVIEW_LIMIT_BYTES ||
            (totalBytes < 0 && bytes.length >= TEXT_PREVIEW_LIMIT_BYTES);
        } finally {
          request.destroy();
        }
      }
      if (text.length > TEXT_PREVIEW_LIMIT_CHARS) {
        text = text.substring(0, TEXT_PREVIEW_LIMIT_CHARS);
        truncated = true;
      }
      this.textContent = text;
      this.textTruncated = truncated;
      if (this.isMarkdown && text.length > 0) {
        const baseUrl = this.localPath.length === 0 ? this.mediaUrl : '';
        const prepared = baseUrl.length > 0 ? absolutizeMarkdownLinks(text, baseUrl) : text;
        this.mdBlocks = parseMarkdown(prepared);
      } else {
        this.mdBlocks = [];
      }
      this.errorText = '';
      AppLog.info('preview', `text loaded chars=${text.length} markdown=${this.isMarkdown} blocks=${this.mdBlocks.length}`);
    } catch (err) {
      const error = err as Error;
      this.errorText = error.message.length > 0
        ? error.message
        : L10n.t('文本加载失败', 'Failed to load text');
      AppLog.warn('preview', `text failed: ${this.errorText}`);
    } finally {
      this.loading = false;
    }
  }

  private maybeStartPlayer(): void {
    if (this.kind !== 'video' && this.kind !== 'audio') {
      return;
    }
    if (this.playerStarted) {
      return;
    }
    if (this.kind === 'video' && !this.surfaceReady) {
      return;
    }
    if (this.localPath.length === 0 && this.mediaUrl.length === 0) {
      return;
    }
    this.playerStarted = true;
    this.startPlayer();
  }

  private async startPlayer(): Promise<void> {
    this.playerLoading = true;
    this.playerPrepared = false;
    this.playerPlaying = false;
    try {
      const player = await media.createAVPlayer();
      if (!this.playerStarted) {
        player.release().catch(() => {
          // 忽略释放错误
        });
        return;
      }
      this.avPlayer = player;
      player.on('stateChange', (state: media.AVPlayerState, reason: media.StateChangeReason) => {
        if (this.avPlayer !== player) {
          return;
        }
        if (state === 'initialized') {
          if (this.kind === 'video' && this.surfaceId.length > 0) {
            player.surfaceId = this.surfaceId;
          }
          player.prepare().catch((err: BusinessError) => {
            this.onPlayerError(err);
          });
        } else if (state === 'prepared') {
          this.playerPrepared = true;
          this.playerLoading = false;
          this.playerDuration = player.duration > 0 ? player.duration : 0;
          // HLS 直播源没有总时长（duration <= 0），显示直播标识并禁用进度拖动
          this.playerLive = this.isHlsSource && this.playerDuration <= 0;
          player.play().then(() => {
            if (this.avPlayer === player) {
              this.playerPlaying = true;
              this.playerLoading = false;
            }
          }).catch((err: BusinessError) => {
            this.onPlayerError(err);
          });
        } else if (state === 'playing') {
          this.playerPlaying = true;
          this.playerLoading = false;
          // 直播 HLS 可能只发 BUFFERING_START 不发 END，进入 playing 即视为缓冲结束
          this.playerBuffering = false;
          this.scheduleHideControls();
        } else if (state === 'paused') {
          this.playerPlaying = false;
          this.showControls();
        } else if (state === 'completed') {
          this.playerPlaying = false;
          if (this.playerDuration > 0) {
            this.playerProgress = this.playerDuration;
          }
          this.showControls();
        } else if (state === 'error') {
          if (this.errorText.length === 0) {
            this.onPlayerError();
          }
        }
      });
      player.on('timeUpdate', (time: number) => {
        if (this.avPlayer === player && !this.sliderDragging) {
          this.playerProgress = time;
        }
      });
      player.on('durationUpdate', (duration: number) => {
        if (this.avPlayer === player && duration > 0) {
          this.playerDuration = duration;
          this.playerLive = false;
        }
      });
      player.on('bufferingUpdate', (infoType: media.BufferingInfoType, value: number) => {
        if (this.avPlayer !== player) {
          return;
        }
        if (infoType === media.BufferingInfoType.BUFFERING_START) {
          // 直播 HLS 在模拟器上播放中仍会反复发 BUFFERING_START 却不发 END，
          // 会让白色缓冲圈常驻并挡住中央播放按钮；直播的加载态交给 loading/playing 状态判断
          if (!this.playerLive) {
            this.playerBuffering = true;
          }
        } else if (infoType === media.BufferingInfoType.BUFFERING_END) {
          this.playerBuffering = false;
          this.playerLoading = false;
        }
      });
      player.on('error', (err: BusinessError) => {
        if (this.avPlayer === player) {
          this.errorText = '';
          this.onPlayerError(err);
        }
      });
      if (this.localPath.length > 0) {
        const file = fileIo.openSync(this.localPath, fileIo.OpenMode.READ_ONLY);
        this.localFd = file;
        const stat = fileIo.statSync(this.localPath);
        const descriptor: media.AVFileDescriptor = {
          fd: file.fd,
          offset: 0,
          length: stat.size
        };
        player.fdSrc = descriptor;
      } else if (this.isHlsSource || Object.keys(this.mediaHeaders).length > 0) {
        // HLS 与带请求头的流媒体走 MediaSource（支持 HLS/HTTP-FLV/DASH 与自定义请求头）
        try {
          const source = media.createMediaSourceWithUrl(this.mediaUrl, this.mediaHeaders);
          const strategy: media.PlaybackStrategy = {
            preferredBufferDuration: 5,
            preferredBufferDurationForPlaying: 1
          };
          await player.setMediaSource(source, strategy);
        } catch (err) {
          AppLog.warn('preview', `setMediaSource failed, fallback to url: ${(err as BusinessError).message}`);
          if (this.avPlayer === player) {
            player.url = this.mediaUrl;
          }
        }
      } else {
        player.url = this.mediaUrl;
      }
    } catch (err) {
      this.onPlayerError(err as BusinessError);
    }
  }

  private onPlayerError(err?: BusinessError): void {
    const code = err !== undefined && err.code !== undefined ? err.code : 0;
    const detail = err !== undefined && err.message !== undefined ? err.message : '';
    this.playerLoading = false;
    this.playerPrepared = false;
    this.playerPlaying = false;
    if (this.errorText.length > 0) {
      return;
    }
    this.errorText = detail.length > 0
      ? L10n.t(`播放失败：${detail}`, `Playback failed: ${detail}`)
      : L10n.t(`播放失败${code > 0 ? `（${code}）` : ''}，格式可能不受支持`, `Playback failed${code > 0 ? ` (${code})` : ''}; format may be unsupported`);
    AppLog.warn('preview', `player failed code=${code} detail=${detail}`);
  }

  private closeLocalFd(): void {
    if (this.localFd !== null) {
      try {
        fileIo.closeSync(this.localFd);
      } catch (err) {
        // 忽略关闭失败
      }
      this.localFd = null;
    }
  }

  private releasePlayer(): void {
    this.clearControlsTimer();
    this.playerStarted = false;
    this.playerPrepared = false;
    this.playerPlaying = false;
    this.playerLoading = true;
    this.playerBuffering = false;
    const player = this.avPlayer;
    this.avPlayer = null;
    // fd 需要等 AVPlayer 释放后再关闭
    const pendingFd = this.localFd;
    this.localFd = null;
    const closeFd = (): void => {
      if (pendingFd !== null) {
        try {
          fileIo.closeSync(pendingFd);
        } catch (err) {
          // 忽略关闭失败
        }
      }
    };
    if (player !== null) {
      player.release().then(() => {
        closeFd();
      }).catch(() => {
        closeFd();
      });
    } else {
      closeFd();
    }
  }

  private clearControlsTimer(): void {
    if (this.controlsTimer >= 0) {
      clearTimeout(this.controlsTimer);
      this.controlsTimer = -1;
    }
  }

  private scheduleHideControls(): void {
    this.clearControlsTimer();
    if (!this.playerPlaying) {
      return;
    }
    this.controlsTimer = setTimeout(() => {
      if (this.playerPlaying && !this.sliderDragging && !this.speedMenuVisible) {
        this.controlsVisible = false;
      }
    }, 3200);
  }

  private showControls(): void {
    this.controlsVisible = true;
    this.scheduleHideControls();
  }

  private toggleControls(): void {
    if (this.controlsVisible) {
      this.clearControlsTimer();
      this.controlsVisible = false;
      this.speedMenuVisible = false;
    } else {
      this.showControls();
    }
  }

  private setPlaybackRate(rate: number): void {
    const player = this.avPlayer;
    this.speedMenuVisible = false;
    if (player === null || !this.playerPrepared) {
      return;
    }
    try {
      player.setPlaybackRate(rate);
      this.playbackRate = rate;
    } catch (err) {
      this.onPlayerError(err as BusinessError);
    }
    this.showControls();
  }

  private async setFullscreen(enabled: boolean): Promise<void> {
    if (this.fullscreenVideo === enabled) {
      return;
    }
    this.fullscreenVideo = enabled;
    this.immersive = enabled;
    try {
      const context = getContext(this) as common.UIAbilityContext;
      const win = await window.getLastWindow(context);
      await win.setWindowSystemBarEnable(enabled ? [] : ['status', 'navigation']);
    } catch (err) {
      // 系统栏切换失败时仍保持应用内沉浸布局
    }
    this.showControls();
  }

  private exitFullscreen(enabled: boolean): void {
    if (!this.fullscreenVideo) {
      return;
    }
    this.fullscreenVideo = false;
    this.immersive = false;
    if (enabled) {
      this.restoreSystemBars();
    }
  }

  private async restoreSystemBars(): Promise<void> {
    try {
      const context = getContext(this) as common.UIAbilityContext;
      const win = await window.getLastWindow(context);
      await win.setWindowSystemBarEnable(['status', 'navigation']);
    } catch (err) {
      // 忽略恢复失败
    }
  }

  private copyText(text: string): void {
    try {
      const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
      pasteboard.getSystemPasteboard().setDataSync(data);
    } catch (err) {
      // 忽略剪贴板失败
    }
  }

  private rateLabel(): string {
    if (Math.abs(this.playbackRate - 1) < 0.001) {
      return L10n.t('倍速', 'Speed');
    }
    return `${this.playbackRate}x`;
  }

  private togglePlayback(): void {
    const player = this.avPlayer;
    if (player === null || !this.playerPrepared) {
      return;
    }
    if (this.playerPlaying) {
      // 直播 HLS 在部分设备上 pause() 的 Promise 与 paused 状态都不回调（画面其实已停），先乐观更新 UI
      this.playerPlaying = false;
      this.playerLoading = false;
      this.playerBuffering = false;
      this.showControls();
      player.pause().then(() => {
        if (this.avPlayer === player) {
          this.playerPlaying = false;
          this.playerBuffering = false;
          this.showControls();
        }
      }).catch((err: BusinessError) => {
        this.onPlayerError(err);
      });
      return;
    }
    if (this.playerDuration > 0 && this.playerProgress >= this.playerDuration - 80) {
      player.seek(0);
      this.playerProgress = 0;
    }
    // 直播 HLS 的 play() 可能要数秒才 resolve，先乐观切到播放态并启动自动隐藏
    this.playerPlaying = true;
    this.playerLoading = false;
    this.scheduleHideControls();
    player.play().then(() => {
      if (this.avPlayer === player) {
        this.playerPlaying = true;
        this.scheduleHideControls();
      }
    }).catch((err: BusinessError) => {
      if (this.avPlayer === player) {
        this.playerPlaying = false;
        this.showControls();
      }
      this.onPlayerError(err);
    });
  }

  private seekTo(value: number): void {
    const player = this.avPlayer;
    if (player === null || !this.playerPrepared) {
      return;
    }
    const target = Math.max(0, Math.min(this.playerDuration, value));
    player.seek(target);
    this.playerProgress = target;
  }

  private formatTime(ms: number): string {
    const seconds = Math.max(0, Math.floor(ms / 1000));
    const min = Math.floor(seconds / 60);
    const sec = seconds % 60;
    return `${min}:${sec < 10 ? '0' : ''}${sec}`;
  }

  private close(): void {
    this.clearControlsTimer();
    this.releasePlayer();
    if (this.fullscreenVideo) {
      this.fullscreenVideo = false;
      this.immersive = false;
      this.restoreSystemBars();
    }
    this.onClose();
  }

  /**
   * 系统返回键：全屏视频先退出全屏，否则关闭预览回到来源页面。
   * 返回 true 消费事件，避免退到桌面（Index 的 onBackPress / NavDestination.onBackPressed 调用）。
   */
  private handleBack(): boolean {
    if (this.fullscreenVideo) {
      this.exitFullscreen(true);
      this.showControls();
      return true;
    }
    this.close();
    return true;
  }

  @Builder
  topBar() {
    Row() {
      Button(L10n.t('返回', 'Back'))
        .height(36)
        .fontSize(13)
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .onClick(() => {
          this.close();
        })
      Column() {
        Row() {
          Text(this.displayTitle().length > 0 ? this.displayTitle() : L10n.t('预览', 'Preview'))
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.font_primary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          if (this.kind.length > 0) {
            Text(L10n.t(previewKindLabel(this.kind), this.kind))
              .fontSize(10)
              .fontColor($r('sys.color.brand'))
              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
              .backgroundColor($r('sys.color.comp_background_tertiary'))
              .borderRadius(6)
              .margin({ left: 6 })
          }
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      .margin({ left: 4 })

      if (this.canDownload) {
        Button(L10n.t('下载', 'Download'))
          .height(36)
          .fontSize(13)
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .onClick(() => {
            this.onDownload();
          })
      }
    }
    .width('100%')
    .padding({ left: 10, right: 12, top: 8, bottom: 8 })
    .backgroundColor($r('sys.color.background_primary'))
  }

  @Builder
  loadingOverlay() {
    Column() {
      LoadingProgress()
        .width(36)
        .height(36)
        .color($r('sys.color.brand'))
      Text(this.kind === 'text'
        ? L10n.t('正在读取文本…', 'Loading text...')
        : this.kind === 'image'
          ? L10n.t('正在加载图片…', 'Loading image...')
          : this.mediaUrl.length === 0 && this.localPath.length === 0
            ? L10n.t('正在获取预览地址…', 'Resolving preview URL...')
            : L10n.t('正在准备播放…', 'Preparing playback...'))
        .fontSize(13)
        .fontColor($r('sys.color.font_secondary'))
        .margin({ top: 10 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor(this.kind === 'video' ? '#99000000' : Color.Transparent)
  }

  @Builder
  errorOverlay() {
    Column() {
      SymbolGlyph($r('sys.symbol.exclamationmark_circle_fill'))
        .fontSize(36)
        .fontColor(['#FFB020'])
      Text(this.errorText)
        .fontSize(13)
        .fontColor($r('sys.color.font_primary'))
        .textAlign(TextAlign.Center)
        .lineHeight(19)
        .margin({ top: 10 })
        .constraintSize({ maxWidth: 420 })
      Row() {
        Button(L10n.t('重试', 'Retry'))
          .height(38)
          .fontSize(13)
          .buttonStyle(ButtonStyleMode.EMPHASIZED)
          .onClick(() => {
            this.load();
          })
        Button(L10n.t('关闭', 'Close'))
          .height(38)
          .fontSize(13)
          .buttonStyle(ButtonStyleMode.NORMAL)
          .margin({ left: 10 })
          .onClick(() => {
            this.close();
          })
      }
      .margin({ top: 16 })
    }
    .width('100%')
    .height('100%')
    .padding(24)
    .justifyContent(FlexAlign.Center)
    .backgroundColor($r('sys.color.background_secondary'))
  }

  @Builder
  imageBody() {
    Stack() {
      if (this.pixelMap !== null) {
        Image(this.pixelMap as image.PixelMap)
          .width('100%')
          .height('100%')
          .objectFit(ImageFit.Contain)
          .scale({ x: this.imageScale, y: this.imageScale })
          .animation({ duration: 120, curve: Curve.EaseOut })
          .gesture(
            GestureGroup(GestureMode.Parallel,
              PinchGesture()
                .onActionStart(() => {
                  this.baseScale = this.imageScale;
                })
                .onActionUpdate((event: GestureEvent) => {
                  const next = this.baseScale * event.scale;
                  this.imageScale = next < 1 ? 1 : (next > 5 ? 5 : next);
                })
                .onActionEnd(() => {
                  this.baseScale = this.imageScale;
                }),
              TapGesture({ count: 2 })
                .onAction(() => {
                  this.imageScale = 1;
                  this.baseScale = 1;
                })
            )
          )
      }
      if (this.loading) {
        this.loadingOverlay()
      }
      if (this.imageScale > 1.01 && this.pixelMap !== null) {
        Row() {
          Text(L10n.t(`缩放 ${Math.round(this.imageScale * 100)}%`, `Zoom ${Math.round(this.imageScale * 100)}%`))
            .fontSize(11)
            .fontColor(Color.White)
            .margin({ right: 8 })
          Button(L10n.t('还原', 'Reset'))
            .height(30)
            .fontSize(12)
            .fontColor(Color.White)
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .onClick(() => {
              this.imageScale = 1;
              this.baseScale = 1;
            })
        }
        .padding({ left: 10, right: 4, top: 2, bottom: 2 })
        .backgroundColor('#99000000')
        .borderRadius(16)
        .position({ right: 16, bottom: 20 })
      }
      if (this.pixelMap !== null && !this.loading) {
        Text(L10n.t('双指缩放，双击还原', 'Pinch to zoom, double tap to reset'))
          .fontSize(11)
          .fontColor(Color.White)
          .padding({ left: 10, right: 10, top: 5, bottom: 5 })
          .backgroundColor('#77000000')
          .borderRadius(14)
          .position({ left: 16, bottom: 20 })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#000000')
  }

  @Builder
  speedMenu() {
    Column() {
      ForEach(this.speeds, (rate: number) => {
        Row() {
          Text(`${rate}x`)
            .fontSize(13)
            .fontColor(Math.abs(rate - this.playbackRate) < 0.001
              ? $r('sys.color.brand')
              : Color.White)
            .fontWeight(Math.abs(rate - this.playbackRate) < 0.001 ? FontWeight.Medium : FontWeight.Regular)
        }
        .width('100%')
        .height(36)
        .justifyContent(FlexAlign.Center)
        .backgroundColor(Math.abs(rate - this.playbackRate) < 0.001 ? '#33FFFFFF' : Color.Transparent)
        .borderRadius(8)
        .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.96 })
        .onClick(() => {
          this.setPlaybackRate(rate);
        })
      }, (rate: number) => `${rate}`)
    }
    .width(96)
    .padding(4)
    .borderRadius(12)
    .backgroundColor('#CC000000')
  }

  @Builder
  mediaControls() {
      // 底部渐变遮罩与控制栏（仿安卓 Media3 PlayerView）
      Column() {
        Row() {
          Button() {
            SymbolGlyph(this.playerPlaying ? $r('sys.symbol.pause_fill') : $r('sys.symbol.play_fill'))
              .fontSize(24)
              .fontColor([Color.White])
          }
          .width(42)
          .height(42)
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .enabled(this.playerPrepared)
          .onClick(() => {
            this.togglePlayback();
          })

          Text(this.playerLive ? L10n.t('直播', 'Live') : this.formatTime(this.playerProgress))
            .fontSize(12)
            .fontColor(this.playerLive ? '#FFB020' : Color.White)
            .fontWeight(this.playerLive ? FontWeight.Medium : FontWeight.Regular)
            .width(46)
            .textAlign(TextAlign.Center)

          Slider({
            value: this.playerLive ? 0 : this.playerProgress,
            min: 0,
            max: this.playerDuration > 0 ? this.playerDuration : 1,
            step: 100
          })
            .layoutWeight(1)
            .trackColor('#66FFFFFF')
            .selectedColor(Color.White)
            .blockColor(Color.White)
            .trackThickness(3)
            .enabled(this.playerPrepared && !this.playerLive)
            .onChange((value: number, mode: SliderChangeMode) => {
              if (this.playerLive) {
                return;
              }
              this.playerProgress = value;
              if (mode === SliderChangeMode.Begin || mode === SliderChangeMode.Moving) {
                this.sliderDragging = true;
                this.clearControlsTimer();
              } else {
                this.sliderDragging = false;
                this.seekTo(value);
                this.showControls();
              }
            })

          Text(this.playerLive ? '' : this.formatTime(this.playerDuration))
            .fontSize(12)
            .fontColor(Color.White)
            .width(46)
            .textAlign(TextAlign.Center)

          Button(L10n.t(this.rateLabel(), this.rateLabel()))
            .height(34)
            .fontSize(12)
            .fontColor(Color.White)
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .enabled(this.playerPrepared)
            .margin({ left: 4 })
            .onClick(() => {
              this.speedMenuVisible = !this.speedMenuVisible;
              this.clearControlsTimer();
              this.controlsVisible = true;
            })

          Button() {
            SymbolGlyph(this.fullscreenVideo ? $r('sys.symbol.full_screen') : $r('sys.symbol.full_screen'))
              .fontSize(22)
              .fontColor([Color.White])
          }
          .width(42)
          .height(42)
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .onClick(() => {
            this.setFullscreen(!this.fullscreenVideo);
          })
        }
        .width('100%')
        .padding({ left: 8, right: 8, top: 6, bottom: 10 })
      }
      .width('100%')
      .linearGradient({
        direction: GradientDirection.Bottom,
        colors: [['#00000000', 0.0], ['#B3000000', 0.55], ['#E6000000', 1.0]]
      })
  }

  @Builder
  videoBody() {
    Stack() {
      XComponent({
        id: 'shiyun_preview_surface',
        type: XComponentType.SURFACE,
        controller: this.xController
      })
        .width('100%')
        .height('100%')
        .onLoad(() => {
          this.surfaceId = this.xController.getXComponentSurfaceId();
          this.surfaceReady = true;
          this.maybeStartPlayer();
        })

      // SURFACE 类型的 XComponent 不派发 onClick，且与触控层同时挂点击会双触发把控制条又隐藏掉，只保留这一层
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('#01000000')
        .onClick(() => {
          this.toggleControls();
        })

      if (this.loading || (this.playerLoading && !this.playerBuffering)) {
        this.loadingOverlay()
      } else if (this.playerBuffering) {
        Column() {
          LoadingProgress()
            .width(44)
            .height(44)
            .color(Color.White)
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor('#66000000')
        .hitTestBehavior(HitTestMode.None)
      }

      if (this.immersive && this.controlsVisible) {
        Row() {
          Button(L10n.t('返回', 'Back'))
            .height(36)
            .fontSize(13)
            .fontColor(Color.White)
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .onClick(() => {
              this.setFullscreen(false);
            })
          Text(this.displayTitle())
            .layoutWeight(1)
            .fontSize(15)
            .fontColor(Color.White)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .margin({ left: 4 })
        }
        .width('100%')
        .padding({ left: 12, right: 16, top: 12, bottom: 12 })
        .linearGradient({
          direction: GradientDirection.Bottom,
          colors: [['#B3000000', 0.0], ['#00000000', 1.0]]
        })
        .position({ left: 0, top: 0 })
      }

      // 控制层常驻，用 Visibility 切换显隐：反复创建/销毁带 transition 的覆盖层后模拟器会丢触控
      Column() {
        Stack() {
          // 播放/暂停居中大按钮，仿 PlayerView；作为控制层子节点，点击优先于外层空白处切换
          if (this.playerPrepared && !this.playerBuffering) {
            Button() {
              SymbolGlyph(this.playerPlaying ? $r('sys.symbol.pause_fill') : $r('sys.symbol.play_fill'))
                .fontSize(42)
                .fontColor([Color.White])
            }
            .width(72)
            .height(72)
            .borderRadius(36)
            .backgroundColor('#66000000')
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .onClick(() => {
              this.togglePlayback();
            })
          }
        }
        .width('100%')
        .layoutWeight(1)

        this.mediaControls()
      }
      .width('100%')
      .height('100%')
      .visibility(this.controlsVisible ? Visibility.Visible : Visibility.None)
      .onClick(() => {
        this.toggleControls();
      })

      if (this.controlsVisible && this.speedMenuVisible) {
          Column() {
            this.speedMenu()
          }
          .width('100%')
          .height('100%')
          .justifyContent(FlexAlign.End)
          .alignItems(HorizontalAlign.End)
          .padding({ right: 72, bottom: 64 })
        }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#000000')
  }

  @Builder
  audioBody() {
    Column() {
      Stack() {
        SymbolGlyph($r('sys.symbol.music'))
          .fontSize(56)
          .fontColor([$r('sys.color.brand')])
      }
      .width(120)
      .height(120)
      .borderRadius(32)
      .backgroundColor($r('sys.color.comp_background_tertiary'))
      .margin({ top: 48 })

      Text(this.displayTitle().length > 0 ? this.displayTitle() : L10n.t('音频', 'Audio'))
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('sys.color.font_primary'))
        .textAlign(TextAlign.Center)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .margin({ top: 24, left: 24, right: 24 })

      if (this.playerLoading) {
        Column() {
          LoadingProgress()
            .width(28)
            .height(28)
            .color($r('sys.color.brand'))
          Text(L10n.t('正在准备播放…', 'Preparing playback...'))
            .fontSize(12)
            .fontColor($r('sys.color.font_secondary'))
            .margin({ top: 8 })
        }
        .margin({ top: 36 })
      } else {
        Column() {
          Slider({
            value: this.playerLive ? 0 : this.playerProgress,
            min: 0,
            max: this.playerDuration > 0 ? this.playerDuration : 1,
            step: 100
          })
            .width('100%')
            .trackColor($r('sys.color.comp_divider'))
            .selectedColor($r('sys.color.brand'))
            .enabled(this.playerPrepared && !this.playerLive)
            .onChange((value: number, mode: SliderChangeMode) => {
              if (this.playerLive) {
                return;
              }
              this.playerProgress = value;
              if (mode === SliderChangeMode.Begin || mode === SliderChangeMode.Moving) {
                this.sliderDragging = true;
              } else {
                this.sliderDragging = false;
                this.seekTo(value);
              }
            })
          Row() {
            Text(this.playerLive ? L10n.t('直播', 'Live') : this.formatTime(this.playerProgress))
              .fontSize(11)
              .fontColor(this.playerLive ? '#FFB020' : $r('sys.color.font_secondary'))
            Blank()
            Text(this.playerLive ? '' : this.formatTime(this.playerDuration))
              .fontSize(11)
              .fontColor($r('sys.color.font_secondary'))
          }
          .width('100%')

          Button() {
            SymbolGlyph(this.playerPlaying ? $r('sys.symbol.pause_fill') : $r('sys.symbol.play_fill'))
              .fontSize(32)
              .fontColor([$r('sys.color.font_on_primary')])
          }
          .width(64)
          .height(64)
          .borderRadius(32)
          .backgroundColor($r('sys.color.brand'))
          .enabled(this.playerPrepared)
          .margin({ top: 18 })
          .onClick(() => {
            this.togglePlayback();
          })
        }
        .width('100%')
        .padding({ left: 32, right: 32 })
        .margin({ top: 36 })
      }
    }
    .width('100%')
    .height('100%')
    .alignItems(HorizontalAlign.Center)
    .backgroundColor($r('sys.color.background_secondary'))
  }

  @Builder
  inlineSpans(segments: MdInline[], baseSize: number, defaultColor: ResourceColor) {
    Text() {
      ForEach(segments, (seg: MdInline) => {
        Span(seg.text)
          .fontSize(seg.code ? baseSize - 1 : baseSize)
          .fontColor(seg.link.length > 0 ? $r('sys.color.brand') : (seg.code ? $r('sys.color.brand') : defaultColor))
          .fontWeight(seg.bold ? FontWeight.Bold : FontWeight.Normal)
          .fontStyle(seg.italic ? FontStyle.Italic : FontStyle.Normal)
          .fontFamily(seg.code ? 'monospace' : '')
          .decoration({
            type: seg.strike ? TextDecorationType.LineThrough : (seg.link.length > 0 ? TextDecorationType.Underline : TextDecorationType.None),
            color: seg.link.length > 0 ? $r('sys.color.brand') : defaultColor
          })
      }, (seg: MdInline, index: number) => `${index}|${seg.text}|${seg.link}`)
    }
    .width('100%')
    .lineHeight(baseSize * 1.5)
    .copyOption(CopyOptions.LocalDevice)
  }

  private headingSize(level: number): number {
    if (level <= 1) {
      return 22;
    }
    if (level === 2) {
      return 19;
    }
    if (level === 3) {
      return 17;
    }
    if (level === 4) {
      return 15;
    }
    return 14;
  }

  @Builder
  markdownBlock(block: MdBlock) {
    if (block.type === 'heading') {
      Column() {
        Text() {
          ForEach(block.items, (seg: MdInline) => {
            Span(seg.text)
              .fontSize(this.headingSize(block.level))
              .fontColor($r('sys.color.font_primary'))
              .fontWeight(FontWeight.Bold)
              .fontStyle(seg.italic ? FontStyle.Italic : FontStyle.Normal)
              .decoration({
                type: seg.link.length > 0 ? TextDecorationType.Underline : TextDecorationType.None,
                color: $r('sys.color.brand')
              })
          }, (seg: MdInline, index: number) => `${index}|${seg.text}`)
        }
        .width('100%')
        .lineHeight(this.headingSize(block.level) * 1.35)
        .copyOption(CopyOptions.LocalDevice)
      }
      .width('100%')
      .padding({ top: block.level <= 2 ? 10 : 6, bottom: block.level <= 2 ? 6 : 4 })
      .border({
        width: { bottom: block.level <= 2 ? 1 : 0 },
        color: $r('sys.color.comp_divider')
      })
      .margin({ top: block.level <= 2 ? 6 : 2, bottom: block.level <= 2 ? 6 : 2 })
    } else if (block.type === 'paragraph') {
      Column() {
        this.inlineSpans(block.items, 14, $r('sys.color.font_primary'))
      }
      .width('100%')
      .margin({ top: 4, bottom: 4 })
    } else if (block.type === 'code') {
      Column() {
        if (block.lang.length > 0) {
          Text(block.lang)
            .width('100%')
            .fontSize(10)
            .fontColor($r('sys.color.font_secondary'))
            .margin({ bottom: 4 })
        }
        Scroll() {
          Text(block.text.length > 0 ? block.text : ' ')
            .width('100%')
            .fontSize(12)
            .fontFamily('monospace')
            .fontColor($r('sys.color.font_primary'))
            .lineHeight(18)
            .copyOption(CopyOptions.LocalDevice)
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .width('100%')
      }
      .width('100%')
      .padding(12)
      .backgroundColor($r('sys.color.comp_background_tertiary'))
      .borderRadius(10)
      .margin({ top: 6, bottom: 6 })
    } else if (block.type === 'quote') {
      Column() {
        ForEach(block.lines, (line: MdInline[], index: number) => {
          if (index < 6) {
            this.inlineSpans(line, 13, $r('sys.color.font_secondary'))
          }
        }, (line: MdInline[], index: number) => `${index}`)
      }
      .width('100%')
      .padding({ left: 12, right: 8, top: 6, bottom: 6 })
      .border({ width: { left: 3 }, color: $r('sys.color.brand') })
      .backgroundColor($r('sys.color.comp_background_tertiary'))
      .margin({ top: 6, bottom: 6 })
    } else if (block.type === 'list') {
      Column() {
        ForEach(block.lines, (row: MdInline[], index: number) => {
          Row() {
            Text(this.markerAt(block, index))
              .fontSize(14)
              .fontColor($r('sys.color.font_secondary'))
              .width(28)
              .margin({ left: 4 })
            Column() {
              this.inlineSpans(row, 14, $r('sys.color.font_primary'))
            }
            .layoutWeight(1)
          }
          .width('100%')
          .alignItems(VerticalAlign.Top)
          .padding({ top: 2, bottom: 2 })
        }, (row: MdInline[], index: number) => `${index}`)
      }
      .width('100%')
      .margin({ top: 2, bottom: 2 })
    } else if (block.type === 'hr') {
      Divider()
        .color($r('sys.color.comp_divider'))
        .margin({ top: 10, bottom: 10 })
    } else if (block.type === 'image') {
      Column() {
        Image(block.imageUrl.length > 0 ? block.imageUrl : undefined)
          .width('100%')
          .constraintSize({ maxHeight: 320 })
          .objectFit(ImageFit.Contain)
          .borderRadius(8)
      }
      .width('100%')
      .margin({ top: 6, bottom: 6 })
    }
  }

  private markerAt(block: MdBlock, index: number): string {
    if (!block.ordered) {
      return '•';
    }
    const parts = block.marker.split('|');
    if (index < parts.length && parts[index].length > 0) {
      return parts[index];
    }
    return `${index + 1}.`;
  }

  @Builder
  textBody() {
    Column() {
      if (this.textTruncated) {
        Text(L10n.t('已截断，完整内容请下载后查看（仅读取前 512KB）', 'Truncated; download for the full text (first 512 KB only)'))
          .width('100%')
          .fontSize(11)
          .fontColor($r('sys.color.font_secondary'))
          .padding({ left: 16, right: 16, top: 8, bottom: 4 })
      }
      if (this.isMarkdown && this.mdBlocks.length > 0) {
        Scroll() {
          Column() {
            ForEach(this.mdBlocks, (block: MdBlock) => {
              this.markdownBlock(block)
            }, (block: MdBlock, index: number) => `${index}|${block.type}|${block.text}|${block.lines.length}`)
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .padding({ left: 16, right: 16, top: 8, bottom: 28 })
        }
        .layoutWeight(1)
        .width('100%')
        .align(Alignment.TopStart)
        .scrollBar(BarState.Auto)
        .edgeEffect(EdgeEffect.Spring)
      } else {
        Scroll() {
          Text(this.textContent.length > 0 ? this.textContent : L10n.t('（空文件）', '(empty file)'))
            .width('100%')
            .fontSize(13)
            .fontFamily('monospace')
            .fontColor($r('sys.color.font_primary'))
            .lineHeight(20)
            .copyOption(CopyOptions.LocalDevice)
            .textAlign(TextAlign.Start)
            .padding({ left: 16, right: 16, top: 8, bottom: 24 })
        }
        .layoutWeight(1)
        .width('100%')
        .align(Alignment.TopStart)
        .scrollBar(BarState.Auto)
        .edgeEffect(EdgeEffect.Spring)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('sys.color.background_secondary'))
  }

  build() {
    Column() {
      if (!this.immersive) {
        this.topBar()
      }
      Stack() {
        if (this.kind === 'image') {
          this.imageBody()
        } else if (this.kind === 'video') {
          this.videoBody()
        } else if (this.kind === 'audio') {
          this.audioBody()
        } else if (this.kind === 'text') {
          this.textBody()
        }
        if (this.errorText.length > 0) {
          this.errorOverlay()
        } else if (this.loading && this.kind === 'text') {
          this.loadingOverlay()
        }
      }
      .layoutWeight(1)
      .width('100%')
      .backgroundColor(this.kind === 'video' ? '#000000' : $r('sys.color.background_secondary'))
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('sys.color.background_secondary'))
  }
}
