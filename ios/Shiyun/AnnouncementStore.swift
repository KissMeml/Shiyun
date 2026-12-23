import Foundation
import SwiftUI

/// 三端统一的官方公告模型：数据来自仓库根目录 announcements.json。
struct ShiyunAnnouncement: Identifiable, Decodable, Equatable {
    let id: String
    let title: String
    let body: String
    let date: String
    let pinned: Bool
    let important: Bool

    private enum CodingKeys: String, CodingKey {
        case id, title, body, date, pinned, important
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let rawTitle = (try c.decodeIfPresent(String.self, forKey: .title) ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !rawTitle.isEmpty else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "empty title"))
        }
        title = rawTitle
        body = try c.decodeIfPresent(String.self, forKey: .body) ?? ""
        date = try c.decodeIfPresent(String.self, forKey: .date) ?? ""
        pinned = try c.decodeIfPresent(Bool.self, forKey: .pinned) ?? false
        important = try c.decodeIfPresent(Bool.self, forKey: .important) ?? false
        let rawID = (try c.decodeIfPresent(String.self, forKey: .id) ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        id = rawID.isEmpty ? Self.stableID(title: title, date: date) : rawID
    }

    /// 缺 id 时使用稳定哈希，保证已读状态在多次启动后仍能对应同一条公告。
    private static func stableID(title: String, date: String) -> String {
        var hash: UInt64 = 1469598103934665603
        for byte in "\(title)|\(date)".utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 1099511628211
        }
        return String(format: "ann-%016llx", hash)
    }
}

private struct AnnouncementsWrapper: Decodable {
    let items: [ShiyunAnnouncement]
}

/// 官方公告拉取与离线缓存：镜像优先 → 直连 raw → 本机缓存兜底。
final class AnnouncementStore: ObservableObject {
    static let shared = AnnouncementStore()

    @Published private(set) var items: [ShiyunAnnouncement] = []
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var source = ""
    @Published private(set) var readIDs: Set<String> = []

    private let defaults = UserDefaults.standard
    private let cacheKey = "ios_announcements_cache_v1"
    private let readKey = "ios_announcements_read_ids_v1"
    private let rawURLString = "https://raw.githubusercontent.com/KissMeml/Shiyun/main/announcements.json"
    private let maxBytes = 512 * 1024

    private init() {
        readIDs = Set(defaults.stringArray(forKey: readKey) ?? [])
    }

    var unreadImportantCount: Int {
        items.filter { $0.important && !readIDs.contains($0.id) }.count
    }

    func isRead(_ id: String) -> Bool {
        readIDs.contains(id)
    }

    @MainActor
    func markRead(_ id: String) {
        guard !readIDs.contains(id) else { return }
        readIDs.insert(id)
        defaults.set(Array(readIDs), forKey: readKey)
    }

    @MainActor
    func loadIfNeeded() async {
        if items.isEmpty && !isLoading {
            await refresh()
        }
    }

    @MainActor
    func refresh() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        var candidates: [URL] = []
        var seen = Set<String>()
        func add(_ raw: String) {
            guard !raw.isEmpty, !seen.contains(raw), let url = URL(string: raw) else { return }
            seen.insert(raw)
            candidates.append(url)
        }
        var prefixes: [String] = []
        if let custom = defaults.string(forKey: "github_mirror_prefix")?.trimmingCharacters(in: .whitespacesAndNewlines),
           !custom.isEmpty {
            prefixes.append(custom)
        }
        prefixes.append(contentsOf: ShiyunUpdateChecker.mirrorPrefixes)
        for prefix in prefixes {
            var p = prefix.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !p.isEmpty else { continue }
            if !p.hasSuffix("/") { p += "/" }
            add(p + rawURLString)
        }
        add(rawURLString)

        var parsedItems: [ShiyunAnnouncement]?
        var parsedSource = ""
        var parsedRaw: Data?
        for url in candidates {
            var request = URLRequest(url: url)
            request.timeoutInterval = 10
            request.setValue("application/json", forHTTPHeaderField: "Accept")
            request.setValue("Shiyun-iOS", forHTTPHeaderField: "User-Agent")
            guard let (data, response) = try? await URLSession.shared.data(for: request),
                  let http = response as? HTTPURLResponse,
                  (200...299).contains(http.statusCode),
                  data.count <= maxBytes,
                  let parsed = Self.parse(data), !parsed.isEmpty else {
                continue
            }
            parsedItems = parsed
            parsedSource = url.absoluteString
            parsedRaw = data
            break
        }

        if let parsedItems, let parsedRaw {
            items = parsedItems
            source = parsedSource
            defaults.set(parsedRaw, forKey: cacheKey)
            return
        }

        if let cached = defaults.data(forKey: cacheKey), let parsed = Self.parse(cached), !parsed.isEmpty {
            items = parsed
            source = L10n.t("本机离线缓存", "Local offline cache")
            errorMessage = nil
            return
        }

        items = []
        source = ""
        errorMessage = L10n.t("公告拉取失败，且暂无本机离线缓存", "Failed to fetch announcements and no local cache is available")
    }

    static func parse(_ data: Data) -> [ShiyunAnnouncement]? {
        guard !data.isEmpty else { return nil }
        let decoder = JSONDecoder()
        var decoded: [ShiyunAnnouncement]?
        let first = data.first { byte in
            byte != 0x20 && byte != 0x09 && byte != 0x0A && byte != 0x0D
        }
        if first == UInt8(ascii: "[") {
            decoded = try? decoder.decode([ShiyunAnnouncement].self, from: data)
        } else if let wrapper = try? decoder.decode(AnnouncementsWrapper.self, from: data) {
            decoded = wrapper.items
        }
        guard let list = decoded else { return nil }
        return list.enumerated().sorted { lhs, rhs in
            if lhs.element.pinned != rhs.element.pinned {
                return lhs.element.pinned
            }
            return lhs.offset < rhs.offset
        }.map(\.element)
    }
}
