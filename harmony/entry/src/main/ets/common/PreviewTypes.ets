/** 预览类型识别：与 Android `PreviewTypes` 保持一致的常见后缀集合。 */
export type PreviewKind = '' | 'image' | 'video' | 'audio' | 'text';

const IMAGE_EXTS: string[] = [
  'jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp', 'svg', 'heic', 'heif', 'ico', 'avif'
];
const VIDEO_EXTS: string[] = [
  'mp4', 'm4v', 'mov', 'mkv', 'webm', 'avi', 'flv', 'ts', 'm2ts', 'm3u8', 'mpg', 'mpeg', '3gp', 'wmv'
];
const AUDIO_EXTS: string[] = [
  'mp3', 'flac', 'wav', 'aac', 'm4a', 'ogg', 'oga', 'opus', 'wma', 'ape', 'amr'
];
const TEXT_EXTS: string[] = [
  'txt', 'md', 'markdown', 'log', 'json', 'xml', 'csv', 'tsv', 'ini', 'cfg', 'conf',
  'yaml', 'yml', 'toml', 'html', 'htm', 'css', 'js', 'mjs', 'ts', 'tsx', 'jsx', 'vue',
  'py', 'java', 'kt', 'kts', 'go', 'c', 'h', 'cpp', 'hpp', 'cc', 'rs', 'rb', 'php',
  'sh', 'bash', 'zsh', 'bat', 'ps1', 'sql', 'srt', 'ass', 'vtt', 'nfo', 'properties', 'env'
];

function extensionOf(name: string): string {
  const clean = (name ?? '').trim();
  const query = clean.indexOf('?');
  const base = query >= 0 ? clean.substring(0, query) : clean;
  const slash = base.lastIndexOf('/');
  const fileName = slash >= 0 ? base.substring(slash + 1) : base;
  const dot = fileName.lastIndexOf('.');
  if (dot < 0 || dot >= fileName.length - 1) {
    return '';
  }
  return fileName.substring(dot + 1).toLowerCase();
}

export function previewKindOf(name: string): PreviewKind {
  const ext = extensionOf(name);
  if (ext.length === 0) {
    return '';
  }
  if (IMAGE_EXTS.indexOf(ext) >= 0) {
    return 'image';
  }
  if (VIDEO_EXTS.indexOf(ext) >= 0) {
    return 'video';
  }
  if (AUDIO_EXTS.indexOf(ext) >= 0) {
    return 'audio';
  }
  if (TEXT_EXTS.indexOf(ext) >= 0) {
    return 'text';
  }
  return '';
}

export function isPreviewable(name: string): boolean {
  return previewKindOf(name).length > 0;
}

export function previewKindLabel(kind: PreviewKind): string {
  switch (kind) {
    case 'image':
      return '图片';
    case 'video':
      return '视频';
    case 'audio':
      return '音频';
    case 'text':
      return '文本';
    default:
      return '';
  }
}
