import Foundation
import AVFoundation
import CommonCrypto

/// iOS 原生 HLS 下载器：解析 m3u8、并发拉取分片、支持 AES-128 解密，并尽量导出为 MP4。
enum HlsDownloader {

    enum HlsError: LocalizedError {
        case invalidPlaylist(String)
        case httpStatus(Int)
        case unsupportedKey(String)

        var errorDescription: String? {
            switch self {
            case .invalidPlaylist(let reason): return L10n.t("HLS 解析失败：\(reason)", "HLS playlist error: \(reason)")
            case .httpStatus(let code): return L10n.t("HLS 请求失败（HTTP \(code)）", "HLS request failed (HTTP \(code))")
            case .unsupportedKey(let method): return L10n.t("暂不支持该 HLS 加密方式：\(method)", "Unsupported HLS encryption: \(method)")
            }
        }
    }

    struct Result {
        let fileURL: URL
        let suggestedName: String
    }

    private struct ByteRange {
        let length: Int
        let offset: Int
    }

    private struct Segment {
        let url: URL
        let duration: Double
        let sequence: Int
        let range: ByteRange?
        let key: Key?
    }

    private struct Key {
        let method: String
        let uri: URL
        let iv: Data?
    }

    private struct MapSegment {
        let url: URL
        let range: ByteRange?
    }

    private struct MediaPlaylist {
        var segments: [Segment] = []
        var map: MapSegment?
        var totalDuration: Double = 0
    }

    private actor KeyCache {
        private var cache: [URL: Data] = [:]

        func data(for url: URL, headers: [String: String], session: URLSession) async throws -> Data {
            if let hit = cache[url] { return hit }
            let data = try await HlsDownloader.fetchData(url: url, headers: headers, range: nil, session: session)
            cache[url] = data
            return data
        }
    }

    private final class DataTaskBox: @unchecked Sendable {
        private let lock = NSLock()
        private var task: URLSessionDataTask?
        private var cancelled = false

        func set(_ task: URLSessionDataTask) {
            lock.lock()
            self.task = task
            let shouldCancel = cancelled
            lock.unlock()
            if shouldCancel { task.cancel() }
        }

        func cancel() {
            lock.lock()
            cancelled = true
            let task = self.task
            lock.unlock()
            task?.cancel()
        }
    }

    static func download(
        playlistURL: URL,
        headers: [String: String],
        workDir: URL,
        preferredName: String,
        onProgress: @escaping (Int64) -> Void
    ) async throws -> Result {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 3600
        config.httpMaximumConnectionsPerHost = 6
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        let session = URLSession(configuration: config)

        let media = try await loadMediaPlaylist(
            url: playlistURL,
            headers: headers,
            session: session,
            depth: 0
        )
        guard !media.segments.isEmpty else {
            throw HlsError.invalidPlaylist(L10n.t("没有可下载的 HLS 分片", "No downloadable HLS segments"))
        }

        let fm = FileManager.default
        try? fm.removeItem(at: workDir)
        try fm.createDirectory(
            at: workDir,
            withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication]
        )
        try Task.checkCancellation()

        // 下载 #EXT-X-MAP 初始化分片（fMP4 HLS 必需）
        var mapFile: URL?
        if let map = media.map {
            let data = try await fetchData(url: map.url, headers: headers, range: map.range, session: session)
            let mapURL = workDir.appendingPathComponent("init.part")
            try data.write(to: mapURL)
            mapFile = mapURL
        }

        let keyCache = KeyCache()
        let concurrency = min(4, media.segments.count)
        var completedBytes: Int64 = 0

        try await withThrowingTaskGroup(of: (Int, Int64).self) { group in
            var nextIndex = 0

            while nextIndex < min(concurrency, media.segments.count) {
                let index = nextIndex
                group.addTask {
                    try await fetchAndStoreSegment(
                        segment: media.segments[index],
                        index: index,
                        headers: headers,
                        workDir: workDir,
                        keyCache: keyCache,
                        session: session
                    )
                }
                nextIndex += 1
            }

            while let (_, bytes) = try await group.next() {
                completedBytes += bytes
                onProgress(completedBytes)
                if nextIndex < media.segments.count {
                    let index = nextIndex
                    group.addTask {
                        try await fetchAndStoreSegment(
                            segment: media.segments[index],
                            index: index,
                            headers: headers,
                            workDir: workDir,
                            keyCache: keyCache,
                            session: session
                        )
                    }
                    nextIndex += 1
                }
            }
        }
        try Task.checkCancellation()
        onProgress(completedBytes)

        let baseName = stripExtension(preferredName)
        if mapFile != nil {
            let output = workDir.appendingPathComponent("output.mp4")
            try merge(parts: [mapFile!] + orderedParts(workDir: workDir, count: media.segments.count), to: output)
            return Result(fileURL: output, suggestedName: baseName + ".mp4")
        }

        let tsOutput = workDir.appendingPathComponent("output.ts")
        try merge(parts: orderedParts(workDir: workDir, count: media.segments.count), to: tsOutput)
        let mp4Output = workDir.appendingPathComponent("output.mp4")
        if await exportTSAsMP4(ts: tsOutput, out: mp4Output) {
            return Result(fileURL: mp4Output, suggestedName: baseName + ".mp4")
        }
        // 个别流无法被 AVAssetExportSession 重封装时，保留原始 MPEG-TS，至少可在播放器中打开。
        return Result(fileURL: tsOutput, suggestedName: baseName + ".ts")
    }

    private static func fetchAndStoreSegment(
        segment: Segment,
        index: Int,
        headers: [String: String],
        workDir: URL,
        keyCache: KeyCache,
        session: URLSession
    ) async throws -> (Int, Int64) {
        try Task.checkCancellation()
        var data = try await fetchData(
            url: segment.url,
            headers: headers,
            range: segment.range,
            session: session
        )
        if let key = segment.key {
            let keyData = try await keyCache.data(for: key.uri, headers: headers, session: session)
            let iv = key.iv ?? defaultIV(sequence: segment.sequence)
            data = try decryptAES128CBC(data: data, key: keyData, iv: iv)
        }
        let partURL = workDir.appendingPathComponent(String(format: "seg-%06d.part", index))
        try data.write(to: partURL, options: .atomic)
        return (index, Int64(data.count))
    }

    // MARK: - 播放列表解析

    private static func loadMediaPlaylist(
        url: URL,
        headers: [String: String],
        session: URLSession,
        depth: Int
    ) async throws -> MediaPlaylist {
        guard depth < 3 else {
            throw HlsError.invalidPlaylist(L10n.t("主播放列表嵌套过深", "Master playlist nested too deeply"))
        }
        let raw = try await fetchData(url: url, headers: headers, range: nil, session: session)
        guard let text = String(data: raw, encoding: .utf8) else {
            throw HlsError.invalidPlaylist(L10n.t("播放列表不是 UTF-8 文本", "Playlist is not UTF-8 text"))
        }
        let lines = text
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map { String($0).trimmingCharacters(in: .whitespaces) }

        // master playlist：挑选带宽最高的子流
        var variants: [(url: URL, bandwidth: Int)] = []
        var scan = 0
        while scan < lines.count {
            if lines[scan].hasPrefix("#EXT-X-STREAM-INF:") {
                let attrs = parseAttributes(String(lines[scan].dropFirst("#EXT-X-STREAM-INF:".count)))
                let bandwidth = Int(attrs["BANDWIDTH"] ?? "0") ?? 0
                var j = scan + 1
                while j < lines.count && (lines[j].isEmpty || lines[j].hasPrefix("#")) {
                    j += 1
                }
                if j < lines.count, let uri = URL(string: lines[j], relativeTo: url)?.absoluteURL {
                    variants.append((uri, bandwidth))
                }
                scan = j
            } else {
                scan += 1
            }
        }
        if !variants.isEmpty, let best = variants.max(by: { $0.bandwidth < $1.bandwidth }) {
            return try await loadMediaPlaylist(url: best.url, headers: headers, session: session, depth: depth + 1)
        }

        var playlist = MediaPlaylist()
        var currentKey: Key?
        var pendingDuration: Double = 0
        var pendingRange: ByteRange?
        var lastRangeEnd = 0
        var sequence = 0

        var i = 0
        while i < lines.count {
            let line = lines[i]
            if line.isEmpty {
                i += 1
                continue
            }
            if line.hasPrefix("#EXT-X-KEY:") {
                let attrs = parseAttributes(String(line.dropFirst("#EXT-X-KEY:".count)))
                let method = (attrs["METHOD"] ?? "NONE").uppercased()
                if method == "NONE" {
                    currentKey = nil
                } else if method == "AES-128" {
                    guard let uriString = attrs["URI"], let uri = URL(string: uriString, relativeTo: url)?.absoluteURL else {
                        throw HlsError.invalidPlaylist(L10n.t("AES-128 缺少密钥地址", "AES-128 key URI is missing"))
                    }
                    currentKey = Key(method: method, uri: uri, iv: parseIV(attrs["IV"]))
                } else {
                    throw HlsError.unsupportedKey(method)
                }
                i += 1
                continue
            }
            if line.hasPrefix("#EXT-X-MAP:") {
                let attrs = parseAttributes(String(line.dropFirst("#EXT-X-MAP:".count)))
                if let uriString = attrs["URI"], let uri = URL(string: uriString, relativeTo: url)?.absoluteURL {
                    let range: ByteRange? = (attrs["BYTERANGE"] ?? attrs["BYTE-RANGE"]).flatMap { raw in
                        parseByteRange(raw).map { ByteRange(length: $0.length, offset: $0.offset) }
                    }
                    playlist.map = MapSegment(url: uri, range: range)
                }
                i += 1
                continue
            }
            if line.hasPrefix("#EXT-X-BYTERANGE:") {
                let parsed = parseByteRange(String(line.dropFirst("#EXT-X-BYTERANGE:".count)))
                if let parsed {
                    let offset: Int
                    if parsed.hasOffset {
                        offset = parsed.offset
                    } else {
                        offset = lastRangeEnd
                    }
                    pendingRange = ByteRange(length: parsed.length, offset: offset)
                    lastRangeEnd = offset + parsed.length
                }
                i += 1
                continue
            }
            if line.hasPrefix("#EXTINF:") {
                let value = String(line.dropFirst("#EXTINF:".count))
                pendingDuration = Double(value.split(separator: ",").first ?? "") ?? 0
                i += 1
                continue
            }
            if line.hasPrefix("#") {
                i += 1
                continue
            }
            guard let segmentURL = URL(string: line, relativeTo: url)?.absoluteURL else {
                i += 1
                continue
            }
            playlist.segments.append(Segment(
                url: segmentURL,
                duration: pendingDuration,
                sequence: sequence,
                range: pendingRange,
                key: currentKey
            ))
            playlist.totalDuration += pendingDuration
            pendingDuration = 0
            pendingRange = nil
            sequence += 1
            i += 1
        }
        return playlist
    }

    private static func parseAttributes(_ source: String) -> [String: String] {
        var parts: [String] = []
        var current = ""
        var inQuotes = false
        for ch in source {
            if ch == "\"" {
                inQuotes.toggle()
            }
            if ch == "," && !inQuotes {
                parts.append(current)
                current = ""
            } else {
                current.append(ch)
            }
        }
        if !current.isEmpty { parts.append(current) }
        var result: [String: String] = [:]
        for pair in parts {
            guard let eq = pair.firstIndex(of: "=") else { continue }
            let key = String(pair[..<eq]).trimmingCharacters(in: .whitespaces).uppercased()
            var value = String(pair[pair.index(after: eq)...]).trimmingCharacters(in: .whitespaces)
            if value.hasPrefix("\""), value.hasSuffix("\""), value.count >= 2 {
                value = String(value.dropFirst().dropLast())
            }
            result[key] = value
        }
        return result
    }

    private static func parseByteRange(_ source: String) -> (length: Int, offset: Int, hasOffset: Bool)? {
        let parts = source.split(separator: "@")
        guard let first = parts.first, let length = Int(first) else { return nil }
        let hasOffset = parts.count > 1
        let offset = parts.count > 1 ? (Int(parts[1]) ?? 0) : 0
        return (length, offset, hasOffset)
    }

    private static func parseIV(_ raw: String?) -> Data? {
        guard var hex = raw?.trimmingCharacters(in: .whitespaces), !hex.isEmpty else { return nil }
        if hex.lowercased().hasPrefix("0x") { hex = String(hex.dropFirst(2)) }
        while hex.count < 32 { hex = "0" + hex }
        guard hex.count == 32 else { return nil }
        var data = Data()
        var idx = hex.startIndex
        while idx < hex.endIndex {
            let next = hex.index(idx, offsetBy: 2)
            guard let byte = UInt8(hex[idx..<next], radix: 16) else { return nil }
            data.append(byte)
            idx = next
        }
        return data
    }

    private static func defaultIV(sequence: Int) -> Data {
        var value = UInt64(sequence)
        var bytes = [UInt8](repeating: 0, count: 16)
        for i in stride(from: 15, through: 8, by: -1) {
            bytes[i] = UInt8(value & 0xff)
            value >>= 8
        }
        return Data(bytes)
    }

    // MARK: - 网络与解密

    private static func fetchData(
        url: URL,
        headers: [String: String],
        range: ByteRange?,
        session: URLSession
    ) async throws -> Data {
        var request = URLRequest(url: url)
        headers.forEach { request.setValue($1, forHTTPHeaderField: $0) }
        if request.value(forHTTPHeaderField: "User-Agent") == nil {
            request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1", forHTTPHeaderField: "User-Agent")
        }
        if let range {
            request.setValue("bytes=\(range.offset)-\(range.offset + range.length - 1)", forHTTPHeaderField: "Range")
        }
        let box = DataTaskBox()
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Data, Error>) in
                let task = session.dataTask(with: request) { data, response, error in
                    if let error {
                        continuation.resume(throwing: error)
                        return
                    }
                    guard let data, let response else {
                        continuation.resume(throwing: HlsError.invalidPlaylist(L10n.t("服务器未返回内容", "Empty response from server")))
                        return
                    }
                    if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                        continuation.resume(throwing: HlsError.httpStatus(http.statusCode))
                        return
                    }
                    continuation.resume(returning: data)
                }
                box.set(task)
                task.resume()
            }
        } onCancel: {
            box.cancel()
        }
    }

    private static func decryptAES128CBC(data: Data, key: Data, iv: Data) throws -> Data {
        let keySize = Int(kCCKeySizeAES128)
        let blockSize = Int(kCCBlockSizeAES128)
        guard key.count >= keySize, iv.count == blockSize else {
            throw HlsError.unsupportedKey("AES-128")
        }
        let keyBytes = Array(key.prefix(keySize))
        let ivBytes = Array(iv.prefix(blockSize))
        var out = Data(count: data.count + blockSize)
        let outCapacity = out.count
        var outLength = 0
        let status = out.withUnsafeMutableBytes { outPtr in
            data.withUnsafeBytes { dataPtr in
                keyBytes.withUnsafeBytes { keyPtr in
                    ivBytes.withUnsafeBytes { ivPtr in
                        CCCrypt(
                            CCOperation(kCCDecrypt),
                            CCAlgorithm(kCCAlgorithmAES),
                            CCOptions(kCCOptionPKCS7Padding),
                            keyPtr.baseAddress,
                            keySize,
                            ivPtr.baseAddress,
                            dataPtr.baseAddress,
                            data.count,
                            outPtr.baseAddress,
                            outCapacity,
                            &outLength
                        )
                    }
                }
            }
        }
        guard status == kCCSuccess else {
            throw HlsError.unsupportedKey("AES-128 decrypt failed")
        }
        out.removeSubrange(outLength..<out.count)
        return out
    }

    // MARK: - 合并与导出

    private static func orderedParts(workDir: URL, count: Int) -> [URL] {
        (0..<count).map { workDir.appendingPathComponent(String(format: "seg-%06d.part", $0)) }
    }

    private static func merge(parts: [URL], to output: URL) throws {
        let fm = FileManager.default
        if fm.fileExists(atPath: output.path) { try fm.removeItem(at: output) }
        guard fm.createFile(atPath: output.path, contents: nil) else {
            throw HlsError.invalidPlaylist(L10n.t("无法创建输出文件", "Unable to create output file"))
        }
        let handle = try FileHandle(forWritingTo: output)
        defer { try? handle.close() }
        for part in parts {
            let input = try FileHandle(forReadingFrom: part)
            defer { try? input.close() }
            while true {
                let chunk = try input.read(upToCount: 256 * 1024) ?? Data()
                if chunk.isEmpty { break }
                try handle.write(contentsOf: chunk)
            }
        }
    }

    private static func exportTSAsMP4(ts: URL, out: URL) async -> Bool {
        let fm = FileManager.default
        try? fm.removeItem(at: out)
        let asset = AVURLAsset(url: ts)
        guard let exporter = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetPassthrough) else {
            return false
        }
        guard exporter.supportedFileTypes.contains(.mp4) else { return false }
        exporter.outputURL = out
        exporter.outputFileType = .mp4
        exporter.shouldOptimizeForNetworkUse = true
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            exporter.exportAsynchronously {
                continuation.resume()
            }
        }
        if exporter.status == .completed, fm.fileExists(atPath: out.path) {
            try? fm.removeItem(at: ts)
            return true
        }
        try? fm.removeItem(at: out)
        return false
    }

    private static func stripExtension(_ name: String) -> String {
        let url = URL(fileURLWithPath: name)
        let base = url.deletingPathExtension().lastPathComponent
        return base.isEmpty ? "HLS" : base
    }
}
