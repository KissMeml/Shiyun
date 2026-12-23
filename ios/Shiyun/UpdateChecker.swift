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

    /// 手动/自动检测共用：区分「有新版本」「已是最新」「网络失败」。
    static func checkDetailed() async -> ShiyunUpdateCheckResult {
        var request = URLRequest(url: latestReleaseURL)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 12
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
        request.setValue("Shiyun-iOS/\(build)", forHTTPHeaderField: "User-Agent")

        let candidates = [latestReleaseURL] + mirroredURLs(for: latestReleaseURL)
        var object: [String: Any]?
        for url in candidates {
            var attempt = request
            attempt.url = url
            guard let (data, response) = try? await URLSession.shared.data(for: attempt),
                  let http = response as? HTTPURLResponse,
                  (200...299).contains(http.statusCode),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let tag = json["tag_name"] as? String,
                  !tag.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                continue
            }
            object = json
            break
        }
        guard let release = object else { return .failed }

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
