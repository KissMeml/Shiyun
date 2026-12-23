import Foundation

/// 网页登录配置：登录页地址、Cookie 域、保留字段，以及需要从 localStorage 读取 Token 的脚本。
struct WebLoginSite {
    let loginURL: URL
    let cookieHosts: [String]
    let keepCookieKeys: Set<String>?
    let tokenScript: String?
    let tokenOnly: Bool
    let userAgent: String?
    /// 页面加载后注入的布局/缩放修复脚本（可选）。
    var injectedScript: String? = nil
}

enum LoginConfig {
    /// 与 Go 桥 LoginWithPassword / LoginXunleiPassword 对齐的账号密码直登平台。
    static let passwordPlatforms: Set<String> = ["feijipan", "ilanzou", "guangya", "pan123", "lanzou", "xunlei"]

    private static let quarkUserAgent =
        "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.0.0 Safari/537.36 QuarkPC/6.0.8.649"
    private static let ucUserAgent =
        "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"
    private static let chrome124 =
        "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36"
    private static let chrome127 =
        "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/127.0.0.0 Safari/537.36"
    private static let chrome131 =
        "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"
    private static let xunleiMobileUserAgent =
        "Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1"

    private static let pan115KeepKeys: Set<String> = [
        "UID", "CID", "SEID", "KID", "PHPSESSID", "GST", "USERSESSIONID",
    ]

    private static let c139KeepKeys: Set<String> = [
        "Os_SSo_Sid", "RMKEY", "UserData", "Login_UserNumber",
        "_139_index_isLoginType", "UUIDToken", "JSESSIONID",
        "areaCode8011", "provCode8011",
        "authorization", "auth_token", "token", "ud_id",
        "ORCHES-I-ACCOUNT-SIMPLIFY", "ORCHES-I-ACCOUNT-ENCRYPT", "nation_code",
        "account", "userNumber", "mobile",
        "platform", "cutover_status", "isUserDomainError", "a_k", "skey", "WT_FPC",
        "hecaiyun_stay_url", "hecaiyun_stay_time",
        "hecaiyundata2021jssdkcross", "sajssdk_2015_cross_new_user",
    ]

    private static let pan123TokenScript =
        "(function(){try{return localStorage.getItem('authorToken')||'';}catch(e){return '';}})()"

    private static let aliyunTokenScript =
        "(function(){try{return localStorage.getItem('token')||'';}catch(e){return '';}})()"

    private static let pikpakTokenScript = #"""
(function(){try{var cid='YUMx5nI8ZU8Ap8pm';var storages=[window.localStorage,window.sessionStorage];function getAny(k){for(var s=0;s<storages.length;s++){var st=storages[s];if(!st)continue;var v=st.getItem(k);if(v)return v;}return '';}var sub=(getAny('current_sub')||'').trim();var device=(getAny('deviceid')||getAny('_deviceid')||'').trim();if(device.length>32)device=device.slice(-32);var cap='';var rawCap=getAny('captcha_'+cid);if(rawCap){try{var co=JSON.parse(rawCap);if(co&&co.captcha_token&&(!co.expires_at||co.expires_at>Date.now()+30000))cap=co.captcha_token;}catch(e){}}var cand=null;if(sub){var r1=getAny('credentials_'+cid+'@'+sub);if(r1){try{cand=JSON.parse(r1);}catch(e){}}}if(!cand){var r2=getAny('credentials_'+cid);if(r2){try{cand=JSON.parse(r2);}catch(e){}}}if(!cand){for(var s=0;s<storages.length&&!cand;s++){var st=storages[s];if(!st)continue;for(var i=0;i<st.length;i++){var k=st.key(i)||'';var v=st.getItem(k)||'';if(k.indexOf('credentials')===0&&(v.indexOf('access_token')>=0||v.indexOf('refresh_token')>=0)){try{cand=JSON.parse(v);break;}catch(e){}}}}}if(!cand){for(var s2=0;s2<storages.length&&!cand;s2++){var st2=storages[s2];if(!st2)continue;for(var j=0;j<st2.length;j++){var v2=st2.getItem(st2.key(j))||'';if(v2.indexOf('access_token')>=0&&v2.indexOf('refresh_token')>=0){try{cand=JSON.parse(v2);break;}catch(e){}}}}}if(cand){if(device&&!cand.device_id)cand.device_id=device;if(cap&&!cand.captcha_token)cand.captcha_token=cap;if(!cand.client_id)cand.client_id=cid;if(sub&&!cand.sub)cand.sub=sub;return JSON.stringify(cand);}var direct=getAny('token')||getAny('access_token')||'';return direct.length>20?direct:'';}catch(e){return '';}})()
"""#

    /// 迅雷网页版会把登录凭据存在 localStorage/sessionStorage 的 credentials 或 token 键中；
    /// 统一扫描并拼成 Go 侧 parseXunleiCred 可识别的 JSON（access_token / refresh_token / sub / device_id）。
    private static let xunleiTokenScript = #"""
(function(){try{
  var cid='Xqp0kJBXWhwaTpB6';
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
    var direct=(localStorage.getItem('access_token')||localStorage.getItem('accessToken')||localStorage.getItem('token')||'').replace(/^Bearer\s+/i,'').trim();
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
}catch(e){return '';}})()
"""#

    /// 迅雷网页登录：移动版页面允许双指缩放（官方 viewport 写死 user-scalable=no）。
    /// 登录入口走移动版 `/login`，避免桌面版在手机宽度下只显示宣传轮播、登录框被挤出屏幕。
    static let xunleiPageScript = #"""
(function(){try{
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
}catch(e){}})()
"""#

    /// 小红书登录页固定 440px 宽容器且禁止缩放，手机宽度下确认按钮会被裁掉；按桌面宽度渲染并允许缩放。
    private static let xhsPageScript = #"""
(function(){try{
  var m=document.querySelector('meta[name="viewport"]');
  if(!m){m=document.createElement('meta');m.setAttribute('name','viewport');(document.head||document.documentElement).appendChild(m);}
  m.setAttribute('content','width=1280, initial-scale=0.30, minimum-scale=0.20, maximum-scale=5.0, user-scalable=yes');
}catch(e){}})()
"""#

    private static let wopanTokenScript = #"""
(function(){try{var out={};var ak=['accessToken','access_token','psToken','ps_token','wo_token','token','Authorization'];var rk=['refreshToken','refresh_token'];var st=[window.localStorage,window.sessionStorage];for(var s=0;s<st.length;s++){var m=st[s];if(!m)continue;for(var i=0;i<ak.length&&!out.accessToken;i++){var v=(m.getItem(ak[i])||'').replace(/^Bearer\s+/i,'').trim();if(v.length>=16&&v.indexOf(' ')<0)out.accessToken=v;}for(var j=0;j<rk.length&&!out.refreshToken;j++){var r=(m.getItem(rk[j])||'').trim();if(r.length>=16&&r.indexOf(' ')<0)out.refreshToken=r;}}if(out.accessToken||out.refreshToken){out.clientId='1001000035';return JSON.stringify(out);}return '';}catch(e){return '';}})()
"""#

    static func supportsPassword(_ platform: String) -> Bool {
        passwordPlatforms.contains(platform)
    }

    private static func url(_ raw: String) -> URL {
        if let parsed = URL(string: raw) { return parsed }
        preconditionFailure("Invalid login URL: \(raw)")
    }

    static func webSite(for platform: String) -> WebLoginSite? {
        switch platform {
        case "quark":
            return WebLoginSite(
                loginURL: url("https://pan.quark.cn/?fr=pc&platform=pc"),
                cookieHosts: ["pan.quark.cn"],
                keepCookieKeys: nil,
                tokenScript: nil,
                tokenOnly: false,
                userAgent: quarkUserAgent
            )
        case "uc":
            return WebLoginSite(
                loginURL: url("https://drive.uc.cn/"),
                cookieHosts: ["drive.uc.cn"],
                keepCookieKeys: nil,
                tokenScript: nil,
                tokenOnly: false,
                userAgent: ucUserAgent
            )
        case "baidu":
            return WebLoginSite(
                loginURL: url("https://pan.baidu.com/"),
                cookieHosts: ["pan.baidu.com"],
                keepCookieKeys: nil,
                tokenScript: nil,
                tokenOnly: false,
                userAgent: chrome124
            )
        case "c139":
            return WebLoginSite(
                loginURL: url("https://yun.139.com/m/#/login"),
                cookieHosts: ["mail.10086.cn", "yun.139.com"],
                keepCookieKeys: c139KeepKeys,
                tokenScript: nil,
                tokenOnly: false,
                userAgent: nil
            )
        case "pan115":
            return WebLoginSite(
                loginURL: url("https://115.com/"),
                cookieHosts: ["115.com", "webapi.115.com"],
                keepCookieKeys: pan115KeepKeys,
                tokenScript: nil,
                tokenOnly: false,
                userAgent: chrome127
            )
        case "pan123":
            return WebLoginSite(
                loginURL: url("https://yun.123pan.cn/"),
                cookieHosts: [],
                keepCookieKeys: nil,
                tokenScript: pan123TokenScript,
                tokenOnly: true,
                userAgent: chrome127
            )
        case "aliyun":
            return WebLoginSite(
                loginURL: url("https://www.alipan.com/drive"),
                cookieHosts: ["alipan.com", "aliyundrive.com"],
                keepCookieKeys: nil,
                tokenScript: aliyunTokenScript,
                tokenOnly: false,
                userAgent: chrome131
            )
        case "tianyi":
            return WebLoginSite(
                loginURL: url("https://cloud.189.cn/web/login.html"),
                cookieHosts: ["cloud.189.cn", "189.cn", "dlife.cn"],
                keepCookieKeys: nil,
                tokenScript: nil,
                tokenOnly: false,
                userAgent: chrome131
            )
        case "weiyun":
            return WebLoginSite(
                loginURL: url("https://www.weiyun.com/disk"),
                cookieHosts: ["weiyun.com", "qq.com", "open.weixin.qq.com"],
                keepCookieKeys: nil,
                tokenScript: nil,
                tokenOnly: false,
                userAgent: nil
            )
        case "wopan":
            return WebLoginSite(
                loginURL: url("https://panservice.mail.wo.cn/h5/wocloud_ai/login"),
                cookieHosts: ["pan.wo.cn", "panservice.mail.wo.cn", "mail.wo.cn", "wo.cn"],
                keepCookieKeys: nil,
                tokenScript: wopanTokenScript,
                tokenOnly: false,
                userAgent: chrome131
            )
        case "ctfile":
            return WebLoginSite(
                loginURL: url("https://my.ctfile.com/login"),
                cookieHosts: ["ctfile.com", "ctfile.net", "ctfile.cc", "ctfile.cn", "545c.com", "400gb.com", "pipipan.com"],
                keepCookieKeys: nil,
                tokenScript: nil,
                tokenOnly: false,
                userAgent: nil
            )
        case "xunlei":
            return WebLoginSite(
                loginURL: url("https://pan.xunlei.com/"),
                cookieHosts: ["pan.xunlei.com", "xunlei.com"],
                keepCookieKeys: nil,
                tokenScript: xunleiTokenScript,
                tokenOnly: true,
                userAgent: xunleiMobileUserAgent,
                injectedScript: xunleiPageScript
            )
        case "pikpak":
            return WebLoginSite(
                loginURL: url("https://mypikpak.com/drive/all"),
                cookieHosts: ["mypikpak.com", "mypikpak.net", "pikpak.com"],
                keepCookieKeys: nil,
                tokenScript: pikpakTokenScript,
                tokenOnly: false,
                userAgent: chrome131
            )
        case "bilibili":
            return WebLoginSite(
                loginURL: url("https://passport.bilibili.com/login"),
                cookieHosts: ["bilibili.com"],
                keepCookieKeys: nil,
                tokenScript: nil,
                tokenOnly: false,
                userAgent: chrome131
            )
        case "xhs":
            return WebLoginSite(
                loginURL: url("https://www.xiaohongshu.com/login"),
                cookieHosts: ["xiaohongshu.com"],
                keepCookieKeys: nil,
                tokenScript: nil,
                tokenOnly: false,
                userAgent: chrome131,
                injectedScript: xhsPageScript
            )
        default:
            return nil
        }
    }

    /// 把 WKWebView Cookie 仓库里的 Cookie 按域合并成请求头（与安卓 CookieManager.getCookie(domain) 等价）。
    static func buildCookieHeader(cookies: [HTTPCookie], hosts: [String], keepKeys: Set<String>?) -> String {
        guard !hosts.isEmpty else { return "" }
        let now = Date()
        var seen = Set<String>()
        var pairs: [(String, String)] = []
        for host in hosts {
            let h = host.lowercased()
            for cookie in cookies {
                if let expires = cookie.expiresDate, expires < now { continue }
                let rawDomain = cookie.domain.lowercased()
                let domain = rawDomain.hasPrefix(".") ? String(rawDomain.dropFirst()) : rawDomain
                let matched = domain == h || domain.hasSuffix("." + h) || h.hasSuffix("." + domain)
                guard matched else { continue }
                let name = cookie.name
                let value = cookie.value
                guard !name.isEmpty, !value.isEmpty else { continue }
                if let keys = keepKeys, !keys.contains(name) { continue }
                guard !seen.contains(name) else { continue }
                seen.insert(name)
                pairs.append((name, value))
            }
        }
        return pairs.map { "\($0.0)=\($0.1)" }.joined(separator: "; ")
    }

    /// 廉价预检：挡掉登录前的游客/中间态凭证，避免自动检测高频打验证接口。
    /// 判据与 Go 侧 HasPlausibleLoginCookies 对齐（最终仍由 VerifyLoginCookie 做真实校验）。
    static func isPlausible(platform: String, credential: String) -> Bool {
        let trimmed = credential.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        let entries = cookieEntries(trimmed)
        func has(_ name: String, _ minLength: Int = 1) -> Bool {
            let target = name.lowercased()
            return entries.contains { $0.0 == target && $0.1.count >= minLength }
        }
        switch platform {
        case "quark", "uc":
            return has("__pus", 8) && has("__puus", 8)
        case "baidu":
            return has("BDUSS", 16)
        case "pan115":
            return has("UID", 4) && has("CID", 8) && has("SEID", 8)
        case "c139":
            if has("authorization", 12) { return true }
            if has("Os_SSo_Sid", 8) && has("RMKEY", 4) { return true }
            return has("auth_token", 8) &&
                (has("ORCHES-I-ACCOUNT-ENCRYPT", 6) || has("Login_UserNumber", 6))
        case "pan123", "xunlei":
            let token = trimmed.hasPrefix("Bearer ")
                ? String(trimmed.dropFirst("Bearer ".count)).trimmingCharacters(in: .whitespaces)
                : trimmed
            if token.hasPrefix("{") {
                let extracted = jsonString(token, keys: ["access_token", "accessToken", "token", "refresh_token", "refreshToken"])
                return extracted.count > 20
            }
            if token.contains(";") || token.contains("=") { return false }
            return token.split(separator: ".").count == 3 && token.count > 40
        case "aliyun", "pikpak":
            if trimmed.hasPrefix("{") {
                let extracted = jsonString(trimmed, keys: ["access_token", "accessToken", "token", "refresh_token", "refreshToken"])
                return extracted.count >= 24
            }
            return trimmed.count >= 24 && !trimmed.contains("=")
        case "tianyi":
            return has("COOKIE_LOGIN_USER", 10) || has("LOGIN_USER", 10) || has("SESSIONID", 10) ||
                has("SKEY", 8) || has("SSON", 10)
        case "weiyun":
            return has("wyctoken", 6) || has("weiyun_qq_openid", 6) || has("weiyun_wx_openid", 6) ||
                (has("openid", 6) && has("access_token", 8)) ||
                (has("p_skey", 8) && (has("uin", 4) || has("p_uin", 4))) ||
                (has("skey", 6) && (has("uin", 4) || has("p_uin", 4)))
        case "wopan":
            if trimmed.hasPrefix("{") {
                let extracted = jsonString(trimmed, keys: ["accessToken", "access_token", "psToken", "wo_token", "token"])
                if extracted.count >= 12 { return true }
            }
            return has("accesstoken", 12) || has("pstoken", 12) || has("wo_token", 12) ||
                has("token", 12) || has("sid", 12) || has("userid", 12) || has("jsessionid", 12)
        case "ctfile":
            return has("ctfile_session", 12) || has("pubcookie", 12) || has("phpdisk_info", 12) || has("ct_session", 12)
        case "lanzou":
            return has("phpdisk_info", 16)
        case "ilanzou", "feijipan", "guangya":
            if trimmed.hasPrefix("{") { return trimmed.count >= 20 }
            return trimmed.count >= 20 && !trimmed.contains(";") && !trimmed.contains(" ")
        default:
            return trimmed.count >= 8
        }
    }

    private static func cookieEntries(_ raw: String) -> [(String, String)] {
        var out: [(String, String)] = []
        for part in raw.split(separator: ";") {
            let kv = String(part).trimmingCharacters(in: .whitespacesAndNewlines)
            guard let eq = kv.firstIndex(of: "=") else { continue }
            let key = String(kv[..<eq]).trimmingCharacters(in: .whitespacesAndNewlines)
            let value = String(kv[kv.index(after: eq)...]).trimmingCharacters(in: .whitespacesAndNewlines)
            if !key.isEmpty {
                out.append((key.lowercased(), value))
            }
        }
        return out
    }

    private static func jsonString(_ raw: String, keys: [String]) -> String {
        guard let data = raw.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data, options: []),
              let map = object as? [String: Any] else {
            return ""
        }
        for key in keys {
            if let value = map[key] as? String {
                let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty { return trimmed }
            }
        }
        return ""
    }
}
