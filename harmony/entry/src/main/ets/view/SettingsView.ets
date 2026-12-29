import { common } from '@kit.AbilityKit';
import { pasteboard } from '@kit.BasicServicesKit';
import { fileIo } from '@kit.CoreFileKit';
import { http } from '@kit.NetworkKit';
import { AppLog } from '../common/AppLog';
import { formatSpeed } from '../common/Format';
import { L10n, Lang } from '../common/L10n';
import { platformLabel, platformLogo, ProviderInfo, SUPPORTED_PROVIDERS } from '../common/Providers';
import { accountStore } from '../data/AccountStore';
import {
  applyGithubMirror,
  CONNECTION_CHOICES,
  defaultDownloadSettings,
  DOH_PRESETS,
  DohPreset,
  DownloadSettings,
  loadDownloadSettings,
  MAX_ACTIVE_CHOICES,
  RETRY_CHOICES,
  saveDownloadSettings,
  SPEED_LIMIT_CHOICES_BPS,
  speedLimitLabel
} from '../data/DownloadSettingsStore';
import { DiagnosticRecord, DiagnosticStore } from '../data/DiagnosticStore';
import { ResolveStore } from '../data/ResolveStore';
import { BackupService, RestoreSummary } from '../service/BackupService';
import { downloadService } from '../service/DownloadService';
import { createResolvedItem, DownloadTask } from '../model/Models';
import { CURRENT_VERSION, UpdateChecker, UpdateCheckResult } from '../service/UpdateChecker';
import { ReleaseNotesView } from './UpdateDialog';

const APP_VERSION: string = '1.4.46';

@Component
export struct SettingsView {
  @Prop lang: Lang = 'zh';
  @Prop isWide: boolean = false;
  onLangChange: (lang: Lang) => void = () => {};
  onDataRestored: () => void = () => {};
  @State section: string = 'general';
  @State settings: DownloadSettings = loadDownloadSettings();
  @State backupPassword: string = '';
  @State backupBusy: boolean = false;
  @State backupStatus: string = '';
  @State backupOk: boolean = false;
  @State logLines: string[] = [];
  @State logExpanded: boolean = false;
  @State logBusy: boolean = false;
  @State logStatus: string = '';
  @State dohIndex: number = 0;
  @State customDoh: string = '';
  @State diagTarget: string = 'https://mirrors.aliyun.com/ubuntu/dists/noble/Release';
  @State diagBusy: boolean = false;
  @State diagStatus: string = '';
  @State diagResult: string = '';
  @State networkStatus: string = '';
  @State networkOk: boolean = false;
  @State proxyInput: string = '';
  @State mirrorInput: string = '';
  @State diagHistory: DiagnosticRecord[] = [];
  @State diagHistoryExpanded: boolean = false;
  @State devInfo: string = '';
  @State devStatus: string = '';
  @State updateBusy: boolean = false;
  @State updateStatus: string = '';
  @State updateOk: boolean = false;
  @State updateVersion: string = '';
  @State updateNotes: string = '';
  @State updatePageUrl: string = '';
  @State updateHapUrl: string = '';
  @State updateHapName: string = '';
  @State concurrencyBusy: boolean = false;
  @State concurrencyResult: string = '';
  private logListener: () => void = () => {
    this.reloadLogs();
  };

  aboutToAppear(): void {
    try {
      this.settings = downloadService().getSettings();
    } catch (err) {
      this.settings = loadDownloadSettings();
    }
    this.syncDohState();
    this.syncNetworkInputs();
    this.diagHistory = DiagnosticStore.load();
    this.refreshDevInfo();
    AppLog.addListener(this.logListener);
    this.reloadLogs();
  }

  private syncDohState(): void {
    const url = this.settings.dohUrl.trim();
    this.customDoh = url;
    let index = 0;
    for (let i = 0; i < DOH_PRESETS.length; i++) {
      if (DOH_PRESETS[i].url === url) {
        index = i;
        break;
      }
    }
    if (url.length > 0 && index === 0) {
      index = DOH_PRESETS.length;
    }
    this.dohIndex = index;
  }

  private syncNetworkInputs(): void {
    this.proxyInput = this.settings.proxyUrl;
    this.mirrorInput = this.settings.githubMirror;
  }

  private dohOptions(): SelectOption[] {
    const labels: string[] = [];
    for (const preset of DOH_PRESETS) {
      labels.push(preset.label === '系统 DNS' ? L10n.t('系统 DNS', 'System DNS') : preset.label);
    }
    labels.push(L10n.t('自定义', 'Custom'));
    return this.optionsFromLabels(labels);
  }

  private dohValue(): string {
    if (this.dohIndex >= 0 && this.dohIndex < DOH_PRESETS.length) {
      const preset = DOH_PRESETS[this.dohIndex];
      return preset.label === '系统 DNS' ? L10n.t('系统 DNS', 'System DNS') : preset.label;
    }
    return L10n.t('自定义', 'Custom');
  }

  private onDohPresetSelect(index: number): void {
    if (index >= 0 && index < DOH_PRESETS.length) {
      this.dohIndex = index;
      this.customDoh = DOH_PRESETS[index].url;
      this.applySettings(this.copySettings(
        this.settings.maxActiveTasks, this.settings.connections, this.settings.retries,
        this.settings.speedLimitBps, DOH_PRESETS[index].url, this.settings.proxyUrl, this.settings.githubMirror
      ));
      this.networkStatus = DOH_PRESETS[index].url.length > 0
        ? L10n.t(`已切换 DoH：${DOH_PRESETS[index].label}`, `DoH switched: ${DOH_PRESETS[index].label}`)
        : L10n.t('已恢复系统 DNS', 'System DNS restored');
      this.networkOk = true;
    } else {
      this.dohIndex = DOH_PRESETS.length;
      this.networkStatus = L10n.t('请在下方输入自定义 DoH 地址并点击应用', 'Enter a custom DoH URL below and tap Apply');
      this.networkOk = false;
    }
  }

  private applyCustomDoh(): void {
    const url = this.customDoh.trim();
    if (url.length > 0 && !url.startsWith('https://') && !url.startsWith('http://')) {
      this.networkStatus = L10n.t('DoH 地址需以 https:// 或 http:// 开头', 'DoH URL must start with https:// or http://');
      this.networkOk = false;
      return;
    }
    this.customDoh = url;
    this.dohIndex = url.length === 0 ? 0 : DOH_PRESETS.length;
    this.applySettings(this.copySettings(
      this.settings.maxActiveTasks, this.settings.connections, this.settings.retries,
      this.settings.speedLimitBps, url, this.settings.proxyUrl, this.settings.githubMirror
    ));
    this.networkStatus = url.length > 0
      ? L10n.t('已应用自定义 DoH', 'Custom DoH applied')
      : L10n.t('已恢复系统 DNS', 'System DNS restored');
    this.networkOk = true;
  }

  private engineStateText(): string {
    try {
      const error = downloadService().getEngineError();
      return error.length > 0
        ? L10n.t(`引擎异常：${error}`, `Engine error: ${error}`)
        : L10n.t('TurboDL 引擎已就绪', 'TurboDL engine is ready');
    } catch (err) {
      return L10n.t('下载服务未初始化', 'Download service is not initialized');
    }
  }

  private async runDiagnostics(): Promise<void> {
    if (this.diagBusy) {
      return;
    }
    this.diagBusy = true;
    this.diagStatus = L10n.t('正在诊断…', 'Running diagnostics...');
    const lines: string[] = [];
    lines.push(`Shiyun ${APP_VERSION}`);
    lines.push(`Engine: ${this.engineStateText()}`);
    try {
      lines.push(`Capabilities: ${downloadService().engineCapabilities()}`);
    } catch (err) {
      lines.push(`Capabilities: unavailable`);
    }
    try {
      const tasks: DownloadTask[] = downloadService().getTasks();
      let active = 0;
      let totalSpeed = 0;
      let completed = 0;
      for (const task of tasks) {
        if (task.status === 'running' || task.status === 'queued') {
          active++;
        }
        if (task.status === 'completed') {
          completed++;
        }
        if (task.status === 'running' && task.speedBps > 0) {
          totalSpeed += task.speedBps;
        }
      }
      lines.push(`Tasks: total=${tasks.length}, active=${active}, completed=${completed}, totalSpeed=${formatSpeed(totalSpeed)}`);
    } catch (err) {
      lines.push('Tasks: unavailable');
    }
    lines.push(`Settings: maxActive=${this.settings.maxActiveTasks}, connections=${this.settings.connections}, retries=${this.settings.retries}, limit=${this.settings.speedLimitBps}B/s, doh=${this.settings.dohUrl.length > 0 ? this.settings.dohUrl : 'system'}, proxy=${this.settings.proxyUrl.length > 0 ? this.settings.proxyUrl : 'direct'}, githubMirror=${this.settings.githubMirror.length > 0 ? this.settings.githubMirror : 'off'}`);
    const target = this.diagTarget.trim();
    if (target.length > 0) {
      const started = Date.now();
      const request = http.createHttp();
      try {
        const response = await request.request(target, {
          method: http.RequestMethod.GET,
          header: { 'Range': 'bytes=0-0' },
          expectDataType: http.HttpDataType.STRING,
          connectTimeout: 5000,
          readTimeout: 8000,
          usingCache: false
        });
        lines.push(`HTTP GET ${target} -> ${response.responseCode} (${Date.now() - started} ms)`);
      } catch (err) {
        const error = err as Error;
        lines.push(`HTTP GET ${target} -> FAILED after ${Date.now() - started} ms: ${error.message}`);
      } finally {
        request.destroy();
      }
    }
    this.diagResult = lines.join('\n');
    this.diagStatus = L10n.t('诊断完成', 'Diagnostics completed');
    let summary = '';
    for (const line of lines) {
      if (line.startsWith('HTTP GET ')) {
        summary = line;
      }
    }
    if (summary.length === 0 && lines.length > 1) {
      summary = lines[1];
    }
    this.diagHistory = DiagnosticStore.add(target, summary, this.diagResult);
    this.refreshDevInfo();
    this.diagBusy = false;
    AppLog.info('diag', `diagnostics done target=${target.length > 0 ? target : 'none'}`);
  }

  private copyText(text: string, status: string): void {
    if (text.length === 0) {
      return;
    }
    try {
      const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
      pasteboard.getSystemPasteboard().setDataSync(data);
      this.diagStatus = status;
    } catch (err) {
      this.diagStatus = L10n.t('复制失败', 'Copy failed');
    }
  }

  private copyDiagResult(): void {
    this.copyText(this.diagResult, L10n.t('诊断结果已复制', 'Diagnostics copied'));
  }

  private formatDiagTime(ts: number): string {
    const date = new Date(ts);
    const pad = (n: number): string => `${n}`.padStart(2, '0');
    return `${pad(date.getMonth() + 1)}-${pad(date.getDate())} ${pad(date.getHours())}:${pad(date.getMinutes())}:${pad(date.getSeconds())}`;
  }

  private loadDiagRecord(record: DiagnosticRecord): void {
    this.diagResult = record.result;
    this.diagStatus = L10n.t(
      `已载入 ${this.formatDiagTime(record.ts)} 的诊断记录`,
      `Loaded diagnostics from ${this.formatDiagTime(record.ts)}`
    );
  }

  private removeDiagRecord(id: string): void {
    this.diagHistory = DiagnosticStore.remove(id);
    this.refreshDevInfo();
    AppLog.info('diag', `removed diagnostic history ${id}`);
  }

  private clearDiagHistory(): void {
    this.confirmAction(
      L10n.t('清空诊断历史', 'Clear diagnostic history'),
      L10n.t('确定清空全部诊断历史记录吗？', 'Clear all saved diagnostic history?'),
      (): void => {
        DiagnosticStore.clear();
        this.diagHistory = [];
        this.diagStatus = L10n.t('诊断历史已清空', 'Diagnostic history cleared');
        this.refreshDevInfo();
        AppLog.info('diag', 'cleared diagnostic history');
      }
    );
  }

  private confirmAction(title: string, message: string, onConfirm: () => void): void {
    AlertDialog.show({
      title: title,
      message: message,
      autoCancel: true,
      primaryButton: {
        value: L10n.t('取消', 'Cancel'),
        action: () => {
          // 取消
        }
      },
      secondaryButton: {
        value: L10n.t('确定', 'OK'),
        fontColor: $r('sys.color.warning'),
        action: onConfirm
      }
    });
  }

  private refreshDevInfo(): void {
    let accounts = 0;
    let bookmarks = 0;
    let history = 0;
    let tasks = 0;
    let completedTasks = 0;
    try {
      accounts = accountStore().list().length;
    } catch (err) {
      accounts = 0;
    }
    try {
      bookmarks = ResolveStore.loadBookmarks().length;
      history = ResolveStore.loadHistory().length;
    } catch (err) {
      bookmarks = 0;
      history = 0;
    }
    try {
      const list: DownloadTask[] = downloadService().getTasks();
      tasks = list.length;
      for (const task of list) {
        if (task.status === 'completed') {
          completedTasks++;
        }
      }
    } catch (err) {
      tasks = 0;
    }
    this.devInfo = L10n.t(
      `账号 ${accounts} · 收藏 ${bookmarks} · 解析历史 ${history}\n下载任务 ${tasks}（已完成 ${completedTasks}） · 诊断历史 ${this.diagHistory.length} · 运行日志 ${AppLog.list().length}`,
      `Accounts ${accounts} · Saved ${bookmarks} · History ${history}\nDownloads ${tasks} (${completedTasks} done) · Diagnostics ${this.diagHistory.length} · Logs ${AppLog.list().length}`
    );
  }

  private resetDownloadSettings(): void {
    this.confirmAction(
      L10n.t('重置下载设置', 'Reset download settings'),
      L10n.t('将恢复默认并发、线程、重试、限速、DoH、代理与镜像配置，是否继续？', 'Reset concurrency, connections, retries, speed limit, DoH, proxy and mirror to defaults?'),
      (): void => {
        this.applySettings(defaultDownloadSettings());
        this.syncDohState();
        this.syncNetworkInputs();
        this.devStatus = L10n.t('下载设置已恢复默认', 'Download settings reset to defaults');
        AppLog.info('dev', 'reset download settings');
      }
    );
  }

  private clearDownloadTasks(): void {
    this.confirmAction(
      L10n.t('清空下载任务', 'Clear download tasks'),
      L10n.t('仅清除任务列表记录，不删除沙盒内已下载的文件。是否继续？', 'Only task records are removed; downloaded files in the sandbox are kept. Continue?'),
      (): void => {
        downloadService().clearTasks().then(() => {
          this.devStatus = L10n.t('下载任务记录已清空', 'Download task records cleared');
          this.refreshDevInfo();
          AppLog.info('dev', 'cleared download tasks');
        }).catch(() => {
          this.devStatus = L10n.t('清空下载任务失败', 'Failed to clear download tasks');
        });
      }
    );
  }

  private clearResolveHistory(): void {
    this.confirmAction(
      L10n.t('清空解析历史', 'Clear resolve history'),
      L10n.t('确定清空最近解析历史吗？收藏不受影响。', 'Clear recent resolve history? Saved bookmarks are kept.'),
      (): void => {
        ResolveStore.clearHistory();
        this.devStatus = L10n.t('解析历史已清空', 'Resolve history cleared');
        this.refreshDevInfo();
        AppLog.info('dev', 'cleared resolve history');
      }
    );
  }

  private clearAllBookmarks(): void {
    this.confirmAction(
      L10n.t('清空收藏夹', 'Clear saved links'),
      L10n.t('确定清空全部收藏与快捷方式吗？', 'Clear all saved links and shortcuts?'),
      (): void => {
        ResolveStore.saveBookmarks([]);
        this.devStatus = L10n.t('收藏夹已清空', 'Saved links cleared');
        this.refreshDevInfo();
        AppLog.info('dev', 'cleared bookmarks');
      }
    );
  }

  private clearRuntimeLogs(): void {
    AppLog.clear();
    this.reloadLogs();
    this.logStatus = L10n.t('日志已清空', 'Logs cleared');
    this.devStatus = L10n.t('运行日志已清空', 'Runtime logs cleared');
    this.refreshDevInfo();
  }

  private async checkForUpdates(): Promise<void> {
    if (this.updateBusy) {
      return;
    }
    this.updateBusy = true;
    this.updateStatus = L10n.t('正在检查更新…', 'Checking for updates...');
    this.updateOk = false;
    this.updateVersion = '';
    this.updateNotes = '';
    this.updatePageUrl = '';
    this.updateHapUrl = '';
    this.updateHapName = '';
    try {
      const result: UpdateCheckResult = await UpdateChecker.check();
      if (result.status === 'update' && result.info !== undefined) {
        const info = result.info;
        this.updateVersion = info.version;
        this.updateNotes = info.notes;
        this.updatePageUrl = info.pageUrl;
        this.updateHapUrl = info.hapUrl;
        this.updateHapName = info.hapName;
        this.updateStatus = L10n.t(
          `发现新版本 v${info.version}（当前 v${CURRENT_VERSION}）`,
          `New version v${info.version} available (current v${CURRENT_VERSION})`
        );
        this.updateOk = true;
        AppLog.info('update', `manual check: update v${info.version} hap=${info.hapUrl.length > 0 ? 'yes' : 'no'}`);
      } else {
        this.updateStatus = result.message;
        this.updateOk = result.status === 'uptodate';
        AppLog.info('update', `manual check: ${result.status}`);
      }
    } catch (err) {
      const error = err as Error;
      this.updateStatus = L10n.t(`检查更新失败：${error.message}`, `Update check failed: ${error.message}`);
      this.updateOk = false;
    } finally {
      this.updateBusy = false;
    }
  }

  private async downloadUpdatePackage(): Promise<void> {
    if (this.updateHapUrl.length === 0) {
      return;
    }
    try {
      const url = applyGithubMirror(this.updateHapUrl, this.settings.githubMirror);
      const name = this.updateHapName.length > 0 ? this.updateHapName : `Shiyun-${this.updateVersion}.hap`;
      const item = createResolvedItem(`update-${Date.now()}`, name, url, 'direct');
      await downloadService().start(item);
      this.updateStatus = L10n.t('更新包已加入下载列表，可在「下载」页导出', 'Update package added to Downloads');
      this.updateOk = true;
      AppLog.info('update', `downloaded update asset ${name}`);
    } catch (err) {
      const error = err as Error;
      this.updateStatus = L10n.t(`下载更新包失败：${error.message}`, `Failed to download update: ${error.message}`);
      this.updateOk = false;
    }
  }

  private async openUpdatePage(url: string): Promise<void> {
    if (url.length === 0) {
      return;
    }
    try {
      const context = getContext(this) as common.UIAbilityContext;
      await UpdateChecker.openUrl(context, url);
    } catch (err) {
      const error = err as Error;
      this.updateStatus = L10n.t(`无法打开链接：${error.message}`, `Cannot open link: ${error.message}`);
      this.updateOk = false;
    }
  }

  private async sleep(ms: number): Promise<void> {
    await new Promise<void>((resolve) => {
      setTimeout(() => {
        resolve();
      }, ms);
    });
  }

  private async runConcurrencyRound(url: string, parallel: number, round: number): Promise<string> {
    const ids: string[] = [];
    const paths: string[] = [];
    const started = Date.now();
    try {
      for (let i = 0; i < parallel; i++) {
        const name = `shiyun-concurrency-${round}-${i + 1}-${Date.now()}.bin`;
        const item = createResolvedItem(`diag-${Date.now()}-${round}-${i}`, name, url, 'direct');
        const task = await downloadService().start(item);
        ids.push(task.id);
        paths.push(task.filePath);
      }
      let finished = false;
      while (Date.now() - started < 25000) {
        const current = downloadService().getTasks().filter((task: DownloadTask) => ids.indexOf(task.id) >= 0);
        if (current.length === ids.length &&
          current.every((task: DownloadTask) => task.status === 'completed' || task.status === 'failed')) {
          finished = true;
          break;
        }
        await this.sleep(200);
      }
      const current = downloadService().getTasks().filter((task: DownloadTask) => ids.indexOf(task.id) >= 0);
      let completed = 0;
      let failed = 0;
      let bytes = 0;
      for (const task of current) {
        if (task.status === 'completed') {
          completed++;
          bytes += task.totalBytes > 0 ? task.totalBytes : task.downloadedBytes;
        } else {
          failed++;
        }
      }
      const cost = Math.max(0.001, (Date.now() - started) / 1000);
      const speed = bytes / cost;
      const state = !finished ? L10n.t('超时', 'timeout') : (failed > 0 ? L10n.t(`失败 ${failed}`, `${failed} failed`) : L10n.t('完成', 'ok'));
      return L10n.t(
        `${parallel} 并行：${state} ${completed}/${parallel}，耗时 ${cost.toFixed(2)}s，合计 ${formatSpeed(speed)}`,
        `${parallel} parallel: ${state} ${completed}/${parallel}, ${cost.toFixed(2)}s, aggregate ${formatSpeed(speed)}`
      );
    } catch (err) {
      const error = err as Error;
      return L10n.t(`${parallel} 并行：失败 ${error.message}`, `${parallel} parallel: failed ${error.message}`);
    } finally {
      for (const id of ids) {
        try {
          await downloadService().remove(id);
        } catch (err) {
          // 忽略清理错误
        }
      }
      for (const path of paths) {
        try {
          fileIo.unlinkSync(path);
        } catch (err) {
          // 文件可能未创建或已被清理
        }
      }
    }
  }

  private async runConcurrencyDiagnostics(): Promise<void> {
    if (this.concurrencyBusy || this.diagBusy) {
      return;
    }
    const target = this.diagTarget.trim();
    if (target.length === 0 || (!target.startsWith('http://') && !target.startsWith('https://'))) {
      this.diagStatus = L10n.t('请填写有效的诊断地址（http/https）', 'Enter a valid diagnostic URL (http/https)');
      return;
    }
    this.concurrencyBusy = true;
    this.concurrencyResult = '';
    this.diagStatus = L10n.t('并发任务诊断中（1/2/3 并行）…', 'Running concurrent download diagnostics (1/2/3)...');
    const lines: string[] = [];
    lines.push(L10n.t(`并发任务诊断 · ${target}`, `Concurrent download diagnostics · ${target}`));
    try {
      for (const count of [1, 2, 3]) {
        const line = await this.runConcurrencyRound(target, count, count);
        lines.push(line);
        this.concurrencyResult = lines.join('\n');
      }
      this.diagStatus = L10n.t('并发任务诊断完成', 'Concurrent diagnostics completed');
      const report = lines.join('\n');
      this.concurrencyResult = report;
      this.diagHistory = DiagnosticStore.add(target, lines[lines.length - 1], report);
      this.refreshDevInfo();
      AppLog.info('diag', 'concurrency diagnostics 1/2/3 done');
    } finally {
      this.concurrencyBusy = false;
    }
  }

  private copyDevInfo(): void {
    const engine = this.engineStateText();
    const text = `Shiyun ${APP_VERSION}\nBundle: com.kissmeml.shiyun\nEngine: ${engine}\n${this.devInfo}`;
    try {
      const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
      pasteboard.getSystemPasteboard().setDataSync(data);
      this.devStatus = L10n.t('应用信息已复制', 'App info copied');
    } catch (err) {
      this.devStatus = L10n.t('复制失败', 'Copy failed');
    }
  }

  aboutToDisappear(): void {
    AppLog.removeListener(this.logListener);
  }

  private reloadLogs(): void {
    this.logLines = AppLog.lines();
  }

  private async exportBackup(): Promise<void> {
    if (this.backupBusy) {
      return;
    }
    this.backupBusy = true;
    this.backupStatus = L10n.t('正在导出备份…', 'Exporting backup...');
    this.backupOk = false;
    try {
      const context = getContext(this) as common.UIAbilityContext;
      const uri = await BackupService.exportBackup(context, this.backupPassword);
      if (uri.length === 0) {
        this.backupStatus = L10n.t('已取消导出', 'Export cancelled');
        this.backupOk = false;
      } else {
        this.backupStatus = L10n.t('备份已导出并加密保存', 'Backup exported and encrypted');
        this.backupOk = true;
        this.backupPassword = '';
      }
    } catch (err) {
      const error = err as Error;
      this.backupStatus = error.message;
      this.backupOk = false;
      AppLog.error('backup', `export failed: ${error.message}`);
    } finally {
      this.backupBusy = false;
    }
  }

  private async importBackup(): Promise<void> {
    if (this.backupBusy) {
      return;
    }
    this.backupBusy = true;
    this.backupStatus = L10n.t('请选择备份文件…', 'Choose a backup file...');
    this.backupOk = false;
    try {
      const context = getContext(this) as common.UIAbilityContext;
      const summary: RestoreSummary | null = await BackupService.importBackup(context, this.backupPassword);
      if (summary === null) {
        this.backupStatus = L10n.t('已取消导入', 'Import cancelled');
        this.backupOk = false;
        return;
      }
      this.backupStatus = L10n.t(
        `已恢复：账号 ${summary.accounts}，收藏 ${summary.bookmarks}，历史 ${summary.history}`,
        `Restored: ${summary.accounts} accounts, ${summary.bookmarks} bookmarks, ${summary.history} history`
      );
      this.backupOk = true;
      this.backupPassword = '';
      try {
        this.settings = downloadService().getSettings();
      } catch (err) {
        this.settings = loadDownloadSettings();
      }
      this.syncDohState();
      this.syncNetworkInputs();
      this.onDataRestored();
      if (summary.lang.length > 0 && summary.lang !== this.lang) {
        this.onLangChange(summary.lang === 'en' ? 'en' : 'zh');
      }
    } catch (err) {
      const error = err as Error;
      this.backupStatus = error.message;
      this.backupOk = false;
      AppLog.error('backup', `import failed: ${error.message}`);
    } finally {
      this.backupBusy = false;
    }
  }

  private async exportLogs(): Promise<void> {
    if (this.logBusy) {
      return;
    }
    this.logBusy = true;
    this.logStatus = '';
    try {
      const context = getContext(this) as common.UIAbilityContext;
      const uri = await BackupService.exportLogs(context);
      this.logStatus = uri.length > 0
        ? L10n.t('日志已导出', 'Logs exported')
        : L10n.t('已取消导出', 'Export cancelled');
      this.reloadLogs();
    } catch (err) {
      const error = err as Error;
      this.logStatus = L10n.t(`导出日志失败：${error.message}`, `Failed to export logs: ${error.message}`);
    } finally {
      this.logBusy = false;
    }
  }

  private clearLogs(): void {
    AppLog.clear();
    this.reloadLogs();
    this.logStatus = L10n.t('日志已清空', 'Logs cleared');
  }

  private applySettings(next: DownloadSettings): void {
    this.settings = next;
    try {
      this.settings = downloadService().updateSettings(next);
    } catch (err) {
      this.settings = saveDownloadSettings(next);
    }
  }

  private maxActiveIndex(): number {
    const index = MAX_ACTIVE_CHOICES.indexOf(this.settings.maxActiveTasks);
    return index >= 0 ? index : 0;
  }

  private connectionIndex(): number {
    const index = CONNECTION_CHOICES.indexOf(this.settings.connections);
    return index >= 0 ? index : 0;
  }

  /** 线程档位提示，与安卓端 ThreadCountAdvice.describe 措辞对齐。 */
  private connectionAdvice(): string {
    const threads = this.settings.connections;
    if (threads >= 128) {
      return L10n.t(
        `并发上限：当前 ${threads} 线程 —— 这已是引擎上限附近。实测在这个量级上，部分服务端会出现数倍劣化（表现为速度不升反降、或频繁重试）。若速度异常，先降回 32～64 再对比。`,
        `Concurrency cap: ${threads} threads — near the engine limit. At this level some servers slow down several times over (speed drops or retries spike). If speed looks wrong, compare at 32–64 first.`
      );
    }
    if (threads >= 64) {
      return L10n.t(
        `并发上限：当前 ${threads} 线程 —— 明显高于默认值。连接多了不一定更快：有些服务端会惩罚高并发（实测某些档位可差数倍），而另一些是每连接独立限速、连接越多总速度越高。拿不准就下载同一个文件、在相邻两档之间比一次速度。`,
        `Concurrency cap: ${threads} threads — well above the default. More connections are not always faster: some servers penalize high concurrency (up to several times slower), while others rate-limit each connection so more connections help. If unsure, download the same file at two adjacent settings and compare.`
      );
    }
    return L10n.t(
      `并发上限：当前 ${threads} 线程。引擎慢启动从少逐步爬升到该值（需服务器支持 Range）。`,
      `Concurrency cap: ${threads} threads. The engine ramps up from few connections to this value (requires server Range support).`
    );
  }

  private retryIndex(): number {
    const index = RETRY_CHOICES.indexOf(this.settings.retries);
    return index >= 0 ? index : 0;
  }

  private speedIndex(): number {
    const index = SPEED_LIMIT_CHOICES_BPS.indexOf(this.settings.speedLimitBps);
    return index >= 0 ? index : 0;
  }

  private copySettings(maxActive: number, connections: number, retries: number, speed: number, dohUrl: string,
    proxyUrl: string, githubMirror: string): DownloadSettings {
    return {
      maxActiveTasks: maxActive,
      connections: connections,
      retries: retries,
      speedLimitBps: speed,
      dohUrl: dohUrl,
      proxyUrl: proxyUrl,
      githubMirror: githubMirror
    };
  }

  private applyProxy(): void {
    const url = this.proxyInput.trim();
    if (url.length > 0 && !url.startsWith('http://') && !url.startsWith('https://') &&
      !url.startsWith('socks5://') && !url.startsWith('socks5h://') && !url.startsWith('socks4://')) {
      this.networkStatus = L10n.t('代理地址需以 http://、https://、socks5:// 或 socks4:// 开头', 'Proxy URL must start with http://, https://, socks5:// or socks4://');
      this.networkOk = false;
      return;
    }
    this.proxyInput = url;
    this.applySettings(this.copySettings(
      this.settings.maxActiveTasks, this.settings.connections, this.settings.retries,
      this.settings.speedLimitBps, this.settings.dohUrl, url, this.settings.githubMirror
    ));
    this.networkStatus = url.length > 0
      ? L10n.t(`已应用下载代理：${url}`, `Download proxy applied: ${url}`)
      : L10n.t('已关闭下载代理（直连）', 'Download proxy disabled (direct)');
    this.networkOk = true;
  }

  private applyGithubMirror(): void {
    const url = this.mirrorInput.trim();
    if (url.length > 0 && !url.startsWith('https://') && !url.startsWith('http://')) {
      this.networkStatus = L10n.t('GitHub 镜像前缀需以 https:// 或 http:// 开头', 'GitHub mirror prefix must start with https:// or http://');
      this.networkOk = false;
      return;
    }
    this.mirrorInput = url;
    this.applySettings(this.copySettings(
      this.settings.maxActiveTasks, this.settings.connections, this.settings.retries,
      this.settings.speedLimitBps, this.settings.dohUrl, this.settings.proxyUrl, url
    ));
    this.networkStatus = url.length > 0
      ? L10n.t(`已应用 GitHub 镜像：${url}`, `GitHub mirror applied: ${url}`)
      : L10n.t('已关闭 GitHub 镜像（直连）', 'GitHub mirror disabled (direct)');
    this.networkOk = true;
  }

  private speedLabel(bps: number): string {
    if (bps <= 0) {
      return L10n.t('不限速', 'Unlimited');
    }
    return speedLimitLabel(bps);
  }

  private optionsFromLabels(labels: string[]): SelectOption[] {
    const options: SelectOption[] = [];
    for (const label of labels) {
      options.push({ value: label });
    }
    return options;
  }

  private maxActiveOptions(): SelectOption[] {
    const labels: string[] = [];
    for (const value of MAX_ACTIVE_CHOICES) {
      labels.push(L10n.t(`${value} 个`, `${value}`));
    }
    return this.optionsFromLabels(labels);
  }

  private connectionOptions(): SelectOption[] {
    const labels: string[] = [];
    for (const value of CONNECTION_CHOICES) {
      labels.push(`${value}`);
    }
    return this.optionsFromLabels(labels);
  }

  private speedOptions(): SelectOption[] {
    const labels: string[] = [];
    for (const value of SPEED_LIMIT_CHOICES_BPS) {
      labels.push(this.speedLabel(value));
    }
    return this.optionsFromLabels(labels);
  }

  private retryOptions(): SelectOption[] {
    const labels: string[] = [];
    for (const value of RETRY_CHOICES) {
      labels.push(value === 0 ? L10n.t('不重试', 'Never') : L10n.t(`${value} 次`, `${value} times`));
    }
    return this.optionsFromLabels(labels);
  }

  @Builder
  languageCard() {
    Column() {
      Text(L10n.t('界面语言', 'Language'))
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('sys.color.font_primary'))
      Row() {
        Button('简体中文')
          .layoutWeight(1)
          .height(42)
          .fontSize(14)
          .buttonStyle(this.lang === 'zh' ? ButtonStyleMode.EMPHASIZED : ButtonStyleMode.NORMAL)
          .onClick(() => {
            this.onLangChange('zh');
          })
        Button('English')
          .layoutWeight(1)
          .height(42)
          .fontSize(14)
          .buttonStyle(this.lang === 'en' ? ButtonStyleMode.EMPHASIZED : ButtonStyleMode.NORMAL)
          .margin({ left: 10 })
          .onClick(() => {
            this.onLangChange('en');
          })
      }
      .width('100%')
      .margin({ top: 12 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(16)
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .borderRadius(16)
    .shadow({ radius: 16, color: '#10000000', offsetX: 0, offsetY: 4 })
  }

  @Builder
  updateCard() {
    Column() {
      Row() {
        Text(L10n.t('版本与更新', 'Version & updates'))
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
        Blank()
        Text(`v${CURRENT_VERSION}`)
          .fontSize(12)
          .fontColor($r('sys.color.font_secondary'))
      }
      .width('100%')

      Text(L10n.t(
        '从 GitHub Release 检查最新正式版；配置了 GitHub 镜像时会同时尝试镜像地址。发现新版本后可打开发布页或下载 HAP 更新包到下载列表。',
        'Checks the latest stable release on GitHub. If a GitHub mirror is configured, the mirrored API is tried as well. When an update is found you can open the release page or download the HAP into Downloads.'
      ))
        .fontSize(12)
        .fontColor($r('sys.color.font_secondary'))
        .lineHeight(18)
        .margin({ top: 6 })

      Button(this.updateBusy ? L10n.t('检查中…', 'Checking...') : L10n.t('检查更新', 'Check for updates'))
        .width('100%')
        .height(42)
        .fontSize(13)
        .buttonStyle(ButtonStyleMode.NORMAL)
        .enabled(!this.updateBusy)
        .margin({ top: 12 })
        .onClick(() => {
          this.checkForUpdates();
        })

      if (this.updateStatus.length > 0) {
        Text(this.updateStatus)
          .width('100%')
          .fontSize(13)
          .fontColor(this.updateOk ? $r('sys.color.confirm') : $r('sys.color.warning'))
          .lineHeight(19)
          .margin({ top: 10 })
      }

      if (this.updateVersion.length > 0) {
        Text(L10n.t(`新版本 v${this.updateVersion}`, `New version v${this.updateVersion}`))
          .width('100%')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
          .margin({ top: 10 })
        if (this.updateNotes.length > 0) {
          Column() {
            ReleaseNotesView({ body: this.updateNotes })
          }
          .width('100%')
          .padding(12)
          .margin({ top: 6 })
          .backgroundColor($r('sys.color.comp_background_tertiary'))
          .borderRadius(12)
        }
        if (this.updateHapUrl.length === 0) {
          Text(L10n.t(
            '该版本暂未提供鸿蒙 HAP 安装包，可前往发布页查看。',
            'This release does not include a HarmonyOS HAP package yet; open the release page for details.'
          ))
            .width('100%')
            .fontSize(12)
            .fontColor($r('sys.color.font_secondary'))
            .margin({ top: 6 })
        }
        Row() {
          if (this.updateHapUrl.length > 0) {
            Button(L10n.t('下载更新包', 'Download HAP'))
              .layoutWeight(1)
              .height(40)
              .fontSize(13)
              .buttonStyle(ButtonStyleMode.EMPHASIZED)
              .onClick(() => {
                this.downloadUpdatePackage();
              })
          }
          Button(L10n.t('打开发布页', 'Open release page'))
            .layoutWeight(1)
            .height(40)
            .fontSize(13)
            .buttonStyle(ButtonStyleMode.NORMAL)
            .margin({ left: this.updateHapUrl.length > 0 ? 8 : 0 })
            .onClick(() => {
              this.openUpdatePage(this.updatePageUrl);
            })
        }
        .width('100%')
        .margin({ top: 10 })
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(16)
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .borderRadius(16)
    .shadow({ radius: 16, color: '#10000000', offsetX: 0, offsetY: 4 })
  }

  @Builder
  downloadCard() {
    Column() {
      Text(L10n.t('下载', 'Downloads'))
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('sys.color.font_primary'))
      Text(L10n.t(
        '以下参数即时生效，并保存在本机；重新打开应用后继续沿用。',
        'These options apply immediately and are stored on this device across restarts.'
      ))
        .fontSize(12)
        .fontColor($r('sys.color.font_secondary'))
        .lineHeight(18)
        .margin({ top: 4 })

      Row() {
        Column() {
          Text(L10n.t('最大同时下载任务数', 'Max concurrent downloads'))
            .fontSize(14)
            .fontColor($r('sys.color.font_primary'))
          Text(L10n.t('同时下载的任务数量，超出的任务排队', 'Tasks beyond this limit wait in the queue'))
            .fontSize(12)
            .fontColor($r('sys.color.font_secondary'))
            .margin({ top: 2 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        Select(this.maxActiveOptions())
          .selected(this.maxActiveIndex())
          .value(L10n.t(`${this.settings.maxActiveTasks} 个`, `${this.settings.maxActiveTasks}`))
          .width(110)
          .onSelect((index: number) => {
            this.applySettings(this.copySettings(
              MAX_ACTIVE_CHOICES[index], this.settings.connections, this.settings.retries, this.settings.speedLimitBps,
              this.settings.dohUrl, this.settings.proxyUrl, this.settings.githubMirror
            ));
          })
      }
      .width('100%')
      .margin({ top: 14 })

      Row() {
        Column() {
          Text(L10n.t('最大下载线程数', 'Max download threads'))
            .fontSize(14)
            .fontColor($r('sys.color.font_primary'))
          Text(L10n.t('单任务分段并发连接上限，最高 512', 'Per-task parallel range connection cap, up to 512'))
            .fontSize(12)
            .fontColor($r('sys.color.font_secondary'))
            .margin({ top: 2 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        Select(this.connectionOptions())
          .selected(this.connectionIndex())
          .value(`${this.settings.connections}`)
          .width(110)
          .onSelect((index: number) => {
            this.applySettings(this.copySettings(
              this.settings.maxActiveTasks, CONNECTION_CHOICES[index], this.settings.retries, this.settings.speedLimitBps,
              this.settings.dohUrl, this.settings.proxyUrl, this.settings.githubMirror
            ));
          })
      }
      .width('100%')
      .margin({ top: 14 })

      Text(this.connectionAdvice())
        .width('100%')
        .fontSize(12)
        .fontColor(this.settings.connections >= 64
          ? $r('sys.color.warning')
          : $r('sys.color.font_secondary'))
        .lineHeight(18)
        .margin({ top: 6 })

      Row() {
        Column() {
          Text(L10n.t('下载速度限制', 'Download speed limit'))
            .fontSize(14)
            .fontColor($r('sys.color.font_primary'))
          Text(L10n.t('全局共享限速，0 表示不限速', 'Shared across all tasks; 0 means unlimited'))
            .fontSize(12)
            .fontColor($r('sys.color.font_secondary'))
            .margin({ top: 2 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        Select(this.speedOptions())
          .selected(this.speedIndex())
          .value(this.speedLabel(this.settings.speedLimitBps))
          .width(130)
          .onSelect((index: number) => {
            this.applySettings(this.copySettings(
              this.settings.maxActiveTasks, this.settings.connections, this.settings.retries, SPEED_LIMIT_CHOICES_BPS[index],
              this.settings.dohUrl, this.settings.proxyUrl, this.settings.githubMirror
            ));
          })
      }
      .width('100%')
      .margin({ top: 14 })

      Row() {
        Column() {
          Text(L10n.t('失败自动重试', 'Auto-retry on failure'))
            .fontSize(14)
            .fontColor($r('sys.color.font_primary'))
          Text(L10n.t('失败后自动重试次数，从断点续传', 'Retry failed tasks from the saved checkpoint'))
            .fontSize(12)
            .fontColor($r('sys.color.font_secondary'))
            .margin({ top: 2 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        Select(this.retryOptions())
          .selected(this.retryIndex())
          .value(this.settings.retries === 0
            ? L10n.t('不重试', 'Never')
            : L10n.t(`${this.settings.retries} 次`, `${this.settings.retries} times`))
          .width(120)
          .onSelect((index: number) => {
            this.applySettings(this.copySettings(
              this.settings.maxActiveTasks, this.settings.connections, RETRY_CHOICES[index], this.settings.speedLimitBps,
              this.settings.dohUrl, this.settings.proxyUrl, this.settings.githubMirror
            ));
          })
      }
      .width('100%')
      .margin({ top: 14 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(16)
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .borderRadius(16)
    .shadow({ radius: 16, color: '#10000000', offsetX: 0, offsetY: 4 })
  }

  @Builder
  backupCard() {
    Column() {
      Text(L10n.t('备份与恢复', 'Backup & restore'))
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('sys.color.font_primary'))
      Text(L10n.t(
        '备份包含已登录账号（含同平台多账号与默认标记）、下载设置、收藏与历史；导出文件使用密码加密（AES-256-GCM + PBKDF2）。导入会用备份内容覆盖现有对应数据，请使用同一密码。',
        'Backups include signed-in accounts (including multiple accounts per provider and default flags), download settings, bookmarks and history, encrypted with your password (AES-256-GCM + PBKDF2). Import replaces existing matching data; use the same password.'
      ))
        .fontSize(12)
        .fontColor($r('sys.color.font_secondary'))
        .lineHeight(18)
        .margin({ top: 6 })

      TextInput({
        text: this.backupPassword,
        placeholder: L10n.t('备份密码（至少 8 位）', 'Backup password (at least 8 characters)')
      })
        .height(42)
        .width('100%')
        .type(InputType.Password)
        .backgroundColor($r('sys.color.comp_background_tertiary'))
        .borderRadius(10)
        .margin({ top: 12 })
        .onChange((value: string) => {
          this.backupPassword = value;
          if (this.backupStatus.length > 0 && !this.backupOk) {
            this.backupStatus = '';
          }
        })

      Row() {
        Button(this.backupBusy ? L10n.t('请稍候…', 'Please wait...') : L10n.t('导出备份', 'Export backup'))
          .layoutWeight(1)
          .height(42)
          .fontSize(13)
          .buttonStyle(ButtonStyleMode.EMPHASIZED)
          .enabled(!this.backupBusy)
          .onClick(() => {
            this.exportBackup();
          })
        Button(L10n.t('导入备份', 'Import backup'))
          .layoutWeight(1)
          .height(42)
          .fontSize(13)
          .buttonStyle(ButtonStyleMode.NORMAL)
          .enabled(!this.backupBusy)
          .margin({ left: 10 })
          .onClick(() => {
            this.importBackup();
          })
      }
      .width('100%')
      .margin({ top: 12 })

      if (this.backupStatus.length > 0) {
        Text(this.backupStatus)
          .width('100%')
          .fontSize(13)
          .fontColor(this.backupOk ? $r('sys.color.confirm') : $r('sys.color.warning'))
          .lineHeight(19)
          .margin({ top: 10 })
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(16)
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .borderRadius(16)
    .shadow({ radius: 16, color: '#10000000', offsetX: 0, offsetY: 4 })
  }

  @Builder
  logCard() {
    Column() {
      Row() {
        Text(L10n.t('运行日志', 'Runtime logs'))
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
        Blank()
        Text(L10n.t(`${this.logLines.length} 条`, `${this.logLines.length} entries`))
          .fontSize(12)
          .fontColor($r('sys.color.font_secondary'))
      }
      .width('100%')

      Text(L10n.t(
        '记录本次运行期间的启动、解析、下载、备份等事件，仅保存在内存中；导出时可写入文本文件。',
        'Records startup, resolving, downloads, backups and other events for this run in memory. Export writes them to a text file.'
      ))
        .fontSize(12)
        .fontColor($r('sys.color.font_secondary'))
        .lineHeight(18)
        .margin({ top: 6 })

      if (this.logExpanded) {
        Scroll() {
          Column() {
            if (this.logLines.length === 0) {
              Text(L10n.t('暂无日志', 'No logs yet'))
                .fontSize(12)
                .fontColor($r('sys.color.font_secondary'))
            } else {
              ForEach(this.logLines.slice(-100), (line: string, index: number) => {
                Text(line)
                  .width('100%')
                  .fontSize(11)
                  .fontColor($r('sys.color.font_secondary'))
                  .lineHeight(16)
                  .margin({ bottom: 3 })
              }, (line: string, index: number) => `${index}|${line}`)
            }
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
        }
        .width('100%')
        .height(220)
        .padding(10)
        .margin({ top: 10 })
        .backgroundColor($r('sys.color.comp_background_tertiary'))
        .borderRadius(10)
        .align(Alignment.TopStart)
        .scrollBar(BarState.Off)
      } else if (this.logLines.length > 0) {
        Text(this.logLines[this.logLines.length - 1])
          .width('100%')
          .fontSize(11)
          .fontColor($r('sys.color.font_secondary'))
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .padding(10)
          .margin({ top: 10 })
          .backgroundColor($r('sys.color.comp_background_tertiary'))
          .borderRadius(10)
      }

      Row() {
        Button(this.logExpanded ? L10n.t('收起', 'Collapse') : L10n.t('展开', 'Expand'))
          .height(36)
          .fontSize(12)
          .buttonStyle(ButtonStyleMode.NORMAL)
          .onClick(() => {
            animateTo({ duration: 220, curve: Curve.EaseOut }, () => {
              this.logExpanded = !this.logExpanded;
            });
            this.reloadLogs();
          })
        Button(this.logBusy ? L10n.t('导出中…', 'Exporting...') : L10n.t('导出日志', 'Export logs'))
          .height(36)
          .fontSize(12)
          .buttonStyle(ButtonStyleMode.NORMAL)
          .enabled(!this.logBusy)
          .margin({ left: 8 })
          .onClick(() => {
            this.exportLogs();
          })
        Button(L10n.t('清空', 'Clear'))
          .height(36)
          .fontSize(12)
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .fontColor($r('sys.color.warning'))
          .margin({ left: 4 })
          .onClick(() => {
            this.clearLogs();
          })
        Blank()
      }
      .width('100%')
      .margin({ top: 12 })

      if (this.logStatus.length > 0) {
        Text(this.logStatus)
          .width('100%')
          .fontSize(12)
          .fontColor($r('sys.color.font_secondary'))
          .margin({ top: 8 })
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(16)
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .borderRadius(16)
    .shadow({ radius: 16, color: '#10000000', offsetX: 0, offsetY: 4 })
  }

  @Builder
  networkCard() {
    Column() {
      Text(L10n.t('网络与 DNS', 'Network & DNS'))
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('sys.color.font_primary'))
      Text(L10n.t(
        'DoH（DNS over HTTPS）只作用于内置 TurboDL 下载引擎的域名解析，不会修改系统 DNS；新提交或重试的下载任务生效。留空或选择「系统 DNS」时使用系统默认解析。',
        'DoH (DNS over HTTPS) only applies to domain resolution inside the TurboDL download engine and does not change system DNS. It takes effect for newly submitted or retried tasks. Keep "System DNS" to use the system resolver.'
      ))
        .fontSize(12)
        .fontColor($r('sys.color.font_secondary'))
        .lineHeight(18)
        .margin({ top: 6 })

      Row() {
        Column() {
          Text(L10n.t('DNS 方式', 'DNS mode'))
            .fontSize(14)
            .fontColor($r('sys.color.font_primary'))
          Text(this.settings.dohUrl.length > 0
            ? this.settings.dohUrl
            : L10n.t('当前：系统默认 DNS', 'Current: system DNS'))
            .fontSize(11)
            .fontColor($r('sys.color.font_secondary'))
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .margin({ top: 2 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        Select(this.dohOptions())
          .selected(this.dohIndex)
          .value(this.dohValue())
          .width(140)
          .onSelect((index: number) => {
            this.onDohPresetSelect(index);
          })
      }
      .width('100%')
      .margin({ top: 14 })

      Row() {
        TextInput({
          text: this.customDoh,
          placeholder: L10n.t('自定义 DoH（https://…/dns-query）', 'Custom DoH (https://.../dns-query)')
        })
          .layoutWeight(1)
          .height(40)
          .backgroundColor($r('sys.color.comp_background_tertiary'))
          .borderRadius(10)
          .onChange((value: string) => {
            this.customDoh = value;
          })
        Button(L10n.t('应用', 'Apply'))
          .height(40)
          .fontSize(13)
          .buttonStyle(ButtonStyleMode.NORMAL)
          .margin({ left: 8 })
          .onClick(() => {
            this.applyCustomDoh();
          })
      }
      .width('100%')
      .margin({ top: 12 })

      Text(L10n.t('下载代理', 'Download proxy'))
        .fontSize(14)
        .fontColor($r('sys.color.font_primary'))
        .margin({ top: 16 })
      Text(L10n.t(
        '仅作用于内置 TurboDL 下载引擎（不代理解析核/网页登录）；留空为直连。支持 http://、https://、socks5://、socks4://。',
        'Applies only to the TurboDL download engine (not the resolver or web sign-in). Leave empty for direct connections. Supports http://, https://, socks5:// and socks4://.'
      ))
        .fontSize(12)
        .fontColor($r('sys.color.font_secondary'))
        .lineHeight(18)
        .margin({ top: 4 })
      Row() {
        TextInput({
          text: this.proxyInput,
          placeholder: L10n.t('例如 http://127.0.0.1:7890', 'e.g. http://127.0.0.1:7890')
        })
          .layoutWeight(1)
          .height(40)
          .backgroundColor($r('sys.color.comp_background_tertiary'))
          .borderRadius(10)
          .onChange((value: string) => {
            this.proxyInput = value;
          })
        Button(L10n.t('应用', 'Apply'))
          .height(40)
          .fontSize(13)
          .buttonStyle(ButtonStyleMode.NORMAL)
          .margin({ left: 8 })
          .onClick(() => {
            this.applyProxy();
          })
      }
      .width('100%')
      .margin({ top: 8 })

      Text(L10n.t('GitHub 网络镜像', 'GitHub mirror'))
        .fontSize(14)
        .fontColor($r('sys.color.font_primary'))
        .margin({ top: 16 })
      Text(L10n.t(
        '留空 = 直连；填写镜像前缀（例如 https://gh.example.com/）后，GitHub 解析出的下载地址会自动拼接该前缀。',
        'Empty = direct. With a mirror prefix (e.g. https://gh.example.com/), resolved GitHub download URLs are prefixed with it.'
      ))
        .fontSize(12)
        .fontColor($r('sys.color.font_secondary'))
        .lineHeight(18)
        .margin({ top: 4 })
      Row() {
        TextInput({
          text: this.mirrorInput,
          placeholder: L10n.t('镜像前缀（如 https://gh.example.com/）', 'Mirror prefix (e.g. https://gh.example.com/)')
        })
          .layoutWeight(1)
          .height(40)
          .backgroundColor($r('sys.color.comp_background_tertiary'))
          .borderRadius(10)
          .onChange((value: string) => {
            this.mirrorInput = value;
          })
        Button(L10n.t('应用', 'Apply'))
          .height(40)
          .fontSize(13)
          .buttonStyle(ButtonStyleMode.NORMAL)
          .margin({ left: 8 })
          .onClick(() => {
            this.applyGithubMirror();
          })
      }
      .width('100%')
      .margin({ top: 8 })

      if (this.networkStatus.length > 0) {
        Text(this.networkStatus)
          .width('100%')
          .fontSize(12)
          .fontColor(this.networkOk ? $r('sys.color.confirm') : $r('sys.color.warning'))
          .lineHeight(18)
          .margin({ top: 10 })
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(16)
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .borderRadius(16)
    .shadow({ radius: 16, color: '#10000000', offsetX: 0, offsetY: 4 })
  }

  @Builder
  diagnosticCard() {
    Column() {
      Text(L10n.t('网络与下载诊断', 'Network & download diagnostics'))
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('sys.color.font_primary'))
      Text(L10n.t(
        '汇总引擎状态、当前下载任务与设置，并向指定地址发起一次 HTTP 请求（Range 0-0）测试连通性与延迟。',
        'Summarizes engine status, current downloads and settings, then sends one HTTP request (Range 0-0) to test connectivity and latency.'
      ))
        .fontSize(12)
        .fontColor($r('sys.color.font_secondary'))
        .lineHeight(18)
        .margin({ top: 6 })

      Text(this.engineStateText())
        .fontSize(13)
        .fontColor($r('sys.color.font_primary'))
        .margin({ top: 10 })

      TextInput({
        text: this.diagTarget,
        placeholder: L10n.t('诊断地址（https://…）', 'Diagnostic URL (https://...)')
      })
        .height(40)
        .width('100%')
        .backgroundColor($r('sys.color.comp_background_tertiary'))
        .borderRadius(10)
        .margin({ top: 12 })
        .onChange((value: string) => {
          this.diagTarget = value;
        })

      Row() {
        Button(this.diagBusy ? L10n.t('诊断中…', 'Testing...') : L10n.t('开始网络诊断', 'Run diagnostics'))
          .layoutWeight(1)
          .height(40)
          .fontSize(13)
          .buttonStyle(ButtonStyleMode.EMPHASIZED)
          .enabled(!this.diagBusy)
          .onClick(() => {
            this.runDiagnostics();
          })
        Button(L10n.t('复制结果', 'Copy'))
          .height(40)
          .fontSize(13)
          .buttonStyle(ButtonStyleMode.NORMAL)
          .enabled(this.diagResult.length > 0 && !this.diagBusy)
          .margin({ left: 8 })
          .onClick(() => {
            this.copyDiagResult();
          })
        Button(L10n.t('清空', 'Clear'))
          .height(40)
          .fontSize(13)
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .fontColor($r('sys.color.warning'))
          .enabled(!this.diagBusy)
          .margin({ left: 4 })
          .onClick(() => {
            this.diagResult = '';
            this.diagStatus = '';
          })
      }
      .width('100%')
      .margin({ top: 12 })

      Button(this.concurrencyBusy
        ? L10n.t('并发任务诊断中…', 'Running concurrent diagnostics...')
        : L10n.t('并发任务诊断（1 / 2 / 3 并行）', 'Concurrent task diagnostics (1 / 2 / 3)'))
        .width('100%')
        .height(40)
        .fontSize(13)
        .buttonStyle(ButtonStyleMode.NORMAL)
        .enabled(!this.diagBusy && !this.concurrencyBusy)
        .margin({ top: 8 })
        .onClick(() => {
          this.runConcurrencyDiagnostics();
        })

      if (this.diagStatus.length > 0) {
        Text(this.diagStatus)
          .width('100%')
          .fontSize(12)
          .fontColor($r('sys.color.font_secondary'))
          .margin({ top: 8 })
      }

      if (this.diagResult.length > 0) {
        Scroll() {
          Text(this.diagResult)
            .width('100%')
            .fontSize(11)
            .lineHeight(17)
            .fontColor($r('sys.color.font_secondary'))
            .copyOption(CopyOptions.LocalDevice)
        }
        .width('100%')
        .height(200)
        .padding(10)
        .margin({ top: 10 })
        .backgroundColor($r('sys.color.comp_background_tertiary'))
        .borderRadius(10)
        .align(Alignment.TopStart)
        .scrollBar(BarState.Off)
      }

      if (this.concurrencyResult.length > 0) {
        Scroll() {
          Text(this.concurrencyResult)
            .width('100%')
            .fontSize(11)
            .lineHeight(17)
            .fontColor($r('sys.color.font_secondary'))
            .copyOption(CopyOptions.LocalDevice)
        }
        .width('100%')
        .height(140)
        .padding(10)
        .margin({ top: 10 })
        .backgroundColor($r('sys.color.comp_background_tertiary'))
        .borderRadius(10)
        .align(Alignment.TopStart)
        .scrollBar(BarState.Off)
      }

      Row() {
        Text(L10n.t(`诊断历史 · ${this.diagHistory.length}`, `Diagnostic history · ${this.diagHistory.length}`))
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
        Blank()
        if (this.diagHistory.length > 0) {
          Button(L10n.t('清空', 'Clear'))
            .height(30)
            .fontSize(11)
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .fontColor($r('sys.color.warning'))
            .onClick(() => {
              this.clearDiagHistory();
            })
          Button(this.diagHistoryExpanded ? L10n.t('收起', 'Collapse') : L10n.t('展开', 'Expand'))
            .height(30)
            .fontSize(11)
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .margin({ left: 4 })
            .onClick(() => {
              animateTo({ duration: 220, curve: Curve.EaseOut }, () => {
                this.diagHistoryExpanded = !this.diagHistoryExpanded;
              });
            })
        }
      }
      .width('100%')
      .margin({ top: 14 })

      if (this.diagHistory.length === 0) {
        Text(L10n.t('暂无诊断历史', 'No diagnostic history yet'))
          .fontSize(12)
          .fontColor($r('sys.color.font_secondary'))
          .margin({ top: 6 })
      } else if (this.diagHistoryExpanded) {
        ForEach(this.diagHistory, (record: DiagnosticRecord) => {
          Row() {
            Column() {
              Text(`${this.formatDiagTime(record.ts)} · ${record.target.length > 0 ? record.target : L10n.t('无目标地址', 'No target')}`)
                .width('100%')
                .fontSize(12)
                .fontColor($r('sys.color.font_primary'))
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              if (record.summary.length > 0) {
                Text(record.summary)
                  .width('100%')
                  .fontSize(11)
                  .fontColor($r('sys.color.font_secondary'))
                  .maxLines(2)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .margin({ top: 2 })
              }
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
            .margin({ right: 6 })
            .onClick(() => {
              this.loadDiagRecord(record);
            })

            Button(L10n.t('复制', 'Copy'))
              .height(30)
              .fontSize(11)
              .buttonStyle(ButtonStyleMode.NORMAL)
              .onClick(() => {
                this.copyText(record.result, L10n.t('已复制该条诊断', 'Diagnostic copied'));
              })
            Button(L10n.t('删除', 'Delete'))
              .height(30)
              .fontSize(11)
              .buttonStyle(ButtonStyleMode.TEXTUAL)
              .fontColor($r('sys.color.warning'))
              .margin({ left: 2 })
              .onClick(() => {
                this.removeDiagRecord(record.id);
              })
          }
          .width('100%')
          .padding({ top: 8, bottom: 2 })
          .border({
            width: { top: 1 },
            color: $r('sys.color.comp_divider')
          })
        }, (record: DiagnosticRecord) => record.id)
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(16)
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .borderRadius(16)
    .shadow({ radius: 16, color: '#10000000', offsetX: 0, offsetY: 4 })
  }

  @Builder
  devCard() {
    Column() {
      Text(L10n.t('开发菜单', 'Developer menu'))
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('sys.color.font_primary'))
      Text(L10n.t(
        '仅供调试与排障使用。清空操作不可恢复；清空下载任务只移除任务记录，不删除沙盒内已下载的文件。',
        'For debugging and troubleshooting. Clear actions cannot be undone; clearing downloads removes task records only and keeps files in the sandbox.'
      ))
        .fontSize(12)
        .fontColor($r('sys.color.font_secondary'))
        .lineHeight(18)
        .margin({ top: 6 })

      if (this.devInfo.length > 0) {
        Text(this.devInfo)
          .width('100%')
          .fontSize(12)
          .fontColor($r('sys.color.font_secondary'))
          .lineHeight(18)
          .padding(10)
          .margin({ top: 10 })
          .backgroundColor($r('sys.color.comp_background_tertiary'))
          .borderRadius(10)
      }

      Row() {
        Button(L10n.t('重置下载设置', 'Reset download settings'))
          .layoutWeight(1)
          .height(38)
          .fontSize(12)
          .buttonStyle(ButtonStyleMode.NORMAL)
          .onClick(() => {
            this.resetDownloadSettings();
          })
        Button(L10n.t('清空下载任务', 'Clear download tasks'))
          .layoutWeight(1)
          .height(38)
          .fontSize(12)
          .buttonStyle(ButtonStyleMode.NORMAL)
          .margin({ left: 8 })
          .onClick(() => {
            this.clearDownloadTasks();
          })
      }
      .width('100%')
      .margin({ top: 12 })

      Row() {
        Button(L10n.t('清空解析历史', 'Clear resolve history'))
          .layoutWeight(1)
          .height(38)
          .fontSize(12)
          .buttonStyle(ButtonStyleMode.NORMAL)
          .onClick(() => {
            this.clearResolveHistory();
          })
        Button(L10n.t('清空收藏夹', 'Clear saved links'))
          .layoutWeight(1)
          .height(38)
          .fontSize(12)
          .buttonStyle(ButtonStyleMode.NORMAL)
          .margin({ left: 8 })
          .onClick(() => {
            this.clearAllBookmarks();
          })
      }
      .width('100%')
      .margin({ top: 8 })

      Row() {
        Button(L10n.t('清空诊断历史', 'Clear diagnostic history'))
          .layoutWeight(1)
          .height(38)
          .fontSize(12)
          .buttonStyle(ButtonStyleMode.NORMAL)
          .onClick(() => {
            this.clearDiagHistory();
          })
        Button(L10n.t('清空运行日志', 'Clear runtime logs'))
          .layoutWeight(1)
          .height(38)
          .fontSize(12)
          .buttonStyle(ButtonStyleMode.NORMAL)
          .margin({ left: 8 })
          .onClick(() => {
            this.clearRuntimeLogs();
          })
      }
      .width('100%')
      .margin({ top: 8 })

      Row() {
        Button(L10n.t('复制应用信息', 'Copy app info'))
          .layoutWeight(1)
          .height(38)
          .fontSize(12)
          .buttonStyle(ButtonStyleMode.NORMAL)
          .onClick(() => {
            this.copyDevInfo();
          })
        Button(L10n.t('刷新统计', 'Refresh stats'))
          .layoutWeight(1)
          .height(38)
          .fontSize(12)
          .buttonStyle(ButtonStyleMode.NORMAL)
          .margin({ left: 8 })
          .onClick(() => {
            this.diagHistory = DiagnosticStore.load();
            this.refreshDevInfo();
            this.devStatus = L10n.t('统计已刷新', 'Stats refreshed');
          })
      }
      .width('100%')
      .margin({ top: 8 })

      if (this.devStatus.length > 0) {
        Text(this.devStatus)
          .width('100%')
          .fontSize(12)
          .fontColor($r('sys.color.confirm'))
          .margin({ top: 10 })
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(16)
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .borderRadius(16)
    .shadow({ radius: 16, color: '#10000000', offsetX: 0, offsetY: 4 })
  }

  @Builder
  providersCard() {
    Column() {
      Text(L10n.t('解析能力', 'Resolver support'))
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('sys.color.font_primary'))
      Text(L10n.t(
        '支持直链与网盘分享在线解析（Go 解析核，含目录浏览），下载由内置 TurboDL 引擎驱动；需要登录的网盘通过网页登录并将凭证加密保存在系统资产库。',
        'Direct URLs and cloud share links (including folder browsing) are resolved by the Go core; downloads run on the built-in TurboDL engine. Signed-in providers use web sign-in with credentials stored in the system asset store.'
      ))
        .fontSize(13)
        .fontColor($r('sys.color.font_secondary'))
        .lineHeight(19)
        .margin({ top: 8 })

      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(SUPPORTED_PROVIDERS, (provider: ProviderInfo) => {
          Row() {
            if (platformLogo(provider.id) !== undefined) {
              Image(platformLogo(provider.id))
                .width(18)
                .height(18)
                .objectFit(ImageFit.Contain)
                .margin({ right: 5 })
            }
            Text(platformLabel(provider.id))
              .fontSize(12)
              .fontColor(provider.id === 'direct' ? $r('sys.color.brand') : $r('sys.color.font_secondary'))
          }
          .height(32)
          .padding({ left: 8, right: 10 })
          .borderRadius(16)
          .backgroundColor($r('sys.color.comp_background_tertiary'))
          .margin({ right: 8, bottom: 8 })
        }, (provider: ProviderInfo) => provider.id)
      }
      .width('100%')
      .margin({ top: 12 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(16)
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .borderRadius(16)
    .shadow({ radius: 16, color: '#10000000', offsetX: 0, offsetY: 4 })
  }

  @Builder
  aboutCard() {
    Column() {
      Text(L10n.t('关于', 'About'))
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('sys.color.font_primary'))
      Text(`拾云 Shiyun ${APP_VERSION}`)
        .fontSize(13)
        .fontColor($r('sys.color.font_secondary'))
        .margin({ top: 8 })
      Text(L10n.t(
        '本地优先：解析与下载都在设备上完成，不包含上游匿名统计、社区、版本策略或默认插件源。',
        'Local first: parsing and downloads stay on device. No upstream analytics, community, version policy or default plugin sources.'
      ))
        .fontSize(13)
        .fontColor($r('sys.color.font_secondary'))
        .lineHeight(19)
        .margin({ top: 6 })
      Text(L10n.t(
        '内置 TurboDL 0.8.1 下载引擎：HTTP/HTTPS 多连接分段下载、断点续传、SHA-256 校验。下载文件保存在应用沙盒，完成后可在「下载」页导出到系统文件。',
        'Built-in TurboDL 0.8.1 engine: multi-connection HTTP/HTTPS range downloads, resumable checkpoints and SHA-256 verification. Files stay in the app sandbox until you export them from Downloads.'
      ))
        .fontSize(13)
        .fontColor($r('sys.color.font_secondary'))
        .lineHeight(19)
        .margin({ top: 6 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(16)
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .borderRadius(16)
    .shadow({ radius: 16, color: '#10000000', offsetX: 0, offsetY: 4 })
  }

  @Builder
  selectedSection() {
    if (this.section === 'general') {
      Column() {
        this.languageCard()
        Column() {
          this.updateCard()
        }
        .margin({ top: 12 })
      }
      .width('100%')
    } else if (this.section === 'download') {
      this.downloadCard()
    } else if (this.section === 'backup') {
      Column() {
        this.backupCard()
        Column() {
          this.logCard()
        }
        .margin({ top: 12 })
      }
      .width('100%')
    } else if (this.section === 'network') {
      Column() {
        this.networkCard()
        Column() {
          this.diagnosticCard()
        }
        .margin({ top: 12 })
      }
      .width('100%')
    } else if (this.section === 'dev') {
      this.devCard()
    } else if (this.section === 'resolve') {
      this.providersCard()
    } else {
      this.aboutCard()
    }
  }

  private sectionTitle(): string {
    if (this.section === 'general') {
      return L10n.t('语言与更新', 'Language & updates');
    }
    if (this.section === 'download') {
      return L10n.t('下载设置', 'Download settings');
    }
    if (this.section === 'backup') {
      return L10n.t('备份与日志', 'Backup & logs');
    }
    if (this.section === 'network') {
      return L10n.t('网络与诊断', 'Network & diagnostics');
    }
    if (this.section === 'resolve') {
      return L10n.t('解析能力', 'Resolver support');
    }
    if (this.section === 'dev') {
      return L10n.t('开发菜单', 'Developer menu');
    }
    return L10n.t('关于拾云', 'About Shiyun');
  }

  @Builder
  sectionChip(key: string, title: string, icon: Resource) {
    Row() {
      SymbolGlyph(icon)
        .fontSize(16)
        .fontColor([this.section === key ? $r('sys.color.brand') : $r('sys.color.font_secondary')])
      Text(title)
        .fontSize(13)
        .fontWeight(this.section === key ? FontWeight.Medium : FontWeight.Regular)
        .fontColor(this.section === key ? $r('sys.color.brand') : $r('sys.color.font_primary'))
        .margin({ left: 5 })
    }
    .height(36)
    .padding({ left: 12, right: 12 })
    .borderRadius(18)
    .backgroundColor(this.section === key
      ? $r('sys.color.comp_background_tertiary')
      : $r('sys.color.comp_background_list_card'))
    .border({
      width: 1,
      color: this.section === key ? $r('sys.color.brand') : $r('sys.color.comp_divider')
    })
    .animation({ duration: 180, curve: Curve.EaseOut })
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.96 })
    .margin({ right: 8 })
    .onClick(() => {
      animateTo({ duration: 200, curve: Curve.EaseOut }, () => {
        this.section = key;
      });
    })
  }

  @Builder
  categoryItem(key: string, title: string, icon: Resource) {
    Row() {
      SymbolGlyph(icon)
        .fontSize(20)
        .fontColor([this.section === key ? $r('sys.color.brand') : $r('sys.color.font_secondary')])
        .scale({
          x: this.section === key ? 1.08 : 1,
          y: this.section === key ? 1.08 : 1
        })
        .animation({ duration: 180, curve: Curve.Friction })
      Text(title)
        .fontSize(14)
        .fontWeight(this.section === key ? FontWeight.Medium : FontWeight.Regular)
        .fontColor(this.section === key ? $r('sys.color.brand') : $r('sys.color.font_primary'))
        .margin({ left: 10 })
    }
    .width('100%')
    .height(48)
    .padding({ left: 14, right: 14 })
    .borderRadius(12)
    .backgroundColor(this.section === key ? $r('sys.color.comp_background_tertiary') : Color.Transparent)
    .animation({ duration: 200, curve: Curve.EaseOut })
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.98 })
    .onClick(() => {
      animateTo({ duration: 200, curve: Curve.EaseOut }, () => {
        this.section = key;
      });
    })
  }

  @Builder
  wideLayout() {
    Row() {
      Column() {
        Text(L10n.t('设置', 'Settings'))
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('sys.color.font_primary'))
          .margin({ bottom: 16 })
        this.categoryItem('general', L10n.t('语言', 'Language'), $r('sys.symbol.gearshape'))
        this.categoryItem('download', L10n.t('下载', 'Downloads'), $r('sys.symbol.arrow_down_circle'))
        this.categoryItem('backup', L10n.t('备份与日志', 'Backup & logs'), $r('sys.symbol.doc_text'))
        this.categoryItem('network', L10n.t('网络与诊断', 'Network & diagnostics'), $r('sys.symbol.folder'))
        this.categoryItem('resolve', L10n.t('解析能力', 'Resolver'), $r('sys.symbol.magnifyingglass'))
        this.categoryItem('dev', L10n.t('开发菜单', 'Developer'), $r('sys.symbol.gearshape'))
        this.categoryItem('about', L10n.t('关于', 'About'), $r('sys.symbol.doc_text'))
      }
      .width(240)
      .height('100%')
      .alignItems(HorizontalAlign.Start)
      .padding({ left: 16, right: 16, top: 20 })
      .backgroundColor($r('sys.color.background_primary'))

      Scroll() {
        Column() {
          Text(this.sectionTitle())
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('sys.color.font_primary'))
            .width('100%')
            .margin({ bottom: 16 })
          this.selectedSection()
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 20, bottom: 32 })
      }
      .layoutWeight(1)
      .height('100%')
      .align(Alignment.TopStart)
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('sys.color.background_secondary'))
  }

  @Builder
  narrowLayout() {
    Column() {
      Column() {
        Text(L10n.t('设置', 'Settings'))
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('sys.color.font_primary'))
        Text(L10n.t('按分类查看设置', 'Settings by category'))
          .fontSize(14)
          .fontColor($r('sys.color.font_secondary'))
          .margin({ top: 4 })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .padding({ left: 20, right: 20, top: 16, bottom: 8 })

      Scroll() {
        Row() {
          this.sectionChip('general', L10n.t('语言与更新', 'Language'), $r('sys.symbol.gearshape'))
          this.sectionChip('download', L10n.t('下载', 'Downloads'), $r('sys.symbol.arrow_down_circle'))
          this.sectionChip('backup', L10n.t('备份与日志', 'Backup & logs'), $r('sys.symbol.doc_text'))
          this.sectionChip('network', L10n.t('网络与诊断', 'Network'), $r('sys.symbol.folder'))
          this.sectionChip('resolve', L10n.t('解析能力', 'Resolver'), $r('sys.symbol.magnifyingglass'))
          this.sectionChip('dev', L10n.t('开发菜单', 'Developer'), $r('sys.symbol.gearshape'))
          this.sectionChip('about', L10n.t('关于', 'About'), $r('sys.symbol.doc_text'))
        }
        .padding({ left: 16, right: 8 })
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')
      .margin({ bottom: 4 })

      Scroll() {
        Column() {
          Text(this.sectionTitle())
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('sys.color.font_primary'))
            .width('100%')
            .margin({ bottom: 12 })
          this.selectedSection()
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .padding({ left: 16, right: 16, top: 8, bottom: 24 })
      }
      .layoutWeight(1)
      .width('100%')
      .align(Alignment.TopStart)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('sys.color.background_secondary'))
  }

  build() {
    Column() {
      if (this.isWide) {
        this.wideLayout()
      } else {
        this.narrowLayout()
      }
    }
    .width('100%')
    .height('100%')
  }
}
