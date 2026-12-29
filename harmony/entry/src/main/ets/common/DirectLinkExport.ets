/**
 * 下载直链导出（对应 Android core/.../DirectLinkExport.kt）。
 * 把解析得到的直链与请求头拼成 curl / aria2c 命令，方便复制到外部工具下载。
 */

interface HeaderPair {
  name: string;
  value: string;
}

/** 过滤空值、含换行的请求头，并按名称忽略大小写排序。 */
export function filteredHeaders(headers?: Record<string, string>): HeaderPair[] {
  if (headers === undefined || headers === null) {
    return [];
  }
  const pairs: HeaderPair[] = [];
  const keys: string[] = Object.keys(headers);
  for (const key of keys) {
    const value = headers[key];
    if (typeof key !== 'string' || typeof value !== 'string') {
      continue;
    }
    const name = key.trim();
    const trimmed = value.trim();
    if (name.length === 0 || trimmed.length === 0) {
      continue;
    }
    if (name.indexOf('\r') >= 0 || name.indexOf('\n') >= 0 ||
      trimmed.indexOf('\r') >= 0 || trimmed.indexOf('\n') >= 0) {
      continue;
    }
    pairs.push({ name: name, value: trimmed });
  }
  pairs.sort((a: HeaderPair, b: HeaderPair): number => {
    const left = a.name.toLowerCase();
    const right = b.name.toLowerCase();
    if (left < right) {
      return -1;
    }
    if (left > right) {
      return 1;
    }
    return 0;
  });
  return pairs;
}

export function hasImportantHeaders(headers?: Record<string, string>): boolean {
  return filteredHeaders(headers).length > 0;
}

/** 文件名非法字符替换为下划线，空名回退 download.bin。 */
export function exportFileName(raw: string): string {
  const cleaned = (raw ?? '').trim().replace(/[\\/:*?"<>|\r\n]/g, '_');
  return cleaned.length > 0 ? cleaned : 'download.bin';
}

/** 参数用双引号包裹并转义反斜杠与双引号。 */
export function quoteArg(value: string): string {
  return `"${value.replace(/\\/g, '\\\\').replace(/"/g, '\\"')}"`;
}

export function toCurlCommand(url: string, fileName: string = '', headers?: Record<string, string>): string {
  let command = 'curl -L';
  if (fileName.trim().length > 0) {
    command += ` -o ${quoteArg(exportFileName(fileName))}`;
  }
  const pairs = filteredHeaders(headers);
  for (const pair of pairs) {
    command += ` -H ${quoteArg(`${pair.name}: ${pair.value}`)}`;
  }
  command += ` ${quoteArg(url.trim())}`;
  return command;
}

export function toAria2Command(
  url: string,
  fileName: string = '',
  headers?: Record<string, string>,
  connections: number = 16
): string {
  const count = Math.min(16, Math.max(1, Math.floor(connections)));
  let command = `aria2c -x ${count} -s ${count}`;
  if (fileName.trim().length > 0) {
    command += ` -o ${quoteArg(exportFileName(fileName))}`;
  }
  const pairs = filteredHeaders(headers);
  for (const pair of pairs) {
    command += ` --header=${quoteArg(`${pair.name}: ${pair.value}`)}`;
  }
  command += ` ${quoteArg(url.trim())}`;
  return command;
}

/** 从 URL 路径里粗略取一个文件名，用于默认保存名。 */
export function guessNameFromUrl(url: string): string {
  const clean = (url ?? '').split('#')[0].split('?')[0];
  const slash = clean.lastIndexOf('/');
  const tail = slash >= 0 ? clean.substring(slash + 1) : clean;
  if (tail.length === 0) {
    return 'download.bin';
  }
  try {
    return decodeURIComponent(tail);
  } catch (err) {
    return tail;
  }
}
