/**
 * 网页登录配置：登录页地址、Cookie 域名、保留字段与需要从 localStorage 读取 Token 的脚本。
 * 参考 iOS LoginConfig 与 Android 各 *LoginScreen 的登录入口整理。
 */
export interface WebLoginSite {
  platform: string;
  loginUrl: string;
  cookieHosts: string[];
  keepKeys: string[];
  tokenScript: string;
  tokenOnly: boolean;
  /** 桌面/移动 UA；空字符串表示沿用 ArkWeb 默认 UA。各平台与 iOS LoginConfig / Android WebView 对齐。 */
  userAgent: string;
  /** 页面加载完成后注入的布局/缩放修复脚本；无则为空字符串。 */
  injectedScript: string;
}

const CHROME_UA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36';
const QUARK_UA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.0.0 Safari/537.36 QuarkPC/6.0.8.649';
const UC_UA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36';
const CHROME_124 = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36';
const CHROME_127 = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/127.0.0.0 Safari/537.36';
const XUNLEI_MOBILE_UA = 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1';

// 迅雷移动版页面写死 user-scalable=no，这里放开缩放并在必要时自动点开登录入口
const XUNLEI_PAGE_SCRIPT = `(function(){try{
  var m=document.querySelector('meta[name="viewport"]');
  if(!m){m=document.createElement('meta');m.setAttribute('name','viewport');(document.head||document.documentElement).appendChild(m);}
  m.setAttribute('content','width=device-width, initial-scale=1.0, minimum-scale=0.5, maximum-scale=5.0, user-scalable=yes, viewport-fit=cover');
  if(location.hostname==='pan.xunlei.com'){
    var tries=0;
    var timer=setInterval(function(){
      if(location.hostname!=='pan.xunlei.com'){clearInterval(timer);return;}
      var a=document.querySelector('.pan-mb__guide-login a');
      if(a){a.click();clearInterval(timer);return;}
      var nodes=document.querySelectorAll('a,button');
      for(var i=0;i<nodes.length;i++){
        var t=(nodes[i].innerText||nodes[i].textContent||'').trim();
        if(t==='登录查看我的云盘'){nodes[i].click();clearInterval(timer);return;}
      }
      if(++tries>30)clearInterval(timer);
    },400);
  }
}catch(e){}})()`;

// 小红书登录页固定 440px 宽容器且禁止缩放，按桌面宽度渲染并允许缩放
const XHS_PAGE_SCRIPT = `(function(){try{
  var m=document.querySelector('meta[name="viewport"]');
  if(!m){m=document.createElement('meta');m.setAttribute('name','viewport');(document.head||document.documentElement).appendChild(m);}
  m.setAttribute('content','width=1280, initial-scale=0.30, minimum-scale=0.20, maximum-scale=5.0, user-scalable=yes');
}catch(e){}})()`;

const PAN115_KEEP: string[] = [
  'UID', 'CID', 'SEID', 'KID', 'PHPSESSID', 'GST', 'USERSESSIONID'
];

const C139_KEEP: string[] = [
  'Os_SSo_Sid', 'RMKEY', 'UserData', 'Login_UserNumber',
  '_139_index_isLoginType', 'UUIDToken', 'JSESSIONID',
  'areaCode8011', 'provCode8011',
  'authorization', 'auth_token', 'token', 'ud_id',
  'ORCHES-I-ACCOUNT-SIMPLIFY', 'ORCHES-I-ACCOUNT-ENCRYPT', 'nation_code',
  'account', 'userNumber', 'mobile',
  'platform', 'cutover_status', 'isUserDomainError', 'a_k', 'skey', 'WT_FPC',
  'hecaiyun_stay_url', 'hecaiyun_stay_time',
  'hecaiyundata2021jssdkcross', 'sajssdk_2015_cross_new_user'
];

const PAN123_TOKEN_SCRIPT = `(function(){try{return localStorage.getItem('authorToken')||'';}catch(e){return '';}})()`;
const ALIYUN_TOKEN_SCRIPT = `(function(){try{return localStorage.getItem('token')||'';}catch(e){return '';}})()`;

const WOPAN_TOKEN_SCRIPT = `(function(){try{var out={};var ak=['accessToken','access_token','psToken','ps_token','wo_token','token','Authorization'];var rk=['refreshToken','refresh_token'];var st=[window.localStorage,window.sessionStorage];for(var s=0;s<st.length;s++){var m=st[s];if(!m)continue;for(var i=0;i<ak.length&&!out.accessToken;i++){var v=(m.getItem(ak[i])||'').replace(/^Bearer\\s+/i,'').trim();if(v.length>=16&&v.indexOf(' ')<0)out.accessToken=v;}for(var j=0;j<rk.length&&!out.refreshToken;j++){var r=(m.getItem(rk[j])||'').trim();if(r.length>=16&&r.indexOf(' ')<0)out.refreshToken=r;}}if(out.accessToken||out.refreshToken){out.clientId='1001000035';return JSON.stringify(out);}return '';}catch(e){return '';}})()`;

const XUNLEI_TOKEN_SCRIPT = `(function(){try{var cid='Xqp0kJBXWhwaTpB6';
var storages=[window.localStorage,window.sessionStorage];
function findCred(o,d){
if(!o||typeof o!=='object'||d>5)return null;
var at=o.access_token||o.accessToken;
if(typeof at==='string'&&at.length>=20)return o;
for(var k in o){if(Object.prototype.hasOwnProperty.call(o,k)){var r=findCred(o[k],d+1);if(r)return r;}}
return null;
}
function parseVal(v){
if(!v)return null;var s=String(v).trim();
if(s.charAt(0)!=='{'&&s.charAt(0)!=='"')return null;
try{var o=JSON.parse(s);if(typeof o==='string')o=JSON.parse(o);return findCred(o,0);}catch(e){return null;}
}
var found=null;
for(var si=0;si<storages.length&&!found;si++){
var st=storages[si];if(!st)continue;
for(var i=0;i<st.length;i++){
var v=st.getItem(st.key(i)||'')||'';
if(v.indexOf('access_token')<0&&v.indexOf('accessToken')<0)continue;
var c=parseVal(v);if(c){found=c;break;}
}
}
if(!found){
var direct=(localStorage.getItem('access_token')||localStorage.getItem('accessToken')||localStorage.getItem('token')||'').replace(/^Bearer\\s+/i,'').trim();
if(direct.length>=24)return JSON.stringify({access_token:direct,client_id:cid});
return '';
}
var out={access_token:found.access_token||found.accessToken};
var rt=found.refresh_token||found.refreshToken;if(rt)out.refresh_token=rt;
var sub=found.sub||found.user_id||found.userId||localStorage.getItem('current_sub')||'';
if(sub)out.sub=String(sub);
var dev=found.device_id||found.deviceId||localStorage.getItem('deviceid')||'';
if(dev){dev=String(dev);var dot=dev.indexOf('.');if(dot>=0&&dev.length>32){dev=dev.split('.')[1].slice(0,32);}out.device_id=dev;}
out.client_id=cid;
return JSON.stringify(out);
}catch(e){return '';}})()`;

const PIKPAK_TOKEN_SCRIPT = `(function(){try{var cid='YUMx5nI8ZU8Ap8pm';var storages=[window.localStorage,window.sessionStorage];function getAny(k){for(var s=0;s<storages.length;s++){var st=storages[s];if(!st)continue;var v=st.getItem(k);if(v)return v;}return '';}var sub=(getAny('current_sub')||'').trim();var device=(getAny('deviceid')||getAny('_deviceid')||'').trim();if(device.length>32)device=device.slice(-32);var cap='';var rawCap=getAny('captcha_'+cid);if(rawCap){try{var co=JSON.parse(rawCap);if(co&&co.captcha_token&&(!co.expires_at||co.expires_at>Date.now()+30000))cap=co.captcha_token;}catch(e){}}var cand=null;if(sub){var r1=getAny('credentials_'+cid+'@'+sub);if(r1){try{cand=JSON.parse(r1);}catch(e){}}}if(!cand){var r2=getAny('credentials_'+cid);if(r2){try{cand=JSON.parse(r2);}catch(e){}}}if(!cand){for(var s=0;s<storages.length&&!cand;s++){var st=storages[s];if(!st)continue;for(var i=0;i<st.length;i++){var k=st.key(i)||'';var v=st.getItem(k)||'';if(k.indexOf('credentials')===0&&(v.indexOf('access_token')>=0||v.indexOf('refresh_token')>=0)){try{cand=JSON.parse(v);break;}catch(e){}}}}}if(!cand){for(var s2=0;s2<storages.length&&!cand;s2++){var st2=storages[s2];if(!st2)continue;for(var j=0;j<st2.length;j++){var v2=st2.getItem(st2.key(j))||'';if(v2.indexOf('access_token')>=0&&v2.indexOf('refresh_token')>=0){try{cand=JSON.parse(v2);break;}catch(e){}}}}}if(cand){if(device&&!cand.device_id)cand.device_id=device;if(cap&&!cand.captcha_token)cand.captcha_token=cap;if(!cand.client_id)cand.client_id=cid;if(sub&&!cand.sub)cand.sub=sub;return JSON.stringify(cand);}var direct=getAny('token')||getAny('access_token')||'';return direct.length>20?direct:'';}catch(e){return '';}})()`;

export function webLoginSite(platform: string): WebLoginSite | undefined {
  switch (platform) {
    case 'quark':
      return {
        platform: 'quark', loginUrl: 'https://pan.quark.cn/?fr=pc&platform=pc',
        cookieHosts: ['pan.quark.cn'], keepKeys: [], tokenScript: '', tokenOnly: false,
        userAgent: QUARK_UA, injectedScript: ''
      };
    case 'uc':
      return {
        platform: 'uc', loginUrl: 'https://drive.uc.cn/',
        cookieHosts: ['drive.uc.cn'], keepKeys: [], tokenScript: '', tokenOnly: false,
        userAgent: UC_UA, injectedScript: ''
      };
    case 'baidu':
      return {
        platform: 'baidu', loginUrl: 'https://pan.baidu.com/',
        cookieHosts: ['pan.baidu.com'], keepKeys: [], tokenScript: '', tokenOnly: false,
        userAgent: CHROME_124, injectedScript: ''
      };
    case 'c139':
      return {
        platform: 'c139', loginUrl: 'https://yun.139.com/m/#/login',
        cookieHosts: ['mail.10086.cn', 'yun.139.com'], keepKeys: C139_KEEP, tokenScript: '', tokenOnly: false,
        userAgent: '', injectedScript: ''
      };
    case 'pan115':
      return {
        platform: 'pan115', loginUrl: 'https://115.com/',
        cookieHosts: ['115.com', 'webapi.115.com'], keepKeys: PAN115_KEEP, tokenScript: '', tokenOnly: false,
        userAgent: CHROME_127, injectedScript: ''
      };
    case 'pan123':
      return {
        platform: 'pan123', loginUrl: 'https://yun.123pan.cn/',
        cookieHosts: [], keepKeys: [], tokenScript: PAN123_TOKEN_SCRIPT, tokenOnly: true,
        userAgent: CHROME_127, injectedScript: ''
      };
    case 'aliyun':
      return {
        platform: 'aliyun', loginUrl: 'https://www.alipan.com/drive',
        cookieHosts: ['alipan.com', 'aliyundrive.com'], keepKeys: [], tokenScript: ALIYUN_TOKEN_SCRIPT, tokenOnly: false,
        userAgent: CHROME_UA, injectedScript: ''
      };
    case 'tianyi':
      return {
        platform: 'tianyi', loginUrl: 'https://cloud.189.cn/web/login.html',
        cookieHosts: ['cloud.189.cn', '189.cn', 'dlife.cn'], keepKeys: [], tokenScript: '', tokenOnly: false,
        userAgent: CHROME_UA, injectedScript: ''
      };
    case 'weiyun':
      return {
        platform: 'weiyun', loginUrl: 'https://www.weiyun.com/disk',
        cookieHosts: ['weiyun.com', 'qq.com', 'open.weixin.qq.com'], keepKeys: [], tokenScript: '', tokenOnly: false,
        userAgent: '', injectedScript: ''
      };
    case 'wopan':
      return {
        platform: 'wopan', loginUrl: 'https://panservice.mail.wo.cn/h5/wocloud_ai/login',
        cookieHosts: ['pan.wo.cn', 'panservice.mail.wo.cn', 'mail.wo.cn', 'wo.cn'], keepKeys: [], tokenScript: WOPAN_TOKEN_SCRIPT, tokenOnly: false,
        userAgent: CHROME_UA, injectedScript: ''
      };
    case 'ctfile':
      return {
        platform: 'ctfile', loginUrl: 'https://my.ctfile.com/login',
        cookieHosts: ['ctfile.com', 'ctfile.net', 'ctfile.cc', 'ctfile.cn', '545c.com', '400gb.com', 'pipipan.com'], keepKeys: [], tokenScript: '', tokenOnly: false,
        userAgent: '', injectedScript: ''
      };
    case 'xunlei':
      return {
        platform: 'xunlei', loginUrl: 'https://pan.xunlei.com/',
        cookieHosts: ['pan.xunlei.com', 'xunlei.com'], keepKeys: [], tokenScript: XUNLEI_TOKEN_SCRIPT, tokenOnly: true,
        userAgent: XUNLEI_MOBILE_UA, injectedScript: XUNLEI_PAGE_SCRIPT
      };
    case 'bilibili':
      return {
        platform: 'bilibili', loginUrl: 'https://passport.bilibili.com/login',
        cookieHosts: ['bilibili.com'], keepKeys: [], tokenScript: '', tokenOnly: false,
        userAgent: CHROME_UA, injectedScript: ''
      };
    case 'xhs':
      return {
        platform: 'xhs', loginUrl: 'https://www.xiaohongshu.com/login',
        cookieHosts: ['xiaohongshu.com'], keepKeys: [], tokenScript: '', tokenOnly: false,
        userAgent: CHROME_UA, injectedScript: XHS_PAGE_SCRIPT
      };
    case 'pikpak':
      return {
        platform: 'pikpak', loginUrl: 'https://mypikpak.com/drive/all',
        cookieHosts: ['mypikpak.com', 'mypikpak.net', 'pikpak.com'], keepKeys: [], tokenScript: PIKPAK_TOKEN_SCRIPT, tokenOnly: false,
        userAgent: CHROME_UA, injectedScript: ''
      };
    default:
      return undefined;
  }
}

export function supportsWebLogin(platform: string): boolean {
  return webLoginSite(platform) !== undefined;
}

export function browserUserAgent(): string {
  return CHROME_UA;
}

export function buildCookieHeader(cookieStrings: string[], keepKeys: string[]): string {
  const seen: string[] = [];
  const pairs: string[] = [];
  for (const raw of cookieStrings) {
    const parts = raw.split(';');
    for (const part of parts) {
      const idx = part.indexOf('=');
      if (idx <= 0) {
        continue;
      }
      const name = part.substring(0, idx).trim();
      const value = part.substring(idx + 1).trim();
      if (name.length === 0 || value.length === 0) {
        continue;
      }
      if (keepKeys.length > 0 && keepKeys.indexOf(name) < 0) {
        continue;
      }
      if (seen.indexOf(name) >= 0) {
        continue;
      }
      seen.push(name);
      pairs.push(`${name}=${value}`);
    }
  }
  return pairs.join('; ');
}

export function isPlausibleCredential(platform: string, credential: string): boolean {
  const trimmed = credential.trim();
  if (trimmed.length === 0) {
    return false;
  }
  if (platform === 'pan123' || platform === 'xunlei' || platform === 'aliyun' || platform === 'wopan') {
    if (trimmed.startsWith('{')) {
      return trimmed.length > 24;
    }
    return trimmed.length >= 24;
  }
  const lower = `; ${trimmed.toLowerCase()};`;
  if (platform === 'quark' || platform === 'uc') {
    return lower.indexOf('__pus=') >= 0 && lower.indexOf('__puus=') >= 0;
  }
  if (platform === 'baidu') {
    return lower.indexOf('bduss=') >= 0;
  }
  if (platform === 'pan115') {
    return lower.indexOf('uid=') >= 0 && lower.indexOf('cid=') >= 0;
  }
  if (platform === 'c139') {
    return lower.indexOf('authorization=') >= 0 || lower.indexOf('os_sso_sid=') >= 0 || lower.indexOf('auth_token=') >= 0;
  }
  return true;
}
