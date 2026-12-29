import { L10n } from './L10n';

export interface ProviderInfo {
  id: string;
  zh: string;
  en: string;
}

/** 与 Go 解析核 / Kotlin core 对齐的网盘与内容平台清单。 */
export const SUPPORTED_PROVIDERS: ProviderInfo[] = [
  { id: 'quark', zh: '夸克网盘', en: 'Quark Drive' },
  { id: 'uc', zh: 'UC 网盘', en: 'UC Drive' },
  { id: 'xunlei', zh: '迅雷云盘', en: 'Xunlei Drive' },
  { id: 'baidu', zh: '百度网盘', en: 'Baidu Netdisk' },
  { id: 'c139', zh: '中国移动云盘', en: 'China Mobile Cloud' },
  { id: 'pan123', zh: '123 云盘', en: '123 Pan' },
  { id: 'pan115', zh: '115 网盘', en: '115 Drive' },
  { id: 'aliyun', zh: '阿里云盘', en: 'Aliyun Drive' },
  { id: 'tianyi', zh: '天翼云盘', en: 'Tianyi Cloud' },
  { id: 'weiyun', zh: '腾讯微云', en: 'Weiyun' },
  { id: 'wopan', zh: '联通沃盘', en: 'Wopan' },
  { id: 'pikpak', zh: 'PikPak', en: 'PikPak' },
  { id: 'guangya', zh: '光鸭云盘', en: 'GuangYa Drive' },
  { id: 'feijipan', zh: '小飞机网盘', en: 'Feijipan' },
  { id: 'ctfile', zh: '城通网盘', en: 'CTfile' },
  { id: 'ilanzou', zh: '蓝奏云优享版', en: 'Lanzou Premium' },
  { id: 'lanzou', zh: '蓝奏云盘', en: 'Lanzou Drive' },
  { id: 'github', zh: 'GitHub', en: 'GitHub' },
  { id: 'direct', zh: '直链', en: 'Direct' },
  { id: 'magnet', zh: '磁力链接', en: 'Magnet' },
  { id: 'douyin', zh: '抖音', en: 'Douyin' },
  { id: 'bilibili', zh: '哔哩哔哩', en: 'Bilibili' },
  { id: 'xhs', zh: '小红书', en: 'Xiaohongshu' },
  { id: 'kuaishou', zh: '快手', en: 'Kuaishou' },
  { id: 'weibo', zh: '微博', en: 'Weibo' },
  { id: 'acfun', zh: 'AcFun', en: 'AcFun' },
  { id: 'pixiv', zh: 'Pixiv', en: 'Pixiv' }
];

/** 平台官方图标（来自仓库现有 Android/iOS 资源与各平台官方站点 icon）；无图标时返回 undefined。 */
export function platformLogo(platform: string): Resource | undefined {
  switch (platform) {
    case 'quark': return $r('app.media.logo_quark');
    case 'uc': return $r('app.media.logo_uc');
    case 'xunlei': return $r('app.media.logo_xunlei');
    case 'baidu': return $r('app.media.logo_baidu');
    case 'c139': return $r('app.media.logo_c139');
    case 'pan123': return $r('app.media.logo_pan123');
    case 'pan115': return $r('app.media.logo_pan115');
    case 'aliyun': return $r('app.media.logo_aliyun');
    case 'tianyi': return $r('app.media.logo_tianyi');
    case 'weiyun': return $r('app.media.logo_weiyun');
    case 'wopan': return $r('app.media.logo_wopan');
    case 'pikpak': return $r('app.media.logo_pikpak');
    case 'guangya': return $r('app.media.logo_guangya');
    case 'feijipan': return $r('app.media.logo_feijipan');
    case 'ctfile': return $r('app.media.logo_ctfile');
    case 'ilanzou': return $r('app.media.logo_ilanzou');
    case 'lanzou': return $r('app.media.logo_lanzou');
    case 'github': return $r('app.media.logo_github');
    case 'douyin': return $r('app.media.logo_douyin');
    case 'bilibili': return $r('app.media.logo_bilibili');
    case 'xhs': return $r('app.media.logo_xhs');
    case 'kuaishou': return $r('app.media.logo_kuaishou');
    case 'weibo': return $r('app.media.logo_weibo');
    case 'acfun': return $r('app.media.logo_acfun');
    case 'pixiv': return $r('app.media.logo_pixiv');
    default: return undefined;
  }
}

export function platformLabel(platform: string): string {
  if (platform.length === 0) {
    return L10n.t('未知', 'Unknown');
  }
  for (const provider of SUPPORTED_PROVIDERS) {
    if (provider.id === platform) {
      return L10n.t(provider.zh, provider.en);
    }
  }
  return platform;
}

export function linkKindLabel(kind: string): string {
  switch (kind) {
    case 'share':
      return L10n.t('网盘分享', 'Cloud share');
    case 'video':
      return L10n.t('视频链接', 'Video link');
    case 'github':
      return 'GitHub';
    case 'magnet':
      return L10n.t('磁力链接', 'Magnet');
    case 'command':
      return L10n.t('口令', 'Kouling');
    default:
      return L10n.t('直链', 'Direct');
  }
}
