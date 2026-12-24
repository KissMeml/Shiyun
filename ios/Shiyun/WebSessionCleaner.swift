import Foundation
import WebKit

/// 清理某平台在 WKWebView 里残留的登录状态（Cookie / localStorage / sessionStorage 等）。
/// 用于退出登录和重新打开网页登录前，避免网页自动恢复上一个账号。
@MainActor
enum WebSessionCleaner {
    static func hosts(for site: WebLoginSite) -> [String] {
        var result = site.cookieHosts
        if let host = site.loginURL.host, !host.isEmpty {
            result.append(host)
        }
        return Array(Set(result.map { $0.lowercased() }))
    }

    static func clear(for site: WebLoginSite) async {
        await clear(hosts: hosts(for: site))
    }

    static func clear(hosts: [String]) async {
        let targets = hosts.map(normalize)
        guard !targets.isEmpty else { return }
        // 旧系统（如 iOS 15）在尚未创建过 WKWebView 时直接 fetchDataRecords
        // 可能触发 WebKit allDataStores 断言崩溃；先在主线程初始化默认数据存储。
        let warmup = WKWebView(frame: .zero)
        defer { _ = warmup }
        let store = WKWebsiteDataStore.default()
        let types = WKWebsiteDataStore.allWebsiteDataTypes()
        ShiyunLog.info("web", "clear session hosts=\(targets.sorted().joined(separator: ","))")

        let records: [WKWebsiteDataRecord] = await withCheckedContinuation { continuation in
            store.fetchDataRecords(ofTypes: types) { dataRecords in
                continuation.resume(returning: dataRecords)
            }
        }
        let matchedRecords = records.filter { record in
            targets.contains { matches(record.displayName, $0) }
        }
        if !matchedRecords.isEmpty {
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                store.removeData(ofTypes: types, for: matchedRecords) {
                    continuation.resume()
                }
            }
        }

        let cookies: [HTTPCookie] = await withCheckedContinuation { continuation in
            store.httpCookieStore.getAllCookies { allCookies in
                continuation.resume(returning: allCookies)
            }
        }
        for cookie in cookies where targets.contains(where: { matches(cookie.domain, $0) }) {
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                store.httpCookieStore.delete(cookie) {
                    continuation.resume()
                }
            }
        }
    }

    private static func normalize(_ domain: String) -> String {
        domain.trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "."))
            .lowercased()
    }

    /// 域名互为父子都算命中（例如 pan.quark.cn 与 quark.cn、.xunlei.com 与 xunlei.com）。
    private static func matches(_ rawDomain: String, _ target: String) -> Bool {
        let domain = normalize(rawDomain)
        guard !domain.isEmpty, !target.isEmpty else { return false }
        return domain == target || domain.hasSuffix("." + target) || target.hasSuffix("." + domain)
    }
}
