export function formatBytes(bytes: number): string {
  if (!Number.isFinite(bytes) || bytes <= 0) {
    return '0 B';
  }
  const units: string[] = ['B', 'KB', 'MB', 'GB', 'TB'];
  let value = bytes;
  let index = 0;
  while (value >= 1024 && index < units.length - 1) {
    value = value / 1024;
    index++;
  }
  const text = index === 0 ? value.toFixed(0) : value.toFixed(1);
  return `${text} ${units[index]}`;
}

export function formatSpeed(bytesPerSecond: number): string {
  if (!Number.isFinite(bytesPerSecond) || bytesPerSecond <= 0) {
    return '0 B/s';
  }
  return `${formatBytes(bytesPerSecond)}/s`;
}

export function formatDuration(seconds: number): string {
  if (!Number.isFinite(seconds) || seconds <= 0) {
    return '0s';
  }
  const total = Math.ceil(seconds);
  if (total < 60) {
    return `${total}s`;
  }
  const hours = Math.floor(total / 3600);
  const minutes = Math.floor((total % 3600) / 60);
  const secs = total % 60;
  if (hours > 0) {
    return `${hours}:${`${minutes}`.padStart(2, '0')}:${`${secs}`.padStart(2, '0')}`;
  }
  return `${minutes}:${`${secs}`.padStart(2, '0')}`;
}

export function sanitizeFileName(raw: string): string {
  const trimmed = (raw ?? '').trim();
  const cleaned = trimmed
    .replace(/[\\/:*?"<>|\u0000-\u001f]/g, '_')
    .replace(/\.+$/g, '');
  return cleaned.length > 0 ? cleaned : 'download';
}

export function guessFileNameFromUrl(rawUrl: string): string {
  let value = rawUrl;
  const hashIndex = value.indexOf('#');
  if (hashIndex >= 0) {
    value = value.substring(0, hashIndex);
  }
  const queryIndex = value.indexOf('?');
  if (queryIndex >= 0) {
    value = value.substring(0, queryIndex);
  }
  const slashIndex = value.lastIndexOf('/');
  if (slashIndex >= 0 && slashIndex < value.length - 1) {
    value = value.substring(slashIndex + 1);
  } else {
    value = '';
  }
  let decoded = value;
  try {
    decoded = decodeURIComponent(value);
  } catch (err) {
    decoded = value;
  }
  return sanitizeFileName(decoded);
}
