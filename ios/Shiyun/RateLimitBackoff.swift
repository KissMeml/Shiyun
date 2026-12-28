import Foundation

/// 按网盘来源持久化的限流退让档位（与 Android `RateLimitBackoffStore`、Windows `rate_limit_backoff.go` 对齐）。
/// 进程重启后重新提交/恢复同一来源的任务仍按退让后的低并发起步，成功下载后清除。
enum RateLimitBackoffStore {
    static let maxFailures = 5
    static let ttl: TimeInterval = 30 * 60

    private static let failuresPrefix = "ios_rl_failures_"
    private static let updatedPrefix = "ios_rl_updated_"

    static func failures(sourceKey: String) -> Int {
        let key = normalize(sourceKey)
        guard !key.isEmpty else { return 0 }
        let failures = UserDefaults.standard.integer(forKey: failuresPrefix + key)
        guard failures > 0 else { return 0 }
        let updatedAt = UserDefaults.standard.double(forKey: updatedPrefix + key)
        if updatedAt <= 0 || Date().timeIntervalSince1970 - updatedAt > ttl {
            clear(sourceKey: key)
            return 0
        }
        return min(failures, maxFailures)
    }

    @discardableResult
    static func recordFailure(sourceKey: String) -> Int {
        let key = normalize(sourceKey)
        guard !key.isEmpty else { return 0 }
        let failures = min(max(failures(sourceKey: key) + 1, 1), maxFailures)
        UserDefaults.standard.set(failures, forKey: failuresPrefix + key)
        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: updatedPrefix + key)
        return failures
    }

    static func clear(sourceKey: String) {
        let key = normalize(sourceKey)
        guard !key.isEmpty else { return }
        UserDefaults.standard.removeObject(forKey: failuresPrefix + key)
        UserDefaults.standard.removeObject(forKey: updatedPrefix + key)
    }

    private static func normalize(_ raw: String) -> String {
        raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}
