/**
 * TurboDL 下载引擎（libturbodl_engine.so）的 ArkTS 封装。
 * 原生 NAPI 模块见 entry/src/main/cpp/shiyun_download_napi.cpp。
 */
import { common } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import {
  capabilities,
  control,
  create,
  forget,
  poll,
  query,
  setMaxActiveTasks,
  setSpeedLimit,
  submit,
  EngineEvent,
  EngineSnapshot,
  SubmitOptions
} from 'libshiyun_download.so';

export class EngineTaskState {
  static readonly QUEUED: number = 0;
  static readonly PROBING: number = 1;
  static readonly TRANSFERRING: number = 2;
  static readonly PAUSING: number = 3;
  static readonly PAUSED: number = 4;
  static readonly VERIFYING: number = 5;
  static readonly COMPLETED: number = 6;
  static readonly FAILED: number = 7;
  static readonly CANCELLED: number = 8;
}

export class EngineCommand {
  static readonly PAUSE: number = 1;
  static readonly RESUME: number = 2;
  static readonly CANCEL: number = 3;
}

export class TurboDownloadEngine {
  private handle: number = -1;
  private caPath: string = '';

  init(context: common.UIAbilityContext): void {
    if (this.handle >= 0) {
      return;
    }
    const engineDir = `${context.filesDir}/engine`;
    this.ensureDir(engineDir);
    this.caPath = this.prepareCaBundle(context);
    // 与安卓原生引擎预览（NativePreview.engine）对齐：
    // - maxActiveTasks=16，maxTotalConnections=512（设置里的 512 线程必须能真正用满；
    //   之前写死 32 会导致选 512 线程时实际只跑 32 路）
    // - bufferBudget=64 MiB（高并发 + 16 MiB 大窗无停顿异步写盘；低于 81920 字节会被引擎判 TD_INVALID）
    this.handle = create(engineDir, 16, 512, 64 * 1024 * 1024);
  }

  isReady(): boolean {
    return this.handle >= 0;
  }

  caBundlePath(): string {
    return this.caPath;
  }

  getCapabilities(): string {
    if (!this.isReady()) {
      return '{}';
    }
    return capabilities();
  }

  submitDownload(options: SubmitOptions): number {
    if (!this.isReady()) {
      throw new Error('Download engine is not initialized');
    }
    if (options.caBundle === undefined || options.caBundle.length === 0) {
      options.caBundle = this.caPath;
    }
    return submit(this.handle, options);
  }

  pollEvents(capacity: number): EngineEvent[] {
    if (!this.isReady()) {
      return [];
    }
    return poll(this.handle, capacity);
  }

  queryTask(taskId: number): EngineSnapshot {
    return query(this.handle, taskId);
  }

  sendControl(taskId: number, command: number): void {
    if (!this.isReady()) {
      return;
    }
    control(this.handle, taskId, command);
  }

  forgetTask(taskId: number): void {
    if (!this.isReady()) {
      return;
    }
    forget(this.handle, taskId);
  }

  setMaxActiveTasks(maxActiveTasks: number): void {
    if (!this.isReady()) {
      return;
    }
    setMaxActiveTasks(this.handle, maxActiveTasks);
  }

  setSpeedLimit(bytesPerSecond: number): void {
    if (!this.isReady()) {
      return;
    }
    setSpeedLimit(this.handle, bytesPerSecond);
  }

  private ensureDir(dir: string): void {
    let exists = false;
    try {
      exists = fileIo.accessSync(dir);
    } catch (err) {
      exists = false;
    }
    if (!exists) {
      fileIo.mkdirSync(dir, true);
    }
  }

  /** 把随包 cacert.pem 释放到沙盒，供 curl/LibreSSL 做证书校验。 */
  private prepareCaBundle(context: common.UIAbilityContext): string {
    const target = `${context.filesDir}/cacert.pem`;
    try {
      if (fileIo.accessSync(target)) {
        return target;
      }
      const bytes = context.resourceManager.getRawFileContentSync('cacert.pem');
      const file = fileIo.openSync(
        target,
        fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC
      );
      try {
        fileIo.writeSync(file.fd, bytes.buffer as ArrayBuffer);
      } finally {
        fileIo.closeSync(file);
      }
      return target;
    } catch (err) {
      return '';
    }
  }
}
