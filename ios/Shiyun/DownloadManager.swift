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

    var progress: Double {
        guard totalBytes > 0 else { return state == .completed ? 1 : 0 }
        return min(1, max(0, Double(receivedBytes) / Double(totalBytes)))
    }
}

/// URLSession based downloader for the SwiftUI client.
/// The Go resolver supplies direct URLs and required headers; iOS handles the
/// actual transfers with background URLSession support.
/// Large files with known size use multiple background Range tasks in parallel.
final class DownloadManager: NSObject, ObservableObject, URLSessionDownloadDelegate {
    static var backgroundCompletionHandler: (() -> Void)?

    @Published var records: [DownloadRecord] = []

    private let maxSegmentConnections = 16
    private let minSegmentSize: Int64 = 2 * 1024 * 1024

    private struct TaskInfo {
        let id: UUID
        let segment: Int?
    }

    private var session: URLSession!
    private var tasks: [Int: URLSessionDownloadTask] = [:]
    private var taskInfos: [Int: TaskInfo] = [:]
    private var segmentProgress: [UUID: [Int: Int64]] = [:]
    private var lastProgressPublish: [UUID: CFAbsoluteTime] = [:]
    private var merging: Set<UUID> = []
    private var hlsJobs: [UUID: Task<Void, Never>] = [:]
    private var pendingLegacyRetries: [UUID] = []
    private let fileManager = FileManager.default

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
        reconnect()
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
                let suggested = Int(expectedSize / minSegmentSize)
                record.segmentCount = max(2, min(maxSegmentConnections, suggested))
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
        if hlsJobs[id] != nil {
            hlsJobs.removeValue(forKey: id)?.cancel()
            try? fileManager.removeItem(at: hlsDirectory(for: id))
            records[index].state = .paused
            persist()
            return
        }
        for task in downloadTasks(for: id) {
            task.suspend()
        }
        records[index].state = .paused
        persist()
    }

    func resume(_ id: UUID) {
        guard let index = records.firstIndex(where: { $0.id == id }) else { return }
        if records[index].state == .completed { return }
        if records[index].state == .paused, !downloadTasks(for: id).isEmpty {
            for task in downloadTasks(for: id) {
                task.resume()
            }
            records[index].state = .running
            persist()
            return
        }
        if records[index].state == .failed || records[index].state == .queued || records[index].state == .paused {
            cancelTasks(for: id, removeSegments: true)
            records[index].state = .queued
            records[index].error = nil
            records[index].receivedBytes = 0
            if records[index].isHls == true {
                records[index].totalBytes = 0
            }
            records[index].taskIdentifier = nil
            persist()
            startTask(id: id)
        }
    }

    func retry(_ id: UUID) {
        guard let index = records.firstIndex(where: { $0.id == id }) else { return }
        cancelTasks(for: id, removeSegments: true)
        records[index].state = .queued
        records[index].error = nil
        records[index].receivedBytes = 0
        if records[index].isHls == true {
            records[index].totalBytes = 0
        }
        records[index].taskIdentifier = nil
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

    private func downloadTasks(for id: UUID) -> [URLSessionDownloadTask] {
        tasks.compactMap { key, task in
            let taskId = info(for: task)?.id ?? taskInfo(from: task.taskDescription)?.id
            return taskId == id ? task : nil
        }
    }

    private func fileSize(at url: URL) -> Int64 {
        guard let attrs = try? fileManager.attributesOfItem(atPath: url.path) else { return 0 }
        return (attrs[.size] as? NSNumber)?.int64Value ?? 0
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
            let taskId = info(for: task)?.id ?? taskInfo(from: task.taskDescription)?.id
            return taskId == id
        }
        for (key, task) in matches {
            task.cancel()
            tasks.removeValue(forKey: key)
            taskInfos.removeValue(forKey: key)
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
        persist()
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

        if segmentCount > 1 && record.totalBytes >= minSegmentSize * 2 {
            let dir = segmentDirectory(for: id)
            try? fileManager.removeItem(at: dir)
            do {
                try ensureDirectory(dir)
            } catch {
                failTask(id: id, message: error.localizedDescription)
                return
            }
            segmentProgress[id] = [:]
            records[index].receivedBytes = 0
            records[index].state = .running
            let total = record.totalBytes
            let chunk = total / Int64(segmentCount)
            for seg in 0..<segmentCount {
                let start = Int64(seg) * chunk
                let end = seg == segmentCount - 1 ? total - 1 : start + chunk - 1
                var request = base
                request.setValue("bytes=\(start)-\(end)", forHTTPHeaderField: "Range")
                let task = session.downloadTask(with: request)
                task.taskDescription = taskDescription(for: id, segment: seg)
                tasks[task.taskIdentifier] = task
                taskInfos[task.taskIdentifier] = TaskInfo(id: id, segment: seg)
                segmentProgress[id, default: [:]][seg] = 0
                if records[index].taskIdentifier == nil {
                    records[index].taskIdentifier = task.taskIdentifier
                }
                task.resume()
            }
            persist()
            return
        }

        var request = base
        request.setValue(nil, forHTTPHeaderField: "Range")
        let task = session.downloadTask(with: request)
        task.taskDescription = taskDescription(for: id, segment: nil)
        tasks[task.taskIdentifier] = task
        taskInfos[task.taskIdentifier] = TaskInfo(id: id, segment: nil)
        records[index].taskIdentifier = task.taskIdentifier
        records[index].state = .running
        segmentProgress.removeValue(forKey: id)
        persist()
        task.resume()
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

    private func reconnect() {
        session.getAllTasks { [weak self] active in
            DispatchQueue.main.async {
                guard let self else { return }
                for task in active {
                    guard let info = self.taskInfo(from: task.taskDescription),
                          let downloadTask = task as? URLSessionDownloadTask,
                          let index = self.records.firstIndex(where: { $0.id == info.id }) else { continue }
                    self.tasks[task.taskIdentifier] = downloadTask
                    self.taskInfos[task.taskIdentifier] = info
                    self.records[index].state = .running
                    if let seg = info.segment {
                        let existing = self.fileSize(at: self.segmentURL(for: info.id, index: seg))
                        self.segmentProgress[info.id, default: [:]][seg] = existing
                    }
                }
                for index in self.records.indices where self.records[index].state == .running || self.records[index].state == .queued {
                    let id = self.records[index].id
                    let expected = max(1, self.records[index].segmentCount ?? 1)
                    let activeTasks = self.downloadTasks(for: id)
                    if activeTasks.isEmpty || (expected > 1 && activeTasks.count < expected) {
                        if expected > 1 {
                            let finished = (0..<expected).filter {
                                self.fileManager.fileExists(atPath: self.segmentURL(for: id, index: $0).path)
                            }.count
                            if finished == expected {
                                let snapshot = index
                                self.finishSegmented(id: id, index: snapshot)
                                continue
                            }
                        }
                        self.records[index].state = .failed
                        self.records[index].error = L10n.t("应用重启后任务中断，可点击重试", "Interrupted after app restart; tap Retry")
                    }
                }
                self.persist()
                self.retryLegacyFailures()
            }
        }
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

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard let info = info(for: task), let index = records.firstIndex(where: { $0.id == info.id }) else { return }
        if let error {
            let nsError = error as NSError
            // 主动暂停、删除、分片降级都会取消任务；取消回调必须忽略，
            // 否则会误伤同一条记录刚启动的新任务（日志中的 -999 cancelled）。
            if nsError.code == NSURLErrorCancelled {
                return
            }
            if records[index].state == .completed || records[index].state == .failed {
                return
            }
            ShiyunLog.write("task failed id=\(info.id.uuidString) seg=\(String(describing: info.segment)) error=\(ShiyunLog.describe(error))")
            records[index].state = .failed
            records[index].error = error.localizedDescription
            persist()
        }
    }

    func urlSessionDidFinishEvents(forBackgroundURLSession session: URLSession) {
        DispatchQueue.main.async {
            DownloadManager.backgroundCompletionHandler?()
            DownloadManager.backgroundCompletionHandler = nil
        }
    }
}
