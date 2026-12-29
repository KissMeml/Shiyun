import { PreferenceKeys, PreferencesStore } from './PreferencesStore';

/** 一次网络/下载诊断记录，最多保留 10 条。 */
export interface DiagnosticRecord {
  id: string;
  ts: number;
  target: string;
  summary: string;
  result: string;
}

const MAX_RECORDS: number = 10;

export class DiagnosticStore {
  static load(): DiagnosticRecord[] {
    const raw = PreferencesStore.getString(PreferenceKeys.DIAG_HISTORY, '');
    if (raw.length === 0) {
      return [];
    }
    try {
      const parsed = JSON.parse(raw) as DiagnosticRecord[];
      if (!Array.isArray(parsed)) {
        return [];
      }
      const result: DiagnosticRecord[] = [];
      for (const item of parsed) {
        if (!item.id || item.result.length === 0) {
          continue;
        }
        result.push({
          id: item.id,
          ts: typeof item.ts === 'number' ? item.ts : Date.now(),
          target: item.target ?? '',
          summary: item.summary ?? '',
          result: item.result
        });
        if (result.length >= MAX_RECORDS) {
          break;
        }
      }
      return result;
    } catch (err) {
      return [];
    }
  }

  static add(target: string, summary: string, result: string): DiagnosticRecord[] {
    const record: DiagnosticRecord = {
      id: `diag-${Date.now()}-${Math.floor(Math.random() * 100000)}`,
      ts: Date.now(),
      target: target,
      summary: summary,
      result: result
    };
    const current = DiagnosticStore.load();
    const updated: DiagnosticRecord[] = [record];
    for (const item of current) {
      updated.push(item);
    }
    const limited = updated.slice(0, MAX_RECORDS);
    PreferencesStore.putString(PreferenceKeys.DIAG_HISTORY, JSON.stringify(limited));
    return limited;
  }

  static remove(id: string): DiagnosticRecord[] {
    const updated = DiagnosticStore.load().filter((item: DiagnosticRecord) => item.id !== id);
    PreferencesStore.putString(PreferenceKeys.DIAG_HISTORY, JSON.stringify(updated));
    return updated;
  }

  static clear(): void {
    PreferencesStore.putString(PreferenceKeys.DIAG_HISTORY, '[]');
  }
}
