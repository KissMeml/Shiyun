/** 应用内运行日志（仅保留本次运行，最多 500 条），供设置页实时查看与导出。 */
export interface AppLogEntry {
  ts: number;
  level: string;
  tag: string;
  message: string;
}

const MAX_ENTRIES: number = 500;

function pad2(value: number): string {
  return `${value}`.padStart(2, '0');
}

function formatTime(ts: number): string {
  const date = new Date(ts);
  return `${date.getFullYear()}-${pad2(date.getMonth() + 1)}-${pad2(date.getDate())} ` +
    `${pad2(date.getHours())}:${pad2(date.getMinutes())}:${pad2(date.getSeconds())}`;
}

export class AppLog {
  private static entries: AppLogEntry[] = [];
  private static listeners: (() => void)[] = [];

  static addListener(listener: () => void): void {
    if (AppLog.listeners.indexOf(listener) < 0) {
      AppLog.listeners.push(listener);
    }
  }

  static removeListener(listener: () => void): void {
    const index = AppLog.listeners.indexOf(listener);
    if (index >= 0) {
      AppLog.listeners.splice(index, 1);
    }
  }

  static info(tag: string, message: string): void {
    AppLog.push('I', tag, message);
  }

  static warn(tag: string, message: string): void {
    AppLog.push('W', tag, message);
  }

  static error(tag: string, message: string): void {
    AppLog.push('E', tag, message);
  }

  private static push(level: string, tag: string, message: string): void {
    const entry: AppLogEntry = {
      ts: Date.now(),
      level: level,
      tag: tag,
      message: message.replace(/\r?\n/g, ' | ')
    };
    AppLog.entries.push(entry);
    if (AppLog.entries.length > MAX_ENTRIES) {
      AppLog.entries.splice(0, AppLog.entries.length - MAX_ENTRIES);
    }
    for (const listener of AppLog.listeners) {
      try {
        listener();
      } catch (err) {
        // 日志监听器异常不影响业务
      }
    }
  }

  static list(): AppLogEntry[] {
    return AppLog.entries.slice();
  }

  static lines(): string[] {
    const result: string[] = [];
    for (const entry of AppLog.entries) {
      result.push(`${formatTime(entry.ts)} ${entry.level}/${entry.tag} ${entry.message}`);
    }
    return result;
  }

  static exportText(appVersion: string): string {
    const header: string[] = [
      'Shiyun HarmonyOS runtime log',
      `App version: ${appVersion}`,
      `Exported at: ${formatTime(Date.now())}`,
      `Entries: ${AppLog.entries.length}`,
      '----------------------------------------'
    ];
    return header.concat(AppLog.lines()).join('\n') + '\n';
  }

  static clear(): void {
    AppLog.entries = [];
    for (const listener of AppLog.listeners) {
      try {
        listener();
      } catch (err) {
        // 忽略
      }
    }
  }
}
