import Foundation
import Security

/// Stores cloud-drive cookies/tokens in the iOS Keychain instead of UserDefaults.
final class KeychainStore {
    private let service = "com.shiyun.app.accounts"
    private let account = "cookies"

    func load() -> [String: String] {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess,
              let data = item as? Data,
              let map = try? JSONDecoder().decode([String: String].self, from: data) else {
            return [:]
        }
        return map
    }

    func save(_ map: [String: String]) {
        guard let data = try? JSONEncoder().encode(map) else { return }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        // 只更新数据字段；旧系统/iCloud 钥匙串不保证允许单独改 accessibility 属性。
        let attrs: [String: Any] = [kSecValueData as String: data]
        let status = SecItemUpdate(query as CFDictionary, attrs as CFDictionary)
        if status == errSecSuccess { return }
        // 更新失败（旧系统常见 errSecParam / 数据迁移残留 / 重复项）：先删旧项再新增，保证一定能保存。
        SecItemDelete(query as CFDictionary)
        var add = query
        add[kSecValueData as String] = data
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        let addStatus = SecItemAdd(add as CFDictionary, nil)
        if addStatus != errSecSuccess {
            // 再兜底一次更宽松的可见性属性（极老系统钥匙串策略差异）
            var fallback = query
            fallback[kSecValueData as String] = data
            SecItemAdd(fallback as CFDictionary, nil)
        }
    }
}
