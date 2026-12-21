import Foundation

struct ParsedLink: Codable, Hashable {
    let kind: String
    let platform: String
    let shareId: String
    let password: String
    let rawUrl: String
    let initialDir: String
}

struct ResolvedItem: Codable, Hashable, Identifiable {
    let rawId: String?
    let name: String?
    let size: Int64?
    let isDir: Bool?
    let url: String?
    let platform: String?
    let path: String?
    let modTime: String?
    let headers: [String: String]?
    let isHls: Bool?
    let quality: String?
    let fidToken: String?
    let shareId: String?
    let shareToken: String?
    let userId: String?
    let parentId: String?
    let coverUrl: String?
    let author: String?
    let summary: String?
    let audioUrl: String?

    enum CodingKeys: String, CodingKey {
        case rawId = "id"
        case name, size, isDir, url, platform, path, modTime, headers, isHls
        case quality, fidToken, shareId, shareToken, userId, parentId
        case coverUrl, author, summary, audioUrl
    }

    var id: String {
        rawId ?? "\(platform ?? "")|\(url ?? name ?? "")"
    }

    var safeName: String {
        let value = (name ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? "download" : value
    }

    var isFolder: Bool { isDir ?? false }
    var byteSize: Int64 { size ?? 0 }
    var provider: String { platform ?? "" }
}

struct ResolvePayload: Codable {
    let parsed: ParsedLink
    let items: [ResolvedItem]
    let note: String
}

struct ItemsPayload: Codable {
    let items: [ResolvedItem]
}

struct LinkPayload: Codable {
    let url: String
    let headers: [String: String]?
}

struct VerifyPayload: Codable {
    let ok: Bool
    let nickname: String
}

struct LoginPayload: Codable {
    let security: String
    let nickname: String
}

struct XunleiLoginPayload: Codable {
    let needSms: Bool?
    let security: String?
    let nickname: String?
    let message: String?
    let reviewUrl: String?
    let deviceId: String?
}

struct SmsSendPayload: Codable {
    let needSms: Bool?
    let message: String?
}
