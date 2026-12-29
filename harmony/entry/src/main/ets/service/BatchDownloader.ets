import { sanitizeFileName } from '../common/Format';
import { L10n } from '../common/L10n';
import { coreApi } from '../core/CoreBridge';
import { ResolvedItem } from '../model/Models';
import { downloadService } from './DownloadService';

/** 批量下载的一个待处理项：文件 + 相对下载目录的子目录（根目录文件为空字符串）。 */
export interface BatchDownloadEntry {
  item: ResolvedItem;
  relativeDir: string;
}

export interface BatchCollectResult {
  entries: BatchDownloadEntry[];
  failCount: number;
  firstFailReason: string;
  interrupted: boolean;
}

export interface BatchRunResult {
  okCount: number;
  failCount: number;
  firstFailReason: string;
  interrupted: boolean;
}

const MAX_FOLDER_DEPTH: number = 12;

/**
 * 解析结果批量下载（对应 Android ResolveViewModel.downloadFiles）：
 * 先把选中的文件夹递归展开为文件列表（保持目录结构），再逐个取直链加入下载队列；可中断，已入队的任务保留。
 */
export class BatchDownloader {
  private cancelRequested: boolean = false;

  cancel(): void {
    this.cancelRequested = true;
  }

  /** 递归展开选中的文件/文件夹。文件夹内的文件 relativeDir 为「文件夹/子目录」相对路径。 */
  async collect(
    items: ResolvedItem[],
    cookiesJson: string,
    onStatus: (text: string) => void
  ): Promise<BatchCollectResult> {
    const result: BatchCollectResult = {
      entries: [],
      failCount: 0,
      firstFailReason: '',
      interrupted: false
    };
    onStatus(L10n.t('正在收集文件…', 'Collecting files…'));
    for (const item of items) {
      if (this.cancelRequested) {
        result.interrupted = true;
        break;
      }
      await this.collectItem(item, '', cookiesJson, result, 0);
    }
    return result;
  }

  private async collectItem(
    item: ResolvedItem,
    relativeDir: string,
    cookiesJson: string,
    result: BatchCollectResult,
    depth: number
  ): Promise<void> {
    if (this.cancelRequested) {
      return;
    }
    if (!item.isDir) {
      result.entries.push({ item: item, relativeDir: relativeDir });
      return;
    }
    if (depth >= MAX_FOLDER_DEPTH) {
      return;
    }
    const folderName = sanitizeFileName(item.name.length > 0 ? item.name : 'folder');
    const dirPrefix = relativeDir.length > 0 ? `${relativeDir}/${folderName}` : folderName;
    let children: ResolvedItem[] = [];
    try {
      children = await coreApi().listShareDir(item, cookiesJson);
    } catch (err) {
      const error = err as Error;
      result.failCount++;
      if (result.firstFailReason.length === 0) {
        result.firstFailReason = error.message.length > 0
          ? error.message
          : L10n.t('无法读取文件夹', 'Failed to list folder');
      }
      return;
    }
    for (const child of children) {
      if (this.cancelRequested) {
        return;
      }
      await this.collectItem(child, dirPrefix, cookiesJson, result, depth + 1);
    }
  }

  /** 逐个取直链并入队；单条失败只记录原因，不中断其余项。 */
  async run(
    entries: BatchDownloadEntry[],
    onProgress: (done: number, total: number) => void
  ): Promise<BatchRunResult> {
    const result: BatchRunResult = {
      okCount: 0,
      failCount: 0,
      firstFailReason: '',
      interrupted: false
    };
    for (let i = 0; i < entries.length; i++) {
      if (this.cancelRequested) {
        result.interrupted = true;
        break;
      }
      onProgress(i + 1, entries.length);
      try {
        await downloadService().start(entries[i].item, '', entries[i].relativeDir);
        result.okCount++;
      } catch (err) {
        const error = err as Error;
        result.failCount++;
        if (result.firstFailReason.length === 0) {
          result.firstFailReason = error.message.length > 0
            ? error.message
            : L10n.t('未获取到下载直链', 'No download URL returned');
        }
      }
    }
    return result;
  }
}
