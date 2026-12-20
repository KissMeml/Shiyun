import Foundation
import ShiyunCore

enum CoreError: LocalizedError {
    case invalidResponse
    case message(String)

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return L10n.t("解析核心返回了无法识别的数据", "The resolver returned an invalid response")
        case .message(let value):
            return value
        }
    }
}

/// Thin Swift wrapper around the Go resolver framework built by gomobile.
/// Every method is synchronous; callers run it off the main thread.
final class CoreClient {
    private let core = ShiyunCoreCore()
    private let decoder = JSONDecoder()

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

    func resolve(text: String, manualPwd: String, cookies: [String: String]) throws -> ResolvePayload {
        do {
            let raw = try core.resolve(text, manualPwd: manualPwd, cookiesJSON: cookiesJSON(cookies))
            return try decode(ResolvePayload.self, from: raw)
        } catch let error as CoreError {
            throw error
        } catch {
            throw CoreError.message(error.localizedDescription)
        }
    }

    func listShareDir(item: ResolvedItem, cookies: [String: String]) throws -> [ResolvedItem] {
        do {
            let raw = try core.listShareDir(try encodeItem(item), cookiesJSON: cookiesJSON(cookies))
            return try decode(ItemsPayload.self, from: raw).items
        } catch let error as CoreError {
            throw error
        } catch {
            throw CoreError.message(error.localizedDescription)
        }
    }

    func resolveDownloadLink(item: ResolvedItem, cookies: [String: String]) throws -> LinkPayload {
        do {
            let raw = try core.resolveDownloadLink(try encodeItem(item), cookiesJSON: cookiesJSON(cookies))
            return try decode(LinkPayload.self, from: raw)
        } catch let error as CoreError {
            throw error
        } catch {
            throw CoreError.message(error.localizedDescription)
        }
    }

    func verifyCookie(platform: String, cookie: String) throws -> VerifyPayload {
        do {
            let raw = try core.verifyLoginCookie(platform, cookie: cookie)
            return try decode(VerifyPayload.self, from: raw)
        } catch let error as CoreError {
            throw error
        } catch {
            throw CoreError.message(error.localizedDescription)
        }
    }
}
