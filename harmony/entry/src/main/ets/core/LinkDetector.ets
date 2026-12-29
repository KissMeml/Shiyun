/**
 * 纯 ArkTS 的链接识别（Detect）实现，行为与 shiyun-mygo/internal/parser/parser.go 的 Detect 对齐。
 * 只负责「识别出这是什么链接」，不发起任何网络请求；各网盘的解析仍由解析核完成。
 */
import { createParsedLink, ParsedLink } from '../model/Models';

const RE_URL = /https?:\/\/[^\s一-鿿<>"]+/;
const RE_BARE_URL = /(?:pan\.quark\.cn|drive\.uc\.cn|pan\.xunlei\.com|pan\.baidu\.com|(?:yun|caiyun|mcloud)\.139\.com|(?:[a-z0-9-]+\.)*123(?:pan|\d+)\.(?:com|cn)|115(?:cdn|rc)?\.com|www\.guangyapan\.com|guangyapan\.com|(?:[a-z0-9-]+\.)*ilanzou\.(?:com|net|org|cn)|(?:[a-z0-9-]+\.)*(?:lanzou[a-z0-9-]*|lan[zs]o[ux]|lanzn)\.(?:com|net|org|cn)|(?:[a-z0-9-]+\.)*feiji(?:pan|x)\.com|(?:[a-z0-9-]+\.)*(?:ctfile\.(?:com|net|cc|cn)|545c\.com|400gb\.com|pipipan\.com))\/[^\s一-鿿<>"]+/i;

const RE_QUARK = /pan\.quark\.cn\/s\/([A-Za-z0-9]+)/i;
const RE_UC = /drive\.uc\.cn\/s\/([A-Za-z0-9]+)/i;
const RE_XUNLEI = /pan\.xunlei\.com\/s\/([A-Za-z0-9_-]+)/i;
const RE_BAIDU = /pan\.baidu\.com\/s\/([A-Za-z0-9_-]+)/i;
const RE_BAIDU_SURL = /pan\.baidu\.com\/[^?\s]*[?&]surl=([A-Za-z0-9_-]+)/i;
const RE_C139 = /(?:yun|caiyun|mcloud)\.139\.com\/(?:(?:shareweb|sharewap|link)\/(?:.*?\/)?[wm]\/i(?:\/|\?)|[wm]\/i(?:\/|\?)|w\/)([A-Za-z0-9_-]+)/i;
const RE_C139_LINK_ID = /(?:yun|caiyun|mcloud)\.139\.com\/[^?\s]*[?&]linkID=([A-Za-z0-9_-]+)/i;
const RE_PAN123 = /(?:^|[/.])123(?:pan|\d+)\.(?:com|cn)\/s\/([A-Za-z0-9_-]+)/i;
const RE_PAN123_SUB = /123(?:pan|\d+)\.(?:com|cn)\/123pan\/([A-Za-z0-9_-]+)/i;
const RE_PAN123_SRR = /123(?:pan|\d+)\.(?:com|cn)\/[^?\s]*[?&]sk=([A-Za-z0-9_-]+)/i;
const RE_PAN115 = /115(?:cdn|rc)?\.com\/s\/([A-Za-z0-9]+)/i;
const RE_PAN115_CMD = /115(?:cdn|rc)?\.com\/(sw[A-Za-z0-9]{8,})-([A-Za-z0-9]{4,8})/i;
const RE_GUANGYA = /guangyapan\.com\/s\/([A-Za-z0-9_-]+)/i;
const RE_ILANZOU = /(?:^|[/.])ilanzou\.(?:com|net|org|cn)\/s\/([A-Za-z0-9_-]+)/i;
const RE_LANZOU = /(?:^|[/.])(?:lanzou[a-z0-9-]*|lan[zs]o[ux]|lanzn)\.(?:com|net|org|cn)\/([A-Za-z0-9_-]+)/i;
const RE_FEIJIPAN = /(?:^|[/.])feiji(?:pan|x)\.com\/(?:#\/)?s\/([A-Za-z0-9]{4,64})/i;
const RE_CTFILE = /(?:^|[/.])(?:ctfile\.(?:com|net|cc|cn)|545c\.com|400gb\.com|pipipan\.com)\/(?:f|file)\/([A-Za-z0-9]+(?:[-_][A-Za-z0-9]+)*)/i;

const RE_PWD_URL = /[?&#](?:pwd|password|pass|passcode|code|p)=([A-Za-z0-9]{4,8})/i;
const RE_PWD_FRAGMENT = /#([A-Za-z0-9]{4,6})$/;
const RE_PWD_TEXT = /(?:提取码|访问码|密码)[：:\s]*([A-Za-z0-9]{4,8})/;
const RE_BAIDU_FRAGMENT_PATH = /(?:^|[#?&/])path=([^&#]+)/i;

const RE_GH_REPO = /^https?:\/\/github\.com\/([^/]+)\/([^/?#]+)(?:\/releases(?:\/tag\/([^/?#]+))?)?\/?$/i;
const RE_GH_TREE = /^https?:\/\/github\.com\/([^/]+)\/([^/?#]+)\/tree\/([^/?#]+)(?:\/([^?#]*))?/i;
const RE_GH_BLOB = /^https?:\/\/github\.com\/([^/]+)\/([^/?#]+)\/blob\/([^/?#]+)\/([^?#]+)/i;
const RE_GH_RAW = /^https?:\/\/github\.com\/([^/]+)\/([^/?#]+)\/raw\/([^/?#]+)\/([^?#]+)/i;
const RE_GH_RAW_DIRECT = /^https?:\/\/raw\.githubusercontent\.com\/([^/]+)\/([^/?#]+)\/([^/?#]+)\/([^?#]+)/i;
const RE_GH_RELEASE_DL = /^https?:\/\/github\.com\/([^/]+)\/([^/?#]+)\/releases\/download\/([^/?#]+)\/([^?#]+)/i;
const RE_GH_USERS_API = /^https?:\/\/(?:api\.)?github\.com\/users\/([^/?#]+)\/repos\/?/i;
const RE_GH_ACCOUNT = /^https?:\/\/github\.com\/([A-Za-z0-9_.-]+)\/?(?:[?#].*)?$/i;

const GH_SPECIAL_PATHS: string[] = [
  'features', 'topics', 'trending', 'collections', 'events',
  'sponsors', 'about', 'pricing', 'login', 'signup', 'join',
  'marketplace', 'explore', 'notifications', 'settings', 'new',
  'orgs', 'sites', 'customer-stories', 'team', 'enterprise',
  'readme', 'contact', 'security', 'resources', 'users'
];

const RE_DOUYIN = /(?:(?:v|jx|www|m|jingxuan)\.)?douyin\.com|iesdouyin\.com/i;
const RE_BILIBILI = /(?:bilibili\.com\/video\/|b23\.tv\/|bili2233\.cn\/)/i;
const RE_XHS = /(?:xiaohongshu\.com|xhslink\.(?:com|cn))/i;
const RE_KUAISHOU = /(?:kuaishou\.com|v\.kuaishou\.com)/i;
const RE_WEIBO = /(?:weibo\.com\/tv\/show\/\d{4}:\d+|video\.weibo\.com\/show\?[^\s]*fid=\d+:\d+|(?:m\.)?weibo\.cn\/(?:status|statuses|detail)\/[0-9A-Za-z]+|weibo\.com\/\d+\/[0-9A-Za-z]{6,})/i;
const RE_WEIBO_PROFILE = /weibo\.com\/\d+\/(?:profile|follow|fans|photos|videos)(?:[/?#]|$)/i;
const RE_ACFUN = /acfun\.cn\/[^\s]*(?:ac=|\/ac)\d+/i;
const RE_PIXIV = /pixiv\.net/i;

class ShareCheck {
  re: RegExp;
  platform: string;
  trimLeadingOne: boolean;
  fragmentPwd: boolean;

  constructor(re: RegExp, platform: string, trimLeadingOne: boolean, fragmentPwd: boolean) {
    this.re = re;
    this.platform = platform;
    this.trimLeadingOne = trimLeadingOne;
    this.fragmentPwd = fragmentPwd;
  }
}

const SHARE_CHECKS: ShareCheck[] = [
  new ShareCheck(RE_QUARK, 'quark', false, false),
  new ShareCheck(RE_UC, 'uc', false, false),
  new ShareCheck(RE_XUNLEI, 'xunlei', false, false),
  new ShareCheck(RE_BAIDU, 'baidu', true, false),
  new ShareCheck(RE_BAIDU_SURL, 'baidu', false, false),
  new ShareCheck(RE_C139, 'c139', false, false),
  new ShareCheck(RE_C139_LINK_ID, 'c139', false, false),
  new ShareCheck(RE_PAN123, 'pan123', false, false),
  new ShareCheck(RE_PAN123_SUB, 'pan123', false, false),
  new ShareCheck(RE_PAN123_SRR, 'pan123', false, false),
  new ShareCheck(RE_PAN115, 'pan115', false, false),
  new ShareCheck(RE_GUANGYA, 'guangya', false, false),
  new ShareCheck(RE_FEIJIPAN, 'feijipan', false, true),
  new ShareCheck(RE_CTFILE, 'ctfile', false, true),
  new ShareCheck(RE_ILANZOU, 'ilanzou', false, false),
  new ShareCheck(RE_LANZOU, 'lanzou', false, false)
];

class VideoCheck {
  re: RegExp;
  platform: string;
  excludeProfile: boolean;

  constructor(re: RegExp, platform: string, excludeProfile: boolean) {
    this.re = re;
    this.platform = platform;
    this.excludeProfile = excludeProfile;
  }
}

const VIDEO_CHECKS: VideoCheck[] = [
  new VideoCheck(RE_DOUYIN, 'douyin', false),
  new VideoCheck(RE_BILIBILI, 'bilibili', false),
  new VideoCheck(RE_XHS, 'xhs', false),
  new VideoCheck(RE_KUAISHOU, 'kuaishou', false),
  new VideoCheck(RE_WEIBO, 'weibo', true),
  new VideoCheck(RE_ACFUN, 'acfun', false),
  new VideoCheck(RE_PIXIV, 'pixiv', false)
];

export function sanitizeShareInput(raw: string): string {
  let text = raw.trim();
  text = text.replace(/https\\:\/\//g, 'https://');
  text = text.replace(/http\\:\/\//g, 'http://');
  const reDelete = /([A-Za-z0-9:/._?#&=%-])(?:删|%e5%88%a0)([A-Za-z0-9:/._?#&=%-])/gi;
  for (let round = 0; round < 4; round++) {
    const next = text.replace(reDelete, '$1$2');
    if (next === text) {
      break;
    }
    text = next;
  }
  return text;
}

function trimUrlTail(value: string): string {
  return value.replace(/[。，,;；)\]}"'`]+$/g, '');
}

function extractBaiduShareInitialDir(rawUrl: string): string {
  const hashIndex = rawUrl.indexOf('#');
  if (hashIndex < 0) {
    return '';
  }
  const match = RE_BAIDU_FRAGMENT_PATH.exec(rawUrl.substring(hashIndex + 1));
  if (!match || match.length < 2) {
    return '';
  }
  let decoded = match[1];
  try {
    decoded = decodeURIComponent(match[1]);
  } catch (err) {
    decoded = match[1];
  }
  decoded = decoded.trim();
  if (decoded === '' || decoded === '/') {
    return '';
  }
  if (!decoded.startsWith('/')) {
    decoded = '/' + decoded;
  }
  return decoded.replace(/\/+$/g, '');
}

function isGitHubUrl(rawUrl: string): boolean {
  if (RE_GH_RAW_DIRECT.test(rawUrl) || RE_GH_RELEASE_DL.test(rawUrl) || RE_GH_RAW.test(rawUrl) ||
    RE_GH_BLOB.test(rawUrl) || RE_GH_TREE.test(rawUrl) || RE_GH_USERS_API.test(rawUrl)) {
    return true;
  }
  const repoMatch = RE_GH_REPO.exec(rawUrl);
  if (repoMatch && repoMatch.length >= 3) {
    return GH_SPECIAL_PATHS.indexOf(repoMatch[1].toLowerCase()) < 0;
  }
  const accountMatch = RE_GH_ACCOUNT.exec(rawUrl);
  if (accountMatch && accountMatch.length >= 2) {
    return GH_SPECIAL_PATHS.indexOf(accountMatch[1].toLowerCase()) < 0;
  }
  return false;
}

function firstMatch(re: RegExp, value: string): string {
  const match = re.exec(value);
  return match && match.length > 1 ? match[1] : '';
}

/**
 * 从任意分享文本中识别链接。识别不出时返回 null（口令文本识别尚未移植）。
 */
export function detectLink(text: string): ParsedLink | null {
  const trimmed = sanitizeShareInput(text);
  if (trimmed.length === 0) {
    return null;
  }
  if (trimmed.toLowerCase().startsWith('magnet:?')) {
    return createParsedLink('magnet', 'magnet', trimmed);
  }

  let raw = '';
  const urlMatch = RE_URL.exec(trimmed);
  if (urlMatch) {
    raw = urlMatch[0];
  }
  if (raw.length === 0) {
    const bareMatch = RE_BARE_URL.exec(trimmed);
    if (bareMatch) {
      raw = 'https://' + bareMatch[0];
    }
  }
  if (raw.length === 0) {
    return null;
  }

  const mdIndex = raw.indexOf('](');
  if (mdIndex > 0) {
    raw = raw.substring(0, mdIndex);
  }
  raw = trimUrlTail(raw);

  let password = firstMatch(RE_PWD_URL, raw);
  if (password.length === 0) {
    password = firstMatch(RE_PWD_TEXT, trimmed);
  }

  const cmd115 = RE_PAN115_CMD.exec(raw);
  if (cmd115 && cmd115.length > 2) {
    return createParsedLink('share', 'pan115', raw, cmd115[1], cmd115[2]);
  }

  for (const check of SHARE_CHECKS) {
    const match = check.re.exec(raw);
    if (!match || match.length < 2) {
      continue;
    }
    let shareId = match[1];
    if (check.trimLeadingOne && shareId.length > 1 && shareId.startsWith('1')) {
      shareId = shareId.substring(1);
    }
    let pwd = password;
    if (pwd.length === 0 && check.fragmentPwd) {
      pwd = firstMatch(RE_PWD_FRAGMENT, raw);
    }
    let initialDir = '';
    if (check.platform === 'baidu') {
      initialDir = extractBaiduShareInitialDir(raw);
    }
    return createParsedLink('share', check.platform, raw, shareId, pwd, initialDir);
  }

  for (const video of VIDEO_CHECKS) {
    if (video.excludeProfile && RE_WEIBO_PROFILE.test(raw)) {
      continue;
    }
    if (video.re.test(raw)) {
      return createParsedLink('video', video.platform, raw);
    }
  }

  if (isGitHubUrl(raw)) {
    return createParsedLink('github', 'github', raw);
  }

  return createParsedLink('direct', 'direct', raw);
}

/**
 * 从一段文本中提取多条候选链接（对应 Android extractMultiLineLinkCandidates）：
 * 优先按行识别（每行能识别为链接的作为候选，去重）；多行不足两条时退回到提取文本中所有 http(s) URL。
 * 只有候选多于 1 条时才返回，否则返回空数组。
 */
export function extractMultiLineLinkCandidates(text: string): string[] {
  const lines = text.split(/\r?\n/)
    .map((line: string) => line.trim())
    .filter((line: string) => line.length > 0);
  if (lines.length > 1) {
    const lineCandidates: string[] = [];
    for (const line of lines) {
      if (detectLink(line) !== null && lineCandidates.indexOf(line) < 0) {
        lineCandidates.push(line);
      }
    }
    if (lineCandidates.length > 1) {
      return lineCandidates;
    }
  }
  const urls: string[] = [];
  const re = /https?:\/\/[^\s]+/g;
  let match: RegExpExecArray | null = re.exec(text);
  while (match !== null) {
    const value = trimUrlTail(match[0]);
    if (value.length > 0 && urls.indexOf(value) < 0) {
      urls.push(value);
    }
    match = re.exec(text);
  }
  return urls.length > 1 ? urls : [];
}
