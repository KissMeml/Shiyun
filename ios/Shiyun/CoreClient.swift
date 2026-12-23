import Foundation
import ShiyunCore

enum CoreError: LocalizedError {
    case invalidResponse
    case unavailable
    case message(String)

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return L10n.t("解析核心返回了无法识别的数据", "The resolver returned an invalid response")
        case .unavailable:
            return L10n.t("解析核心初始化失败", "The resolver could not be initialized")
        case .message(let value):
            return value
        }
    }
}

/// Thin Swift wrapper around the Go resolver framework built by gomobile.
/// Generated Objective-C methods are synchronous and take an NSError pointer.
final class CoreClient {
    private let core: ShiyunCoreCore
    private let decoder = JSONDecoder()

    init?() {
        guard let instance = ShiyunCoreCore() else { return nil }
        core = instance
    }

    private func cookiesJSON(_ cookies: [String: String]) -> String {
        let filtered = cookies.filter { !$0.value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        guard let data = try? JSONSerialization.data(withJSONObject: filtered),
              let text = String(data: data, encoding: .utf8) else {
            return "{}"
        }
        return text
    }

    private func decode<T: Decodable>(_ type: T.Type, from raw: String) throws -> T {
        guard let data = raw.data(using: .utf8) else { throw CoreError.invalidResponse }
        return try decoder.decode(type, from: data)
    }

    private func encodeItem(_ item: ResolvedItem) throws -> String {
        let data = try JSONEncoder().encode(item)
        guard let text = String(data: data, encoding: .utf8) else { throw CoreError.invalidResponse }
        return text
    }

    private func unwrap(_ raw: String, _ error: NSError?) throws -> String {
        if let error {
            throw CoreError.message(error.localizedDescription)
        }
        return raw
    }

    func resolve(text: String, manualPwd: String, cookies: [String: String]) throws -> ResolvePayload {
        var err: NSError?
        let raw = core.resolve(text, manualPwd: manualPwd, cookiesJSON: cookiesJSON(cookies), error: &err)
        let payload = try decode(ResolvePayload.self, from: try unwrap(raw, err))
        return payload
    }

    func listShareDir(item: ResolvedItem, cookies: [String: String]) throws -> [ResolvedItem] {
        var err: NSError?
        let itemJSON = try encodeItem(item)
        let raw = core.listShareDir(itemJSON, cookiesJSON: cookiesJSON(cookies), error: &err)
        let valid = try unwrap(raw, err)
        return try decode(ItemsPayload.self, from: valid).items
    }

    func resolveDownloadLink(item: ResolvedItem, cookies: [String: String]) throws -> LinkPayload {
        var err: NSError?
        let itemJSON = try encodeItem(item)
        let raw = core.resolveDownloadLink(itemJSON, cookiesJSON: cookiesJSON(cookies), error: &err)
        return try decode(LinkPayload.self, from: try unwrap(raw, err))
    }

    func listDriveDir(platform: String, cookie: String, parentID: String, keyword: String) throws -> [ResolvedItem] {
        var err: NSError?
        let raw = core.listDriveDir(platform, cookie: cookie, parentID: parentID, keyword: keyword, error: &err)
        let valid = try unwrap(raw, err)
        return try decode(ItemsPayload.self, from: valid).items
    }

    func verifyCookie(platform: String, cookie: String) throws -> VerifyPayload {
        var err: NSError?
        let raw = core.verifyLoginCookie(platform, cookie: cookie, error: &err)
        return try decode(VerifyPayload.self, from: try unwrap(raw, err))
    }

    func loginWithPassword(platform: String, username: String, password: String) throws -> LoginPayload {
        var err: NSError?
        let raw = core.login(withPassword: platform, username: username, password: password, error: &err)
        return try decode(LoginPayload.self, from: try unwrap(raw, err))
    }

    func loginXunleiPassword(username: String, password: String) throws -> XunleiLoginPayload {
        var err: NSError?
        let raw = core.loginXunleiPassword(username, password: password, error: &err)
        return try decode(XunleiLoginPayload.self, from: try unwrap(raw, err))
    }

    func sendSmsCode(platform: String, phone: String) throws -> SmsSendPayload {
        var err: NSError?
        let raw = core.sendSmsCode(platform, phone: phone, error: &err)
        return try decode(SmsSendPayload.self, from: try unwrap(raw, err))
    }

    func loginWithSms(platform: String, code: String) throws -> LoginPayload {
        var err: NSError?
        let raw = core.login(withSms: platform, code: code, error: &err)
        return try decode(LoginPayload.self, from: try unwrap(raw, err))
    }

    func saveShareToDrive(item: ResolvedItem, platform: String, cookies: [String: String], targetDirID: String) throws {
        var err: NSError?
        _ = try unwrap(core.saveShare(
            toDrive: try encodeItem(item),
            cookiesJSON: cookiesJSON(cookies),
            platform: platform,
            targetDirID: targetDirID,
            error: &err
        ), err)
    }
}
