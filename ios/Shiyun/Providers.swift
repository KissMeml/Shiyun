import Foundation

struct Provider: Identifiable, Hashable {
    enum Kind: String { case drive, video, github }

    let key: String
    let zh: String
    let en: String
    let hintZh: String
    let hintEn: String
    let kind: Kind

    var id: String { key }
    var displayName: String { L10n.isEnglish ? en : zh }
    var hint: String { L10n.isEnglish ? hintEn : hintZh }
}

enum Providers {
    static let all: [Provider] = [
        Provider(key: "quark", zh: "夸克网盘", en: "Quark Drive",
                 hintZh: "可网页登录自动提取；也可从 pan.quark.cn 复制完整 Cookie（需 __pus / __puus）",
                 hintEn: "Use Web Login, or copy the full Cookie header from pan.quark.cn", kind: .drive),
        Provider(key: "uc", zh: "UC 网盘", en: "UC Drive",
                 hintZh: "可网页登录自动提取；也可从 drive.uc.cn 复制完整 Cookie（需 __pus / __puus）",
                 hintEn: "Use Web Login, or copy the full Cookie header from drive.uc.cn", kind: .drive),
        Provider(key: "xunlei", zh: "迅雷云盘", en: "Xunlei Drive",
                 hintZh: "可网页登录自动提取 Token；也支持账号密码 / 短信验证码登录，或粘贴 pan.xunlei.com 凭据 JSON 或 access_token",
                 hintEn: "Use Web Login to extract the token automatically, password / SMS sign-in, or paste pan.xunlei.com credential JSON or access_token", kind: .drive),
        Provider(key: "baidu", zh: "百度网盘（不推荐）", en: "Baidu Netdisk (not recommended)",
                 hintZh: "可网页登录自动提取；风控较严，建议并发不超过 4",
                 hintEn: "Use Web Login for auto-detect; risk control is strict, keep concurrency low", kind: .drive),
        Provider(key: "pan123", zh: "123 云盘", en: "123 Cloud",
                 hintZh: "可网页登录、账号密码直登，或粘贴 authorization Token",
                 hintEn: "Use Web Login, password sign-in, or paste an authorization Token", kind: .drive),
        Provider(key: "c139", zh: "139 网盘（移动云盘）", en: "139 Cloud",
                 hintZh: "可网页登录自动提取；也可从 yun.139.com 复制完整 Cookie",
                 hintEn: "Use Web Login, or copy the logged-in Cookie from yun.139.com", kind: .drive),
        Provider(key: "pan115", zh: "115 网盘", en: "115 Drive",
                 hintZh: "可网页登录自动提取；也可从 115.com 复制含 UID / CID / SEID 的 Cookie",
                 hintEn: "Use Web Login, or copy a Cookie with UID / CID / SEID from 115.com", kind: .drive),
        Provider(key: "aliyun", zh: "阿里云盘", en: "Alibaba Cloud Drive",
                 hintZh: "可网页登录自动提取；也可粘贴 alipan.com 的 refresh_token 或 Token JSON",
                 hintEn: "Use Web Login, or paste refresh_token or Token JSON from alipan.com", kind: .drive),
        Provider(key: "tianyi", zh: "天翼云盘", en: "Tianyi Cloud",
                 hintZh: "可网页登录自动提取；也可从 cloud.189.cn 复制完整 Cookie",
                 hintEn: "Use Web Login, or copy the logged-in Cookie from cloud.189.cn", kind: .drive),
        Provider(key: "weiyun", zh: "腾讯微云", en: "Tencent Weiyun",
                 hintZh: "可网页登录自动提取；也可从 weiyun.com 复制含 wyctoken / skey 的 Cookie",
                 hintEn: "Use Web Login, or copy a Cookie with wyctoken / skey from weiyun.com", kind: .drive),
        Provider(key: "wopan", zh: "联通沃盘", en: "China Unicom WoPan",
                 hintZh: "可网页登录自动提取；也可粘贴含 accessToken / refreshToken 的凭据",
                 hintEn: "Use Web Login, or paste credentials containing accessToken / refreshToken", kind: .drive),
        Provider(key: "ctfile", zh: "城通网盘", en: "CTFile",
                 hintZh: "可网页登录自动提取；也可从 my.ctfile.com 复制完整 Cookie",
                 hintEn: "Use Web Login, or copy the logged-in Cookie from my.ctfile.com", kind: .drive),
        Provider(key: "guangya", zh: "光鸭网盘", en: "GuangYa Drive",
                 hintZh: "账号密码直登或粘贴 AccessToken",
                 hintEn: "Use password login or paste an AccessToken", kind: .drive),
        Provider(key: "feijipan", zh: "小飞机网盘", en: "FeijiPan",
                 hintZh: "账号密码直登或粘贴 Token JSON",
                 hintEn: "Use password login or paste Token JSON", kind: .drive),
        Provider(key: "pikpak", zh: "PikPak", en: "PikPak",
                 hintZh: "可网页登录自动提取；也可粘贴 credentials JSON 或 access_token",
                 hintEn: "Use Web Login, or paste credentials JSON or access_token", kind: .drive),
        Provider(key: "lanzou", zh: "蓝奏云", en: "Lanzou Cloud",
                 hintZh: "支持账号密码登录；也可粘贴含 phpdisk_info 的 Cookie（公开分享通常免登录）",
                 hintEn: "Use password sign-in, or paste a Cookie with phpdisk_info (public shares usually need no login)", kind: .drive),
        Provider(key: "ilanzou", zh: "蓝奏云优享版", en: "Lanzou Premium",
                 hintZh: "账号密码直登或粘贴 appToken",
                 hintEn: "Use password login or paste appToken", kind: .drive),
        Provider(key: "bilibili", zh: "哔哩哔哩", en: "Bilibili",
                 hintZh: "复制含 SESSDATA 的 Cookie 以解析高清视频",
                 hintEn: "Copy a Cookie with SESSDATA for higher-quality video", kind: .video),
        Provider(key: "xhs", zh: "小红书", en: "Xiaohongshu",
                 hintZh: "复制含 web_session 的 Cookie",
                 hintEn: "Copy a Cookie with web_session", kind: .video),
        Provider(key: "weibo", zh: "微博视频", en: "Weibo Video",
                 hintZh: "可选：复制登录 Cookie 以解析较高清晰度",
                 hintEn: "Optional: copy a logged-in Cookie for higher quality", kind: .video),
        Provider(key: "pixiv", zh: "Pixiv", en: "Pixiv",
                 hintZh: "复制含 PHPSESSID 的 Cookie 以解析全量作品",
                 hintEn: "Copy a Cookie with PHPSESSID to resolve all works", kind: .video),
        Provider(key: "kuaishou", zh: "快手", en: "Kuaishou",
                 hintZh: "可选：复制登录 Cookie 以解析视频",
                 hintEn: "Optional: copy a logged-in Cookie to resolve video", kind: .video),
        Provider(key: "douyin", zh: "抖音", en: "Douyin",
                 hintZh: "可选：复制登录 Cookie 以解析视频",
                 hintEn: "Optional: copy a logged-in Cookie to resolve video", kind: .video),
        Provider(key: "acfun", zh: "AcFun", en: "AcFun",
                 hintZh: "可选：复制登录 Cookie 以解析视频",
                 hintEn: "Optional: copy a logged-in Cookie to resolve video", kind: .video),
        Provider(key: "github", zh: "GitHub", en: "GitHub",
                 hintZh: "可选：填 Personal Access Token 提升 API 限额",
                 hintEn: "Optional: Personal Access Token to raise API rate limits", kind: .github),
    ]

    static func name(for key: String) -> String {
        all.first { $0.key == key }?.displayName ?? key
    }
}
