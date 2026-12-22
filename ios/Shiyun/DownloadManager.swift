import Foundation
import UIKit

struct DownloadRecord: Codable, Identifiable {
    enum State: String, Codable {
        case queued, running, paused, completed, failed
    }

    var id = UUID()
    var name: String
    var platform: String
    var directURL: String
    var headers: [String: String]?
    var destinationName: String?
    var state: State = .queued
    var receivedBytes: Int64 = 0
    var totalBytes: Int64 = 0
    var error: String?
    var createdAt = Date()
    var taskIdentifier: Int?
    /// 多连接分片数；旧记录没有该字段时按 1（单连接）处理。
    var segmentCount: Int? = nil
    /// 是否走 HLS 分片下载器；旧记录没有该字段时视为普通直链。
    var isHls: Bool? = nil
    /// 是否已因旧保存错误自动重试过，避免失败记录每次启动都重复下载。
    var autoRetried: Bool? = nil
    /// 当前平滑下载速度（字节/秒）与预计剩余秒数；仅运行中有效。
    var speedBytesPerSecond: Double? = nil
    var etaSeconds: Double? = nil

    var progress: Double {
        guard totalBytes > 0 else { return state == .completed ? 1 : 0 }
        return min(1, max(0, Double(receivedBytes) / Double(totalBytes)))
    }
}

/// URLSession based downloader for the SwiftUI client.
/// The Go resolver supplies direct URLs and required headers; iOS handles the
/// actual transfers with background URLSession support.
/// Large files with known size use multiple background Range tasks in parallel.
final class DownloadManager: NSObject, ObservableObject, URLSessionDownloadDelegate, URLSessionDataDelegate {
    static var backgroundCompletionHandler: (() -> Void)?

    @Published var records: [DownloadRecord] = []

    private let maxSegmentConnections = 16
    private let minSegmentSize: Int64 = 2 * 1024 * 1024

    private struct TaskInfo {
        let id: UUID
        let segment: Int?
    }

    private struct SpeedState {
        var lastTime: CFAbsoluteTime
        var lastBytes: Int64
        var smoothed: Double
    }

    private final class DataTaskState {
        let info: TaskInfo
        let fileURL: URL
        var handle: FileHandle
        var requestedOffset: Int64
        var received: Int64
        var statusCode: Int?
        var fallbackSingle = false
        var failure: String?

        init(info: TaskInfo, fileURL: URL, handle: FileHandle, requestedOffset: Int64, received: Int64) {
            self.info = info
            self.fileURL = fileURL
            self.handle = handle
            self.requestedOffset = requestedOffset
            self.received = received
        }
    }

    private var session: URLSession!
    private var tasks: [Int: URLSessionTask] = [:]
    private var taskInfos: [Int: TaskInfo] = [:]
    private var dataStates: [Int: DataTaskState] = [:]
    private var segmentProgress: [UUID: [Int: Int64]] = [:]
    private var lastProgressPublish: [UUID: CFAbsoluteTime] = [:]
    private var merging: Set<UUID> = []
    private var hlsJobs: [UUID: Task<Void, Never>] = [:]
    private var pendingLegacyRetries: [UUID] = []
    private var autoResumeOnForeground: Set<UUID> = []
    private var speedStates: [UUID: SpeedState] = [:]
    private let fileManager = FileManager.default

    private var configuredSegmentConnections: Int {
        let configured = UserDefaults.standard.integer(forKey: "ios_download_threads")
        if configured <= 0 { return maxSegmentConnections }
        return max(1, min(maxSegmentConnections, configured))
    }

    var downloadsDirectory: URL {
        let documents = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = documents.appendingPathComponent("Downloads", isDirectory: true)
        if !fileManager.fileExists(atPath: dir.path) {
            try? fileManager.createDirectory(
                at: dir,
                withIntermediateDirectories: true,
                attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication]
            )
        }
        return dir
    }

    private var supportDirectory: URL {
        let support = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let dir = support.appendingPathComponent("Shiyun", isDirectory: true)
        if !fileManager.fileExists(atPath: dir.path) {
            try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    private var stateURL: URL {
        supportDirectory.appendingPathComponent("downloads.json")
    }

    private var segmentsRoot: URL {
        supportDirectory.appendingPathComponent("segments", isDirectory: true)
    }

    private func segmentDirectory(for id: UUID) -> URL {
        segmentsRoot.appendingPathComponent(id.uuidString, isDirectory: true)
    }

    private func segmentURL(for id: UUID, index: Int) -> URL {
        segmentDirectory(for: id).appendingPathComponent("seg-\(index).part")
    }

    private func hlsDirectory(for id: UUID) -> URL {
        segmentsRoot.appendingPathComponent("hls-\(id.uuidString)", isDirectory: true)
    }

    override init() {
        super.init()
        load()
        ShiyunLog.logLaunch()
        ShiyunLog.write("downloads loaded count=\(records.count) pendingLegacyRetries=\(pendingLegacyRetries.count)")
        // iOS 15 的后台 URLSession 会把 DownloadTask 临时文件放到
        // /var/mobile/Library/Caches/com.apple.nsurlsessiond/Downloads/...；
        // 部分设备/签名环境下 App 沙盒无法读取该文件，导致下载完成却无法保存。
        // 改用前台会话后临时文件位于 App 自己的 tmp 容器，可正常移动/复制。
        let config = URLSessionConfiguration.default
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        config.urlCache = nil
        // 分片并发 = 每 host 连接上限，否则 URLSession 默认只开 6 条连接，
        // 后面的分片任务只能排队，提速效果被卡住。
        config.httpMaximumConnectionsPerHost = maxSegmentConnections
        config.timeoutIntervalForRequest = 60
        config.timeoutIntervalForResource = 7 * 24 * 3600
        session = URLSession(configuration: config, delegate: self, delegateQueue: OperationQueue.main)
        recoverInterruptedTasks()
        retryLegacyFailures()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appDidEnterBackground),
            name: UIApplication.didEnterBackgroundNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appWillEnterForeground),
            name: UIApplication.willEnterForegroundNotification,
            object: nil
        )
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    func localURL(for record: DownloadRecord) -> URL? {
        let name = record.destinationName ?? record.name
        let url = downloadsDirectory.appendingPathComponent(name)
        return fileManager.fileExists(atPath: url.path) ? url : nil
    }

    @discardableResult
    func enqueue(
        name: String,
        platform: String,
        directURL: String,
        headers: [String: String]?,
        expectedSize: Int64 = 0,
        isHls: Bool = false
    ) -> UUID? {
        guard let url = URL(string: directURL), !directURL.isEmpty else { return nil }
        let safe = uniqueFileName(sanitize(name))
        var record = DownloadRecord(name: safe, platform: platform, directURL: url.absoluteString, headers: headers)
        record.state = .queued
        record.isHls = isHls
        if isHls {
            // HLS 总大小在合并前未知，由下载器按实际完成分片汇报已接收字节。
            record.segmentCount = 1
        } else {
            if expectedSize > 0 {
                record.totalBytes = expectedSize
            }
            if expectedSize >= minSegmentSize * 2 {
                let limit = configuredSegmentConnections
                let suggested = Int(expectedSize / minSegmentSize)
                record.segmentCount = max(2, min(limit, suggested))
            } else {
                record.segmentCount = 1
            }
        }
        records.insert(record, at: 0)
        ShiyunLog.write("enqueue name=\(record.name) platform=\(platform) expectedSize=\(expectedSize) segments=\(record.segmentCount ?? 1) hls=\(isHls)")
        persist()
        startTask(id: record.id)
        return record.id
    }

    func pause(_ id: UUID) {
        guard let index = records.firstIndex(where: { $0.id == id }) else { return }
        autoResumeOnForeground.remove(id)
        if hlsJobs[id] != nil {
            hlsJobs.removeValue(forKey: id)?.cancel()
            records[index].state = .paused
            records[index].speedBytesPerSecond = nil
            records[index].etaSeconds = nil
            speedStates.removeValue(forKey: id)
            persist()
            return
        }
        for task in activeTasks(for: id) {
            task.suspend()
        }
        records[index].state = .paused
        records[index].speedBytesPerSecond = nil
        records[index].etaSeconds = nil
        speedStates.removeValue(forKey: id)
        ShiyunLog.write("pause id=\(id.uuidString) received=\(records[index].receivedBytes)")
        persist()
    }

    func resume(_ id: UUID) {
        guard let index = records.firstIndex(where: { $0.id == id }) else { return }
        if records[index].state == .completed { return }
        autoResumeOnForeground.remove(id)
        let runningTasks = activeTasks(for: id)
        if records[index].state == .paused, !runningTasks.isEmpty {
            for task in runningTasks {
                task.resume()
            }
            records[index].state = .running
            records[index].error = nil
            resetSpeed(for: id, index: index)
            ShiyunLog.write("resume in-place id=\(id.uuidString) received=\(records[index].receivedBytes)")
            persist()
            return
        }
        if records[index].state == .failed || records[index].state == .queued || records[index].state == .paused {
            cancelTasks(for: id, removeSegments: false)
            records[index].state = .queued
            records[index].error = nil
            records[index].taskIdentifier = nil
            if records[index].isHls == true {
                records[index].receivedBytes = 0
                records[index].totalBytes = 0
                try? fileManager.removeItem(at: hlsDirectory(for: id))
            }
            ShiyunLog.write("resume from disk id=\(id.uuidString) received=\(records[index].receivedBytes)")
            persist()
            startTask(id: id)
        }
    }

    func retry(_ id: UUID) {
        guard let index = records.firstIndex(where: { $0.id == id }) else { return }
        autoResumeOnForeground.remove(id)
        let isHls = records[index].isHls == true
        cancelTasks(for: id, removeSegments: isHls)
        records[index].state = .queued
        records[index].error = nil
        records[index].taskIdentifier = nil
        if isHls {
            records[index].receivedBytes = 0
            records[index].totalBytes = 0
        } else {
            // 非 HLS 保留已下载分片，startTask 会按分片文件大小从断点续传。
            let done = currentSegmentProgress(for: records[index]).values.reduce(0, +)
            if records[index].totalBytes > 0 {
                records[index].receivedBytes = min(records[index].totalBytes, done)
            } else if done > 0 {
                records[index].receivedBytes = done
            }
        }
        ShiyunLog.write("retry id=\(id.uuidString) hls=\(isHls) received=\(records[index].receivedBytes)")
        persist()
        startTask(id: id)
    }

    func remove(_ id: UUID) {
        cancelTasks(for: id, removeSegments: true)
        if let index = records.firstIndex(where: { $0.id == id }) {
            records.remove(at: index)
            persist()
        }
    }

    // MARK: - Private

    private func makeRequest(url: URL, headers: [String: String]?) -> URLRequest {
        var request = URLRequest(url: url)
        headers?.forEach { request.setValue($1, forHTTPHeaderField: $0) }
        if request.value(forHTTPHeaderField: "User-Agent") == nil {
            request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1", forHTTPHeaderField: "User-Agent")
        }
        return request
    }

    private func taskDescription(for id: UUID, segment: Int?) -> String {
        if let segment {
            return "\(id.uuidString)|seg:\(segment)"
        }
        return id.uuidString
    }

    private func taskInfo(from description: String?) -> TaskInfo? {
        guard let description, !description.isEmpty else { return nil }
        let parts = description.split(separator: "|", maxSplits: 1).map(String.init)
        guard let uuid = UUID(uuidString: parts[0]) else { return nil }
        var segment: Int?
        if parts.count > 1, parts[1].hasPrefix("seg:"), let value = Int(parts[1].dropFirst(4)) {
            segment = value
        }
        return TaskInfo(id: uuid, segment: segment)
    }

    private func info(for task: URLSessionTask) -> TaskInfo? {
        taskInfo(from: task.taskDescription) ?? taskInfos[task.taskIdentifier]
    }

    private func activeTasks(for id: UUID) -> [URLSessionTask] {
        tasks.compactMap { key, task in
            let taskId = taskInfos[key]?.id ?? info(for: task)?.id
            return taskId == id ? task : nil
        }
    }

    private func fileSize(at url: URL) -> Int64 {
        guard let attrs = try? fileManager.attributesOfItem(atPath: url.path) else { return 0 }
        return (attrs[.size] as? NSNumber)?.int64Value ?? 0
    }

    private func segmentRange(for record: DownloadRecord, index: Int) -> (start: Int64, end: Int64, length: Int64)? {
        guard record.totalBytes > 0 else { return nil }
        let count = max(1, record.segmentCount ?? 1)
        let chunk = record.totalBytes / Int64(count)
        guard chunk > 0 else { return nil }
        let start = Int64(index) * chunk
        let end = index == count - 1 ? record.totalBytes - 1 : start + chunk - 1
        guard end >= start else { return nil }
        return (start, end, end - start + 1)
    }

    private func currentSegmentProgress(for record: DownloadRecord) -> [Int: Int64] {
        let count = max(1, record.segmentCount ?? 1)
        var progress: [Int: Int64] = [:]
        for seg in 0..<count {
            progress[seg] = fileSize(at: segmentURL(for: record.id, index: seg))
        }
        return progress
    }

    private func allSegmentsComplete(for record: DownloadRecord) -> Bool {
        guard record.totalBytes > 0 else { return false }
        let count = max(1, record.segmentCount ?? 1)
        for seg in 0..<count {
            guard let range = segmentRange(for: record, index: seg),
                  fileSize(at: segmentURL(for: record.id, index: seg)) >= range.length else {
                return false
            }
        }
        return true
    }

    private func ensureDirectory(_ url: URL) throws {
        var isDirectory: ObjCBool = false
        if fileManager.fileExists(atPath: url.path, isDirectory: &isDirectory) {
            guard isDirectory.boolValue else {
                throw NSError(
                    domain: "Shiyun.Download",
                    code: 3,
                    userInfo: [NSLocalizedDescriptionKey: L10n.t("下载目录不可用", "The download folder is unavailable")]
                )
            }
            return
        }
        try fileManager.createDirectory(
            at: url,
            withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication]
        )
    }

    /// URLSession 的临时文件位于系统管理的临时容器中，部分 iOS 版本不允许直接
    /// rename 到 Documents/Downloads 或分片目录，表现为“没有访问 <UUID> 的权限”。
    /// 优先移动，失败后改为复制字节，避免下载完成后任务失败且文件丢失。
    private func placeDownloadedFile(from source: URL, to destination: URL) throws {
        ShiyunLog.write("place source=\(source.path) destination=\(destination.path)")
        do {
            try ensureDirectory(destination.deletingLastPathComponent())
        } catch {
            ShiyunLog.write("ensureDirectory failed error=\(ShiyunLog.describe(error))")
            throw error
        }
        if fileManager.fileExists(atPath: destination.path) {
            do {
                try fileManager.removeItem(at: destination)
            } catch {
                ShiyunLog.write("remove existing failed error=\(ShiyunLog.describe(error))")
                throw error
            }
        }
        do {
            try fileManager.moveItem(at: source, to: destination)
            ShiyunLog.write("place mode=move ok")
        } catch let moveError {
            ShiyunLog.write("place move failed error=\(ShiyunLog.describe(moveError))")
            if fileManager.fileExists(atPath: destination.path) {
                try? fileManager.removeItem(at: destination)
            }
            do {
                try fileManager.copyItem(at: source, to: destination)
                ShiyunLog.write("place mode=copy ok")
            } catch let copyError {
                ShiyunLog.write("place copy failed error=\(ShiyunLog.describe(copyError))")
                if fileManager.fileExists(atPath: destination.path) {
                    try? fileManager.removeItem(at: destination)
                }
                do {
                    try streamCopy(from: source, to: destination)
                    ShiyunLog.write("place mode=stream ok")
                } catch let streamError {
                    ShiyunLog.write("place stream failed error=\(ShiyunLog.describe(streamError))")
                    throw streamError
                }
            }
            try? fileManager.removeItem(at: source)
        }
        try? fileManager.setAttributes(
            [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication],
            ofItemAtPath: destination.path
        )
    }

    private func streamCopy(from source: URL, to destination: URL) throws {
        guard fileManager.createFile(
            atPath: destination.path,
            contents: nil,
            attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication]
        ) else {
            throw NSError(
                domain: "Shiyun.Download",
                code: 4,
                userInfo: [NSLocalizedDescriptionKey: L10n.t("无法创建目标文件", "Unable to create the destination file")]
            )
        }
        let input = try FileHandle(forReadingFrom: source)
        let output = try FileHandle(forWritingTo: destination)
        defer {
            try? input.close()
            try? output.close()
        }
        while true {
            let chunk = try input.read(upToCount: 1024 * 1024) ?? Data()
            if chunk.isEmpty { break }
            try output.write(contentsOf: chunk)
        }
    }

    private func cancelTasks(for id: UUID, removeSegments: Bool) {
        let matches = tasks.filter { key, task in
            let taskId = taskInfos[key]?.id ?? info(for: task)?.id
            return taskId == id
        }
        for (key, task) in matches {
            if let state = dataStates.removeValue(forKey: key) {
                try? state.handle.close()
            }
            task.cancel()
            tasks.removeValue(forKey: key)
            taskInfos.removeValue(forKey: key)
        }
        let staleKeys = dataStates.filter { $0.value.info.id == id }.map { $0.key }
        for key in staleKeys {
            if let state = dataStates.removeValue(forKey: key) {
                try? state.handle.close()
            }
        }
        segmentProgress.removeValue(forKey: id)
        lastProgressPublish.removeValue(forKey: id)
        merging.remove(id)
        hlsJobs.removeValue(forKey: id)?.cancel()
        if removeSegments {
            try? fileManager.removeItem(at: segmentDirectory(for: id))
            try? fileManager.removeItem(at: hlsDirectory(for: id))
        }
    }

    private func failTask(id: UUID, message: String) {
        guard let index = records.firstIndex(where: { $0.id == id }) else { return }
        records[index].state = .failed
        records[index].error = message
        records[index].speedBytesPerSecond = nil
        records[index].etaSeconds = nil
        speedStates.removeValue(forKey: id)
        persist()
    }

    private func resetSpeed(for id: UUID, index: Int) {
        speedStates[id] = SpeedState(
            lastTime: CFAbsoluteTimeGetCurrent(),
            lastBytes: records[index].receivedBytes,
            smoothed: 0
        )
        records[index].speedBytesPerSecond = nil
        records[index].etaSeconds = nil
    }

    private func updateSpeed(for id: UUID, index: Int, received: Int64, now: CFAbsoluteTime) {
        guard var state = speedStates[id] else {
            speedStates[id] = SpeedState(lastTime: now, lastBytes: received, smoothed: 0)
            return
        }
        let dt = now - state.lastTime
        guard dt >= 0.25 else {
            if state.smoothed > 0 {
                records[index].speedBytesPerSecond = state.smoothed
                let remaining = records[index].totalBytes - received
                records[index].etaSeconds = (remaining > 0 && records[index].totalBytes > 0)
                    ? Double(remaining) / state.smoothed
                    : nil
            }
            return
        }
        let delta = max(0, Double(received - state.lastBytes))
        let instant = delta / max(dt, 0.001)
        let smoothed = state.smoothed > 0 ? state.smoothed * 0.65 + instant * 0.35 : instant
        state.lastTime = now
        state.lastBytes = received
        state.smoothed = smoothed
        speedStates[id] = state
        records[index].speedBytesPerSecond = smoothed > 0 ? smoothed : nil
        let remaining = records[index].totalBytes - received
        if remaining > 0 && records[index].totalBytes > 0 && smoothed > 0 {
            records[index].etaSeconds = Double(remaining) / smoothed
        } else {
            records[index].etaSeconds = nil
        }
    }

    private func startTask(id: UUID) {
        guard let index = records.firstIndex(where: { $0.id == id }),
              let url = URL(string: records[index].directURL) else {
            failTask(id: id, message: L10n.t("下载链接无效", "The download link is invalid"))
            return
        }
        let record = records[index]
        ShiyunLog.write("startTask id=\(id.uuidString) name=\(record.name) segments=\(record.segmentCount ?? 1) total=\(record.totalBytes) hls=\(record.isHls == true)")
        if url.scheme?.lowercased() == "magnet" || record.platform.lowercased() == "magnet" {
            failTask(id: id, message: L10n.t(
                "iOS 暂不支持磁力 / BT 下载，请在 Android 或 Windows 端下载",
                "Magnet / BT downloads aren't supported on iOS yet. Use Android or Windows."
            ))
            return
        }
        if record.isHls == true || url.pathExtension.lowercased() == "m3u8" {
            startHls(id: id)
            return
        }
        let segmentCount = max(1, record.segmentCount ?? 1)
        let base = makeRequest(url: url, headers: record.headers)
        let dir = segmentDirectory(for: id)
        do {
            try ensureDirectory(dir)
        } catch {
            failTask(id: id, message: error.localizedDescription)
            return
        }

        if allSegmentsComplete(for: record) {
            records[index].state = .running
            records[index].error = nil
            persist()
            finishSegmented(id: id, index: index)
            return
        }

        var progress = currentSegmentProgress(for: record)
        let total = record.totalBytes
        let chunk = total > 0 ? total / Int64(segmentCount) : 0
        var started = 0

        for seg in 0..<segmentCount {
            let segmentFile = segmentURL(for: id, index: seg)
            var expectedLength: Int64?
            if total > 0 && chunk > 0 {
                let start = Int64(seg) * chunk
                let end = seg == segmentCount - 1 ? total - 1 : start + chunk - 1
                expectedLength = max(0, end - start + 1)
            }
            var existing = progress[seg] ?? 0
            if let expected = expectedLength {
                if existing > expected {
                    try? fileManager.removeItem(at: segmentFile)
                    existing = 0
                }
                if existing >= expected {
                    progress[seg] = expected
                    continue
                }
            } else if existing > 0 && total == 0 {
                // 总大小未知时若已有临时分片，尝试用 Range existing- 续传；
                // 服务端不支持 Range 返回 200 时在响应回调里自动清空重下。
            }

            let requestedOffset: Int64
            var request = base
            if expectedLength != nil, total > 0 && chunk > 0 {
                let start = Int64(seg) * chunk
                let end = seg == segmentCount - 1 ? total - 1 : start + chunk - 1
                requestedOffset = start + existing
                request.setValue("bytes=\(requestedOffset)-\(end)", forHTTPHeaderField: "Range")
            } else if existing > 0 {
                requestedOffset = existing
                request.setValue("bytes=\(existing)-", forHTTPHeaderField: "Range")
            } else {
                requestedOffset = 0
            }

            if existing <= 0 {
                if fileManager.fileExists(atPath: segmentFile.path) {
                    try? fileManager.removeItem(at: segmentFile)
                }
                guard fileManager.createFile(
                    atPath: segmentFile.path,
                    contents: nil,
                    attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication]
                ) else {
                    failTask(id: id, message: L10n.t("无法创建目标文件", "Unable to create the destination file"))
                    return
                }
                existing = 0
            }

            let handle: FileHandle
            do {
                handle = try FileHandle(forWritingTo: segmentFile)
                try handle.seekToEnd()
            } catch {
                failTask(id: id, message: error.localizedDescription)
                return
            }

            let info = TaskInfo(id: id, segment: seg)
            let task = session.dataTask(with: request)
            task.taskDescription = taskDescription(for: id, segment: seg)
            tasks[task.taskIdentifier] = task
            taskInfos[task.taskIdentifier] = info
            dataStates[task.taskIdentifier] = DataTaskState(
                info: info,
                fileURL: segmentFile,
                handle: handle,
                requestedOffset: requestedOffset,
                received: existing
            )
            progress[seg] = existing
            if records[index].taskIdentifier == nil {
                records[index].taskIdentifier = task.taskIdentifier
            }
            started += 1
            task.resume()
        }

        segmentProgress[id] = progress
        let done = progress.values.reduce(0, +)
        if total > 0 {
            records[index].receivedBytes = min(total, done)
        } else {
            records[index].receivedBytes = done
        }
        records[index].state = .running
        records[index].error = nil
        resetSpeed(for: id, index: index)
        ShiyunLog.write("startTask id=\(id.uuidString) segments=\(segmentCount) started=\(started) received=\(records[index].receivedBytes)")
        persist()

        if started == 0 {
            finishSegmented(id: id, index: index)
        }
    }

    private func startHls(id: UUID) {
        guard let index = records.firstIndex(where: { $0.id == id }),
              let url = URL(string: records[index].directURL) else {
            failTask(id: id, message: L10n.t("HLS 链接无效", "The HLS URL is invalid"))
            return
        }
        hlsJobs.removeValue(forKey: id)?.cancel()
        records[index].state = .running
        records[index].isHls = true
        records[index].error = nil
        records[index].receivedBytes = 0
        records[index].totalBytes = 0
        records[index].taskIdentifier = nil
        let headers = records[index].headers ?? [:]
        let preferredName = records[index].name
        let workDir = hlsDirectory(for: id)
        persist()

        let job = Task.detached(priority: .userInitiated) { [weak self] in
            do {
                let result = try await HlsDownloader.download(
                    playlistURL: url,
                    headers: headers,
                    workDir: workDir,
                    preferredName: preferredName
                ) { received in
                    DispatchQueue.main.async {
                        guard let self,
                              let idx = self.records.firstIndex(where: { $0.id == id }),
                              self.records[idx].state == .running else { return }
                        self.records[idx].receivedBytes = received
                        self.persist()
                    }
                }
                if Task.isCancelled { return }
                DispatchQueue.main.async {
                    guard let self else { return }
                    self.hlsJobs.removeValue(forKey: id)
                    guard let idx = self.records.firstIndex(where: { $0.id == id }) else { return }
                    guard self.records[idx].state == .running else { return }
                    let finalName = self.uniqueFileName(self.sanitize(result.suggestedName))
                    let destination = self.downloadsDirectory.appendingPathComponent(finalName)
                    do {
                        try self.placeDownloadedFile(from: result.fileURL, to: destination)
                        let size = self.fileSize(at: destination)
                        self.records[idx].destinationName = finalName
                        self.records[idx].state = .completed
                        self.records[idx].receivedBytes = size
                        self.records[idx].totalBytes = size
                        self.records[idx].error = nil
                        try? self.fileManager.removeItem(at: workDir)
                        self.persist()
                    } catch {
                        self.records[idx].state = .failed
                        self.records[idx].error = error.localizedDescription
                        self.persist()
                    }
                }
            } catch {
                if Task.isCancelled { return }
                ShiyunLog.write("hls failed id=\(id.uuidString) error=\(ShiyunLog.describe(error))")
                DispatchQueue.main.async {
                    guard let self else { return }
                    self.hlsJobs.removeValue(forKey: id)
                    guard let idx = self.records.firstIndex(where: { $0.id == id }),
                          self.records[idx].state == .running else { return }
                    self.records[idx].state = .failed
                    self.records[idx].error = error.localizedDescription
                    self.persist()
                }
            }
        }
        hlsJobs[id] = job
    }

    /// 前台 URLSession 不支持跨进程后台恢复。上次进程中断时保留分片文件，
    /// 启动后把任务恢复为「已暂停」，用户点继续或回到前台时会按 Range 断点续传。
    private func recoverInterruptedTasks() {
        var changed = false
        for index in records.indices {
            let record = records[index]
            if record.isHls == true {
                if record.state == .running || record.state == .queued {
                    records[index].state = .paused
                    records[index].taskIdentifier = nil
                    records[index].error = nil
                    changed = true
                }
                continue
            }
            let progress = currentSegmentProgress(for: record)
            let done = progress.values.reduce(0, +)
            if record.state == .running || record.state == .queued {
                records[index].receivedBytes = record.totalBytes > 0
                    ? min(record.totalBytes, done)
                    : (done > 0 ? done : record.receivedBytes)
                records[index].state = .paused
                records[index].taskIdentifier = nil
                records[index].error = nil
                changed = true
            } else if record.state == .paused && done > 0 {
                records[index].receivedBytes = record.totalBytes > 0
                    ? min(record.totalBytes, done)
                    : done
                changed = true
            }
        }
        if changed {
            persist()
        }
        ShiyunLog.write("recovered records count=\(records.count)")
    }

    @objc private func appDidEnterBackground() {
        var changed = false
        for index in records.indices where records[index].state == .running {
            let id = records[index].id
            autoResumeOnForeground.insert(id)
            if hlsJobs[id] != nil {
                hlsJobs.removeValue(forKey: id)?.cancel()
                records[index].state = .paused
                records[index].speedBytesPerSecond = nil
                records[index].etaSeconds = nil
                speedStates.removeValue(forKey: id)
                changed = true
                continue
            }
            let running = activeTasks(for: id)
            if !running.isEmpty {
                for task in running {
                    task.suspend()
                }
                records[index].state = .paused
                records[index].speedBytesPerSecond = nil
                records[index].etaSeconds = nil
                speedStates.removeValue(forKey: id)
                changed = true
                ShiyunLog.write("background pause id=\(id.uuidString) received=\(records[index].receivedBytes)")
            }
        }
        if changed {
            persist()
        }
    }

    @objc private func appWillEnterForeground() {
        let ids = autoResumeOnForeground
        autoResumeOnForeground.removeAll()
        guard !ids.isEmpty else { return }
        ShiyunLog.write("foreground resume count=\(ids.count)")
        for id in ids {
            guard let index = records.firstIndex(where: { $0.id == id }),
                  records[index].state == .paused else { continue }
            let running = activeTasks(for: id)
            if !running.isEmpty {
                for task in running {
                    task.resume()
                }
                records[index].state = .running
                records[index].error = nil
                persist()
            } else {
                resume(id)
            }
        }
    }

    private func fallbackToSingle(id: UUID) {
        guard let index = records.firstIndex(where: { $0.id == id }) else { return }
        ShiyunLog.write("fallback single id=\(id.uuidString)")
        cancelTasks(for: id, removeSegments: true)
        records[index].segmentCount = 1
        records[index].state = .queued
        records[index].error = nil
        records[index].receivedBytes = 0
        records[index].totalBytes = 0
        records[index].taskIdentifier = nil
        persist()
        startTask(id: id)
    }

    private func isLegacyTempMoveError(_ message: String?) -> Bool {
        guard let message else { return false }
        return message.contains("CFNetworkDownload")
            || message.contains("未能移动")
            || message.contains("couldn’t be moved")
            || message.contains("couldn't be moved")
            || message.contains("无法创建目标文件")
            || message.contains("Unable to create the destination file")
            || message.contains("下载目录不可用")
            || message.contains("The download folder is unavailable")
    }

    /// 旧版本会把 URLSession 临时文件移动/创建失败写入失败记录；升级后
    /// 自动重新下载一次，避免用户只看到旧错误、误以为修复未生效。
    private func retryLegacyFailures() {
        let ids = pendingLegacyRetries
        pendingLegacyRetries = []
        if !ids.isEmpty { ShiyunLog.write("retryLegacyFailures count=\(ids.count)") }
        for id in ids {
            guard let index = records.firstIndex(where: { $0.id == id }),
                  records[index].state == .failed else { continue }
            records[index].state = .queued
            records[index].error = nil
            records[index].autoRetried = true
            records[index].receivedBytes = 0
            records[index].taskIdentifier = nil
            if records[index].isHls == true {
                records[index].totalBytes = 0
            }
            persist()
            startTask(id: id)
        }
    }

    private func index(for task: URLSessionTask) -> Int? {
        guard let info = info(for: task) else { return nil }
        return records.firstIndex { $0.id == info.id }
    }

    private func sanitize(_ name: String) -> String {
        let base = URL(fileURLWithPath: name).lastPathComponent
        let invalid = CharacterSet(charactersIn: "/\\:*?\"<>|\0")
        let cleaned = base.components(separatedBy: invalid).joined(separator: "_")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.isEmpty ? "download" : String(cleaned.prefix(180))
    }

    private func uniqueFileName(_ name: String) -> String {
        let url = URL(fileURLWithPath: name)
        let ext = url.pathExtension
        let stem = ext.isEmpty ? name : url.deletingPathExtension().lastPathComponent
        var candidate = name
        var counter = 1
        while fileManager.fileExists(atPath: downloadsDirectory.appendingPathComponent(candidate).path) {
            candidate = ext.isEmpty ? "\(stem) (\(counter))" : "\(stem) (\(counter)).\(ext)"
            counter += 1
        }
        return candidate
    }

    private func persist() {
        let snapshot = records
        let url = stateURL
        DispatchQueue.global(qos: .utility).async {
            if let data = try? JSONEncoder().encode(snapshot) {
                try? data.write(to: url, options: .atomic)
            }
        }
    }

    private func load() {
        guard let data = try? Data(contentsOf: stateURL),
              let list = try? JSONDecoder().decode([DownloadRecord].self, from: data) else { return }
        pendingLegacyRetries = list
            .filter { $0.state == .failed && $0.autoRetried != true && isLegacyTempMoveError($0.error) }
            .map(\.id)
        records = list
    }

    private func finishSegmented(id: UUID, index: Int) {
        guard !merging.contains(id) else { return }
        merging.insert(id)
        let expectedSegments = max(1, records[index].segmentCount ?? 1)
        let destinationName = uniqueFileName(records[index].destinationName ?? records[index].name)
        let destination = downloadsDirectory.appendingPathComponent(destinationName)
        let snapshotTotal = records[index].totalBytes
        let dir = segmentDirectory(for: id)
        DispatchQueue.global(qos: .utility).async {
            do {
                try self.ensureDirectory(self.downloadsDirectory)
                if expectedSegments == 1 {
                    let source = self.segmentURL(for: id, index: 0)
                    try self.placeDownloadedFile(from: source, to: destination)
                } else {
                    if self.fileManager.fileExists(atPath: destination.path) {
                        try self.fileManager.removeItem(at: destination)
                    }
                    guard self.fileManager.createFile(
                        atPath: destination.path,
                        contents: nil,
                        attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication]
                    ) else {
                        throw NSError(
                            domain: "Shiyun.Download",
                            code: 1,
                            userInfo: [NSLocalizedDescriptionKey: L10n.t("无法创建目标文件", "Unable to create the destination file")]
                        )
                    }
                    let output = try FileHandle(forWritingTo: destination)
                    defer { try? output.close() }
                    for seg in 0..<expectedSegments {
                        let input = try FileHandle(forReadingFrom: self.segmentURL(for: id, index: seg))
                        defer { try? input.close() }
                        while true {
                            let data = try input.read(upToCount: 256 * 1024) ?? Data()
                            if data.isEmpty { break }
                            try output.write(contentsOf: data)
                        }
                    }
                }
                let size = self.fileSize(at: destination)
                if size <= 0 && snapshotTotal > 0 { throw NSError(domain: "Shiyun.Download", code: 2, userInfo: [NSLocalizedDescriptionKey: "合并后文件为空"]) }
                try? self.fileManager.removeItem(at: dir)
                DispatchQueue.main.async {
                    self.merging.remove(id)
                    if let idx = self.records.firstIndex(where: { $0.id == id }) {
                        self.records[idx].destinationName = destinationName
                        self.records[idx].state = .completed
                        self.records[idx].receivedBytes = size
                        self.records[idx].totalBytes = size > 0 ? size : snapshotTotal
                        self.records[idx].error = nil
                        self.records[idx].taskIdentifier = nil
                        self.records[idx].speedBytesPerSecond = nil
                        self.records[idx].etaSeconds = nil
                        self.speedStates.removeValue(forKey: id)
                        self.persist()
                    }
                }
            } catch {
                ShiyunLog.write("finishSegmented failed id=\(id.uuidString) error=\(ShiyunLog.describe(error))")
                DispatchQueue.main.async {
                    self.merging.remove(id)
                    if let idx = self.records.firstIndex(where: { $0.id == id }) {
                        self.records[idx].state = .failed
                        self.records[idx].error = error.localizedDescription
                        self.persist()
                    }
                }
            }
        }
    }

    // MARK: - URLSessionDownloadDelegate

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        guard let info = info(for: downloadTask), let index = records.firstIndex(where: { $0.id == info.id }) else { return }
        if let seg = info.segment {
            segmentProgress[info.id, default: [:]][seg] = totalBytesWritten
        }
        // URLSession 的进度回调非常密集；合并为约 10fps 再刷新 @Published 数组，
        // 避免下载时整页反复重排造成界面卡顿。
        let now = CFAbsoluteTimeGetCurrent()
        if let last = lastProgressPublish[info.id], now - last < 0.1 { return }
        lastProgressPublish[info.id] = now
        if info.segment != nil {
            let done = segmentProgress[info.id]?.values.reduce(0, +) ?? totalBytesWritten
            records[index].receivedBytes = min(records[index].totalBytes, done)
        } else {
            records[index].receivedBytes = totalBytesWritten
            if totalBytesExpectedToWrite > 0 {
                records[index].totalBytes = totalBytesExpectedToWrite
            }
        }
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        guard let info = info(for: downloadTask), let index = records.firstIndex(where: { $0.id == info.id }) else { return }
        if let http = downloadTask.response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            records[index].state = .failed
            records[index].error = "HTTP \(http.statusCode)"
            persist()
            return
        }
        if let seg = info.segment {
            let expectedSegments = max(1, records[index].segmentCount ?? 1)
            if let http = downloadTask.response as? HTTPURLResponse, http.statusCode == 200, expectedSegments > 1 {
                // 服务器忽略 Range 返回了完整文件：回退单连接重新下载，避免拼接出损坏文件。
                let id = info.id
                cancelTasks(for: id, removeSegments: true)
                records[index].segmentCount = 1
                records[index].receivedBytes = 0
                records[index].totalBytes = 0
                records[index].state = .queued
                records[index].taskIdentifier = nil
                persist()
                startTask(id: id)
                return
            }
            let dir = segmentDirectory(for: info.id)
            do {
                try ensureDirectory(dir)
                let destination = segmentURL(for: info.id, index: seg)
                try placeDownloadedFile(from: location, to: destination)
                let size = fileSize(at: destination)
                segmentProgress[info.id, default: [:]][seg] = size
                let done = segmentProgress[info.id]?.values.reduce(0, +) ?? size
                records[index].receivedBytes = min(records[index].totalBytes, done)
                let completed = (0..<expectedSegments).filter {
                    fileManager.fileExists(atPath: segmentURL(for: info.id, index: $0).path)
                }.count
                if completed == expectedSegments {
                    finishSegmented(id: info.id, index: index)
                } else {
                    persist()
                }
            } catch {
                ShiyunLog.write("segment save failed id=\(info.id.uuidString) seg=\(seg) error=\(ShiyunLog.describe(error)) fallback=single")
                // 分片目录落盘失败（例如系统拒绝访问分片临时目录）时，不把任务判死；
                // 清掉分片并自动降级为单连接下载，最终仍保存到 Documents/Downloads。
                let id = info.id
                cancelTasks(for: id, removeSegments: true)
                guard let idx = records.firstIndex(where: { $0.id == id }) else { return }
                records[idx].segmentCount = 1
                records[idx].state = .queued
                records[idx].error = nil
                records[idx].receivedBytes = 0
                records[idx].taskIdentifier = nil
                persist()
                startTask(id: id)
            }
            return
        }

        let name = uniqueFileName(records[index].destinationName ?? records[index].name)
        let destination = downloadsDirectory.appendingPathComponent(name)
        do {
            try placeDownloadedFile(from: location, to: destination)
            records[index].destinationName = name
            records[index].state = .completed
            records[index].receivedBytes = records[index].totalBytes > 0 ? records[index].totalBytes : records[index].receivedBytes
            if records[index].totalBytes == 0 { records[index].totalBytes = records[index].receivedBytes }
            records[index].error = nil
        } catch {
            ShiyunLog.write("single save failed id=\(info.id.uuidString) destination=\(destination.path) error=\(ShiyunLog.describe(error))")
            records[index].state = .failed
            records[index].error = error.localizedDescription
        }
        if records[index].state == .completed {
            ShiyunLog.write("single save completed id=\(info.id.uuidString) destination=\(destination.path) size=\(records[index].receivedBytes)")
        }
        persist()
    }

    // MARK: - URLSessionDataDelegate (可断点续传的数据流下载)

    func urlSession(
        _ session: URLSession,
        dataTask: URLSessionDataTask,
        didReceive response: URLResponse,
        completionHandler: @escaping (URLSession.ResponseDisposition) -> Void
    ) {
        guard let state = dataStates[dataTask.taskIdentifier] else {
            completionHandler(.cancel)
            return
        }
        guard let http = response as? HTTPURLResponse else {
            state.failure = L10n.t("无效的服务器响应", "Invalid server response")
            completionHandler(.cancel)
            return
        }
        state.statusCode = http.statusCode
        if !(200...299).contains(http.statusCode) {
            state.failure = "HTTP \(http.statusCode)"
            completionHandler(.cancel)
            return
        }
        guard let index = records.firstIndex(where: { $0.id == state.info.id }) else {
            completionHandler(.cancel)
            return
        }
        let segmentCount = max(1, records[index].segmentCount ?? 1)
        if http.statusCode == 200 && (state.requestedOffset > 0 || segmentCount > 1) {
            if segmentCount > 1 {
                // 服务器忽略 Range 返回了完整文件：取消后回退单连接。
                state.fallbackSingle = true
                completionHandler(.cancel)
                return
            }
            // 单连接续传时服务器忽略 Range：清空分片，按完整响应从 0 重下。
            do {
                try? state.handle.close()
                if fileManager.fileExists(atPath: state.fileURL.path) {
                    try fileManager.removeItem(at: state.fileURL)
                }
                guard fileManager.createFile(
                    atPath: state.fileURL.path,
                    contents: nil,
                    attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication]
                ) else {
                    throw NSError(domain: "Shiyun.Download", code: 4, userInfo: [NSLocalizedDescriptionKey: L10n.t("无法创建目标文件", "Unable to create the destination file")])
                }
                state.handle = try FileHandle(forWritingTo: state.fileURL)
                state.received = 0
                state.requestedOffset = 0
                segmentProgress[state.info.id, default: [:]][state.info.segment ?? 0] = 0
                records[index].receivedBytes = 0
                ShiyunLog.write("range ignored id=\(state.info.id.uuidString) restart single")
            } catch {
                state.failure = error.localizedDescription
                completionHandler(.cancel)
                return
            }
        }
        if records[index].totalBytes == 0 {
            if let contentRange = http.value(forHTTPHeaderField: "Content-Range"),
               let totalPart = contentRange.split(separator: "/").last,
               let total = Int64(totalPart) {
                records[index].totalBytes = total
            } else if http.statusCode == 200 && http.expectedContentLength > 0 {
                records[index].totalBytes = http.expectedContentLength
            }
        }
        completionHandler(.allow)
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        guard let state = dataStates[dataTask.taskIdentifier], !data.isEmpty else { return }
        do {
            try state.handle.write(contentsOf: data)
        } catch {
            state.failure = error.localizedDescription
            dataTask.cancel()
            return
        }
        state.received += Int64(data.count)
        guard let index = records.firstIndex(where: { $0.id == state.info.id }) else { return }
        let seg = state.info.segment ?? 0
        segmentProgress[state.info.id, default: [:]][seg] = state.received
        let now = CFAbsoluteTimeGetCurrent()
        if let last = lastProgressPublish[state.info.id], now - last < 0.1 { return }
        lastProgressPublish[state.info.id] = now
        let done = segmentProgress[state.info.id]?.values.reduce(0, +) ?? state.received
        if records[index].totalBytes > 0 {
            records[index].receivedBytes = min(records[index].totalBytes, done)
        } else {
            records[index].receivedBytes = done
        }
        updateSpeed(for: state.info.id, index: index, received: records[index].receivedBytes, now: now)
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard let state = dataStates.removeValue(forKey: task.taskIdentifier) else { return }
        try? state.handle.close()
        let info = state.info
        let seg = info.segment ?? 0
        guard let index = records.firstIndex(where: { $0.id == info.id }) else { return }

        if state.fallbackSingle {
            fallbackToSingle(id: info.id)
            return
        }
        if let failure = state.failure {
            segmentProgress[info.id, default: [:]][seg] = state.received
            if records[index].totalBytes > 0 {
                let done = segmentProgress[info.id]?.values.reduce(0, +) ?? state.received
                records[index].receivedBytes = min(records[index].totalBytes, done)
            } else {
                records[index].receivedBytes = state.received
            }
            if records[index].state != .paused {
                records[index].state = .failed
                records[index].error = failure
                persist()
            }
            return
        }
        if let error {
            let nsError = error as NSError
            if nsError.code == NSURLErrorCancelled {
                return
            }
            segmentProgress[info.id, default: [:]][seg] = state.received
            if records[index].totalBytes > 0 {
                let done = segmentProgress[info.id]?.values.reduce(0, +) ?? state.received
                records[index].receivedBytes = min(records[index].totalBytes, done)
            } else {
                records[index].receivedBytes = state.received
            }
            if records[index].state == .paused {
                ShiyunLog.write("task ended while paused id=\(info.id.uuidString) seg=\(seg) error=\(ShiyunLog.describe(error))")
                return
            }
            if records[index].state == .completed || records[index].state == .failed {
                return
            }
            ShiyunLog.write("task failed id=\(info.id.uuidString) seg=\(seg) error=\(ShiyunLog.describe(error)) received=\(state.received)")
            records[index].state = .failed
            records[index].error = error.localizedDescription
            persist()
            return
        }
        guard let http = task.response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            let code = (task.response as? HTTPURLResponse)?.statusCode ?? 0
            records[index].state = .failed
            records[index].error = "HTTP \(code)"
            persist()
            return
        }

        let record = records[index]
        if record.totalBytes > 0, let range = segmentRange(for: record, index: seg) {
            let size = fileSize(at: state.fileURL)
            if size < range.length {
                segmentProgress[info.id, default: [:]][seg] = size
                let done = segmentProgress[info.id]?.values.reduce(0, +) ?? size
                records[index].receivedBytes = min(record.totalBytes, done)
                records[index].state = .failed
                records[index].error = L10n.t("下载中断，可点击重试继续", "Download interrupted; tap Retry to resume")
                ShiyunLog.write("segment short id=\(info.id.uuidString) seg=\(seg) size=\(size) expected=\(range.length)")
                persist()
                return
            }
            segmentProgress[info.id, default: [:]][seg] = range.length
            let done = segmentProgress[info.id]?.values.reduce(0, +) ?? range.length
            records[index].receivedBytes = min(record.totalBytes, done)
            if allSegmentsComplete(for: records[index]) {
                finishSegmented(id: info.id, index: index)
            } else {
                persist()
            }
        } else {
            // 总大小未知的单连接：任务成功完成即写完整文件。
            let size = fileSize(at: state.fileURL)
            segmentProgress[info.id, default: [:]][seg] = size
            records[index].receivedBytes = size
            records[index].totalBytes = size
            finishSegmented(id: info.id, index: index)
        }
    }

    func urlSessionDidFinishEvents(forBackgroundURLSession session: URLSession) {
        DispatchQueue.main.async {
            DownloadManager.backgroundCompletionHandler?()
            DownloadManager.backgroundCompletionHandler = nil
        }
    }
}
