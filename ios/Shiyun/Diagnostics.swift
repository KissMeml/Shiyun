import Foundation

/// 轻量本地诊断日志：只记录下载流程状态、目标路径与系统错误码，不记录 Cookie、
/// 登录令牌或完整下载链接。日志通过设置页「导出诊断日志」交给用户分享。
enum ShiyunLog {
    private static let queue = DispatchQueue(label: "com.shiyun.app.diagnostics", qos: .utility)
    private static let maxBytes = 512 * 1024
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

    static func write(_ message: String) {
        let line = "[\(formatter.string(from: Date()))] \(message)\n"
        queue.async {
            guard let data = line.data(using: .utf8) else { return }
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
                    let keep = Data(existing.suffix(maxBytes / 2))
                    try? keep.write(to: url, options: .atomic)
                }
            } catch {
                // 诊断日志写入失败不能影响下载主流程。
            }
        }
    }

    static func describe(_ error: Error) -> String {
        let ns = error as NSError
        return "\(ns.domain)#\(ns.code): \(ns.localizedDescription)"
    }

    @discardableResult
    static func exportURL() -> URL {
        let url = fileURL
        let fm = FileManager.default
        try? fm.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication]
        )
        if !fm.fileExists(atPath: url.path) {
            let short = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
            let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
            let header = "[\(formatter.string(from: Date()))] Shiyun \(short) (\(build)) diagnostics log created\n"
            fm.createFile(atPath: url.path, contents: header.data(using: .utf8))
        }
        return url
    }

    static func logLaunch() {
        let short = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
        write("app launch version=\(short) build=\(build) os=\(ProcessInfo.processInfo.operatingSystemVersionString)")
    }
}
