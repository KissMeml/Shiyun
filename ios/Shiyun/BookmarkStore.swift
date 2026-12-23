import Foundation

/// 解析页收藏的链接（对应 Android 的网盘书签）。
/// 保存原始链接、提取码与展示信息，点击即可回填并重新解析。
struct SavedBookmark: Codable, Identifiable, Hashable {
    var id = UUID()
    var text: String
    var password: String
    var title: String
    var platform: String
    var createdAt = Date()
}

final class BookmarkStore: ObservableObject {
    static let shared = BookmarkStore()

    @Published private(set) var items: [SavedBookmark] = []

    private let storageKey = "shiyun_bookmarks_v1"

    init() {
        load()
    }

    func contains(text: String, password: String) -> Bool {
        let targetText = normalize(text)
        let targetPwd = normalize(password)
        guard !targetText.isEmpty else { return false }
        return items.contains { normalize($0.text) == targetText && normalize($0.password) == targetPwd }
    }

    @discardableResult
    func add(text: String, password: String, title: String, platform: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        let pwd = password.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !contains(text: trimmed, password: pwd) else { return false }
        let bookmark = SavedBookmark(
            text: trimmed,
            password: pwd,
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            platform: platform.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        items.insert(bookmark, at: 0)
        save()
        return true
    }

    @discardableResult
    func remove(text: String, password: String) -> Bool {
        let targetText = normalize(text)
        let targetPwd = normalize(password)
        let before = items.count
        items.removeAll { normalize($0.text) == targetText && normalize($0.password) == targetPwd }
        guard items.count != before else { return false }
        save()
        return true
    }

    func remove(id: UUID) {
        items.removeAll { $0.id == id }
        save()
    }

    /// 已收藏则删除，未收藏则新增；返回操作后是否处于已收藏状态。
    @discardableResult
    func toggle(text: String, password: String, title: String, platform: String) -> Bool {
        if remove(text: text, password: password) {
            return false
        }
        add(text: text, password: password, title: title, platform: platform)
        return true
    }

    private func normalize(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let list = try? JSONDecoder().decode([SavedBookmark].self, from: data) else {
            items = []
            return
        }
        items = list
    }

    private func save() {
        if let data = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }
}
