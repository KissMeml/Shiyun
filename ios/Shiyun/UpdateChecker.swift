import Foundation
import UIKit

struct ShiyunUpdate: Identifiable {
    let id = UUID()
    let version: String
    let pageURL: URL
    let notes: String
}

/// 打开应用时查询 GitHub 最新正式版；发现更高版本时由根视图弹出提示。
enum ShiyunUpdateChecker {
    private static let latestReleaseURL = URL(string: "https://api.github.com/repos/KissMeml/Shiyun/releases/latest")!
    private static let releasePageURL = URL(string: "https://github.com/KissMeml/Shiyun/releases")!

    static func check() async -> ShiyunUpdate? {
        var request = URLRequest(url: latestReleaseURL)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 12
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
        request.setValue("Shiyun-iOS/\(build)", forHTTPHeaderField: "User-Agent")

        let candidates = [
            latestReleaseURL,
            URL(string: "https://cdn.gh-proxy.org/https://api.github.com/repos/KissMeml/Shiyun/releases/latest"),
        ].compactMap { $0 }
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
        guard let release = object else { return nil }

        let tag = release["tag_name"] as? String ?? ""
        let current = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
        guard isNewer(tag, than: current) else { return nil }

        let page = (release["html_url"] as? String).flatMap(URL.init(string:)) ?? releasePageURL
        let rawNotes = (release["body"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let notes = rawNotes.count > 600 ? String(rawNotes.prefix(600)) + "…" : rawNotes
        return ShiyunUpdate(
            version: tag.trimmingCharacters(in: CharacterSet(charactersIn: "vV")),
            pageURL: page,
            notes: notes
        )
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
}
