import Foundation

enum AppLanguage: String, CaseIterable, Identifiable {
    case system
    case zh
    case en

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: return L10n.t("跟随系统", "System")
        case .zh: return "简体中文"
        case .en: return "English"
        }
    }
}

enum L10n {
    static var override: AppLanguage = .system

    static var isEnglish: Bool {
        switch override {
        case .zh:
            return false
        case .en:
            return true
        case .system:
            let first = Locale.preferredLanguages.first ?? "en"
            return !first.lowercased().hasPrefix("zh")
        }
    }

    static func t(_ zh: String, _ en: String) -> String {
        isEnglish ? en : zh
    }
}
