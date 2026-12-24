import Foundation
import UIKit

/// 诊断日志：记录下载、解析、登录、诊断等全流程事件，支持应用内实时查看与一键导出。
/// 日志不记录 Cookie、令牌、密码等敏感字段；直链只记录主机名。
enum ShiyunLog {
    private static let queue = DispatchQueue(label: "com.shiyun.app.diagnostics", qos: .utility)
    private static let maxBytes = 4 * 1024 * 1024
    private static let ringCapacity = 5000
    private static var ring: [String] = []
    private static let formatter: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    static var fileURL: URL {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return support
            .appendingPathComponent("Shiyun", isDirectory: true)
            .appendingPathComponent("diagnostics.log")
    }

    private static var diagnosticsDirectory: URL {
        fileURL.deletingLastPathComponent()
    }

    static func debug(_ category: String, _ message: String) { append(level: "D", category: category, message: message) }
    static func info(_ category: String, _ message: String) { append(level: "I", category: category, message: message) }
    static func warn(_ category: String, _ message: String) { append(level: "W", category: category, message: message) }
    static func error(_ category: String, _ message: String) { append(level: "E", category: category, message: message) }

    /// 兼容旧调用：按 INFO 级别记录。
    static func write(_ message: String) {
        append(level: "I", category: "app", message: message)
    }

    private static func append(level: String, category: String, message: String) {
        let line = "\(formatter.string(from: Date())) [\(level)] [\(category)] \(message)\n"
        guard let data = line.data(using: .utf8) else { return }
        queue.async {
            ring.append(line)
            if ring.count > ringCapacity {
                ring.removeFirst(ring.count - ringCapacity)
            }
            let url = fileURL
            let fm = FileManager.default
            try? fm.createDirectory(
                at: url.deletingLastPathComponent(),
                withIntermediateDirectories: true,
                attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication]
            )
            if !fm.fileExists(atPath: url.path) {
                fm.createFile(
                    atPath: url.path,
                    contents: data,
                    attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication]
                )
                return
            }
            do {
                let handle = try FileHandle(forWritingTo: url)
                defer { try? handle.close() }
                try handle.seekToEnd()
                try handle.write(contentsOf: data)
                if try handle.offset() > UInt64(maxBytes) {
                    try? handle.close()
                    let existing = (try? Data(contentsOf: url)) ?? Data()
                    let keep = Data(existing.suffix(maxBytes * 3 / 4))
                    try? keep.write(to: url, options: .atomic)
                }
            } catch {
                // 日志写入失败不影响主流程。
            }
        }
    }

    static func describe(_ error: Error) -> String {
        let ns = error as NSError
        return "\(ns.domain)#\(ns.code): \(ns.localizedDescription)"
    }

    /// 读取全部落盘日志（按时间顺序）。用于应用内日志页和导出。
    static func readAll() -> String {
        queue.sync {
            let saved = (try? String(contentsOf: fileURL, encoding: .utf8)) ?? ""
            if !saved.isEmpty { return saved }
            return ring.joined()
        }
    }

    static func clear() {
        queue.sync {
            ring.removeAll()
            try? Data().write(to: fileURL, options: .atomic)
        }
    }

    @discardableResult
    static func exportURL() -> URL {
        queue.sync {
            let merged = readAllLocked()
            let dir = diagnosticsDirectory
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let stamp = exportFormatter.string(from: Date())
            let url = dir.appendingPathComponent("shiyun_log_\(stamp).txt")
            let header = exportHeader()
            try? (header + merged).write(to: url, atomically: true, encoding: .utf8)
            return url
        }
    }

    private static func readAllLocked() -> String {
        let saved = (try? String(contentsOf: fileURL, encoding: .utf8)) ?? ""
        return saved.isEmpty ? ring.joined() : saved
    }

    private static let exportFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyyMMdd-HHmmss"
        return f
    }()

    private static func exportHeader() -> String {
        let short = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
        let device = UIDevice.current
        let settings = UserDefaults.standard
        let threads = settings.integer(forKey: ProviderConcurrencySettings.globalThreadsKey)
        let safeCap = ProviderConcurrencySettings.safeCapEnabled()
        let overrides = ProviderConcurrencySettings.overrides()
        let storageFree = (try? FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory())[.systemFreeSize] as? Int64) ?? 0
        return """
        拾云 Shiyun iOS 全部日志
        导出时间：\(formatter.string(from: Date()))
        应用版本：\(short) (\(build))
        系统：\(device.systemName) \(device.systemVersion) · \(device.model)
        下载线程设置：global=\(threads == 0 ? "自动" : "\(threads)") safeCap=\(safeCap) overrides=\(overrides)
        最大同时任务：\(DownloadSettings.maxActiveTasks) 限速：\(DownloadSettings.speedLimitKBps) KB/s 重试：\(DownloadSettings.retryCount) 慢启动：\(DownloadSettings.slowStart)
        可用存储：\(formatBytes(storageFree))
        ----------------------------------------
        """
    }

    static func logLaunch() {
        let short = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
        let device = UIDevice.current
        info("app", "launch version=\(short) build=\(build) os=\(device.systemName) \(device.systemVersion) model=\(device.model)")
    }
}
