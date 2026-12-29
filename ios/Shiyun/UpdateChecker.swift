import Foundation
import UIKit

enum ShiyunUpdateCheckResult {
    case update(ShiyunUpdate)
    case upToDate
    case failed
}

struct ShiyunUpdate: Identifiable {
    let id = UUID()
    let version: String
    let pageURL: URL
    let notes: String
    let ipaURL: URL?
    let mirrorIPAURL: URL?
}

/// 打开应用时查询 GitHub 最新正式版；发现更高版本时由根视图弹出提示。
enum ShiyunUpdateChecker {
    private static let latestReleaseURL = URL(string: "https://api.github.com/repos/KissMeml/Shiyun/releases/latest")!
    private static let releasePageURL = URL(string: "https://github.com/KissMeml/Shiyun/releases")!

    /// 默认 GitHub 下载镜像候选（国内直连 GitHub 慢/失败时的兜底通道）
    static let mirrorPrefixes = [
        "https://cdn.gh-proxy.org/",
        "https://gh-proxy.com/",
        "https://ghproxy.net/",
    ]

    /// 把 GitHub 链接转换成镜像候选列表
    static func mirroredURLs(for url: URL) -> [URL] {
        let raw = url.absoluteString
        return mirrorPrefixes.compactMap { URL(string: $0 + raw) }
    }

    static func check() async -> ShiyunUpdate? {
        if case .update(let update) = await checkDetailed() {
            return update
        }
        return nil
    }

    private static let cacheBodyKey = "shiyun_update_gh_body"
    private static let cacheEtagKey = "shiyun_update_gh_etag"
    private static let cacheTimeKey = "shiyun_update_gh_time"
    private static let rateLimitedUntilKey = "shiyun_update_gh_limited_until"
    private static let cacheTTL: TimeInterval = 15 * 60

    private static func githubToken() -> String? {
        let raw = KeychainStore().load()["github"]?.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let raw, !raw.isEmpty else { return nil }
        if raw.lowercased().hasPrefix("bearer ") {
            return String(raw.dropFirst(7)).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return raw
    }

    private static func parseObject(_ text: String) -> [String: Any]? {
        guard let data = text.data(using: .utf8) else { return nil }
        return (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
    }

    private static func makeReleaseRequest(url: URL, token: String?, etag: String?, useConditional: Bool) -> URLRequest {
        var request = URLRequest(url: url)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 12
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
        request.setValue("Shiyun-iOS/\(build)", forHTTPHeaderField: "User-Agent")
        if useConditional {
            if let token { request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
            if let etag, !etag.isEmpty { request.setValue(etag, forHTTPHeaderField: "If-None-Match") }
        } else if let token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        return request
    }

    /// 手动/自动检测共用：区分「有新版本」「已是最新」「网络失败」。
    static func checkDetailed() async -> ShiyunUpdateCheckResult {
        guard let release = await fetchLatestReleaseObject() else { return .failed }

        let tag = release["tag_name"] as? String ?? ""
        let current = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
        guard isNewer(tag, than: current) else { return .upToDate }

        let page = (release["html_url"] as? String).flatMap(URL.init(string:)) ?? releasePageURL
        let rawNotes = (release["body"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let notes = rawNotes.count > 600 ? String(rawNotes.prefix(600)) + "…" : rawNotes
        var ipaURL: URL?
        if let assets = release["assets"] as? [[String: Any]] {
            for asset in assets {
                let name = asset["name"] as? String ?? ""
                let urlString = asset["browser_download_url"] as? String ?? ""
                if name.hasSuffix("-iOS-unsigned.ipa"), let url = URL(string: urlString) {
                    ipaURL = url
                    break
                }
            }
        }
        let mirrorIPA = ipaURL.flatMap { mirroredURLs(for: $0).first }
        return .update(ShiyunUpdate(
            version: tag.trimmingCharacters(in: CharacterSet(charactersIn: "vV")),
            pageURL: page,
            notes: notes,
            ipaURL: ipaURL,
            mirrorIPAURL: mirrorIPA
        ))
    }

    /// GitHub API 优先走 ETag 条件请求（304 不消耗 60 次/小时匿名配额）+ 15 分钟本地缓存 + 限流冷却；
    /// 失效时再回退第三方镜像（镜像请求不携带 Token，避免泄露凭据）。
    private static func fetchLatestReleaseObject() async -> [String: Any]? {
        let defaults = UserDefaults.standard
        let now = Date().timeIntervalSince1970
        let cachedBody = defaults.string(forKey: cacheBodyKey)
        let cachedEtag = defaults.string(forKey: cacheEtagKey)
        let fetchedAt = defaults.double(forKey: cacheTimeKey)
        if let cachedBody, now - fetchedAt < cacheTTL, let json = parseObject(cachedBody) {
            return json
        }
        let token = githubToken()
        let rateLimitedUntil = defaults.double(forKey: rateLimitedUntilKey)
        let skipApi = token == nil && now < rateLimitedUntil
        if !skipApi {
            let apiRequest = makeReleaseRequest(url: latestReleaseURL, token: token, etag: cachedEtag, useConditional: true)
            if let result = try? await URLSession.shared.data(for: apiRequest),
               let http = result.1 as? HTTPURLResponse {
                let data = result.0
                if http.statusCode == 304, let cachedBody, let json = parseObject(cachedBody) {
                    defaults.set(now, forKey: cacheTimeKey)
                    return json
                }
                let rateLimited = (http.statusCode == 403 && http.value(forHTTPHeaderField: "X-RateLimit-Remaining") == "0") || http.statusCode == 429
                if rateLimited {
                    var until = now + 5 * 60
                    if let resetText = http.value(forHTTPHeaderField: "X-RateLimit-Reset"),
                       let reset = TimeInterval(resetText.trimmingCharacters(in: .whitespacesAndNewlines)),
                       reset > now {
                        until = min(reset, now + 10 * 60)
                    }
                    defaults.set(until, forKey: rateLimitedUntilKey)
                    if let cachedBody, let json = parseObject(cachedBody) { return json }
                } else if (200...299).contains(http.statusCode),
                          let text = String(data: data, encoding: .utf8),
                          let json = parseObject(text) {
                    defaults.set(text, forKey: cacheBodyKey)
                    defaults.set(http.value(forHTTPHeaderField: "ETag") ?? cachedEtag ?? "", forKey: cacheEtagKey)
                    defaults.set(now, forKey: cacheTimeKey)
                    defaults.set(0, forKey: rateLimitedUntilKey)
                    return json
                }
            }
        }
        for mirror in mirroredURLs(for: latestReleaseURL) {
            let request = makeReleaseRequest(url: mirror, token: nil, etag: nil, useConditional: false)
            guard let result = try? await URLSession.shared.data(for: request),
                  let http = result.1 as? HTTPURLResponse,
                  (200...299).contains(http.statusCode),
                  let json = (try? JSONSerialization.jsonObject(with: result.0)) as? [String: Any],
                  let tag = json["tag_name"] as? String,
                  !tag.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                continue
            }
            return json
        }
        return nil
    }

    static func isNewer(_ candidate: String, than current: String) -> Bool {
        let a = parse(candidate)
        let b = parse(current)
        let count = max(a.count, b.count)
        for i in 0..<count {
            let x = i < a.count ? a[i] : 0
            let y = i < b.count ? b[i] : 0
            if x != y { return x > y }
        }
        return false
    }

    private static func parse(_ raw: String) -> [Int] {
        let trimmed = raw.trimmingCharacters(in: CharacterSet(charactersIn: "vV \t\r\n"))
        return trimmed.split(separator: ".").map { part in
            let digits = part.prefix { $0.isNumber }
            return Int(digits) ?? 0
        }
    }

    @MainActor
    static func open(_ url: URL) {
        UIApplication.shared.open(url)
    }

    /// 优先使用镜像 IPA 下载链接（国内可用性更好），没有 IPA 资产时回退 GitHub Release 页面。
    @MainActor
    static func openPreferred(_ update: ShiyunUpdate) {
        if let mirror = update.mirrorIPAURL {
            UIApplication.shared.open(mirror)
        } else if let ipa = update.ipaURL {
            UIApplication.shared.open(ipa)
        } else {
            UIApplication.shared.open(update.pageURL)
        }
    }
}
