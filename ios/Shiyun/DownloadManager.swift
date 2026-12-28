import Foundation
import UIKit
import CTurboDL

struct DownloadRecord: Codable, Identifiable {
    enum State: String, Codable {
        case queued, running, paused, completed, failed
    }

    enum Kind: String, Codable {
        case http, media, torrent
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
    /// 旧 URLSession 版本遗留字段，保留用于兼容历史 downloads.json。
    var taskIdentifier: Int?
    /// 当前分片连接数；仅用于展示与诊断。
    var segmentCount: Int? = nil
    /// 是否 HLS/DASH 媒体任务（TurboDL media 通道）。
    var isHls: Bool? = nil
    var autoRetried: Bool? = nil
    /// 当前平滑下载速度（字节/秒）与预计剩余秒数；仅运行中有效。
    var speedBytesPerSecond: Double? = nil
    var etaSeconds: Double? = nil
    /// TurboDL 任务类型。
    var kind: Kind? = nil
    /// 原始解析条目，用于直链过期后重新解析。
    var sourceItem: ResolvedItem? = nil
    /// 当前活动连接数与本次任务峰值连接数（来自 TurboDL snapshot，仅用于诊断展示）。
    var activeConnections: Int? = nil
    var peakConnections: Int? = nil
    /// TurboDL 内部 task id（运行时映射，重启后重新提交）。
    var engineTaskId: UInt64? = nil
    /// 直链自动刷新次数，避免失败循环。
    var refreshAttempts: Int? = nil

    var progress: Double {
        guard totalBytes > 0 else { return state == .completed ? 1 : 0 }
        return min(1, max(0, Double(receivedBytes) / Double(totalBytes)))
    }
}

/// iOS 下载管理器：统一接入 TurboDL C++ 原生引擎（与 Android / Windows 同一数据面）。
/// 支持 HTTP/1.1-3、FTP、SFTP、HLS/DASH、ED2K、Metalink 与磁力/BT；分片并发强制 HTTP/1.1。
final class DownloadManager: NSObject, ObservableObject {
    @Published var records: [DownloadRecord] = []

    /// AppModel 注入：用于直链过期后通过 Go 解析器重新取链。
    var linkResolver: ((ResolvedItem) async throws -> LinkPayload)?

    private enum TD {
        static let abiVersion: UInt32 = 1
        static let ok: Int32 = 0
        static let stateQueued: UInt32 = 0
        static let stateProbing: UInt32 = 1
        static let stateTransferring: UInt32 = 2
        static let statePausing: UInt32 = 3
        static let statePaused: UInt32 = 4
        static let stateVerifying: UInt32 = 5
        static let stateCompleted: UInt32 = 6
        static let stateFailed: UInt32 = 7
        static let stateCancelled: UInt32 = 8
        static let commandPause: UInt32 = 1
        static let commandResume: UInt32 = 2
        static let commandCancel: UInt32 = 3
        static let errorNone: UInt32 = 0
        static let errorAuth: UInt32 = 12
        static let errorRateLimited: UInt32 = 9
        static let mediaProtocolAuto: UInt32 = 0
        static let maxManualConnections = 512
        static let mediaParallelSegments = 16
    }

    private struct SpeedState {
        var lastTime: CFAbsoluteTime
        var lastBytes: Int64
        var smoothed: Double
    }

    private var engine: OpaquePointer?
    private var pollTimer: Timer?
    private var lastPersistAt = Date.distantPast
    private var speedStates: [UUID: SpeedState] = [:]
    private var lastProgressLogAt: [UUID: Date] = [:]
    private var backgroundTask: UIBackgroundTaskIdentifier = .invalid
    private var pendingResume: Set<UUID> = []
    private var autoResumeOnForeground: Set<UUID> = []
    private var refreshing: Set<UUID> = []
    private var autoRefreshing: Set<UUID> = []
    private let fileManager = FileManager.default

    /// 与 Android `ProviderDownloadPolicy` 对齐的并发计算：
    /// 全局「自动」(0) 按网盘默认；手动全局值受分网盘安全封顶约束（可关）；
    /// 单个网盘可自定义 1–512 或设为跟随全局；叠加按来源落盘的限流退让档位。
    /// 每次入队/提交时实时读取设置。
    private func connectionCount(for platform: String, url: String = "") -> Int {
        let key = ProviderConcurrencyPolicy.sourceKey(platform: platform, url: url)
        let failures = key.map { RateLimitBackoffStore.failures(sourceKey: $0) } ?? 0
        var conns = ProviderConcurrencyPolicy.effectiveConnections(
            platform: key ?? ProviderConcurrencyPolicy.normalizedPlatform(platform),
            globalThreads: UserDefaults.standard.integer(forKey: ProviderConcurrencySettings.globalThreadsKey),
            safeCapEnabled: ProviderConcurrencySettings.safeCapEnabled(),
            overrides: ProviderConcurrencySettings.overrides(),
            failures: failures
        )
        // 非严格限流来源在多次限流失败后同样逐轮减半（与 Android 调用侧对齐）
        if failures > 0, let key, let profile = ProviderConcurrencyPolicy.provider(for: key), !profile.strictThrottle {
            conns = max(1, conns >> min(failures, 3))
        }
        return conns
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

    private var checkpointDirectory: URL {
        let dir = supportDirectory.appendingPathComponent("turbodl", isDirectory: true)
        if !fileManager.fileExists(atPath: dir.path) {
            try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    private var stateURL: URL {
        supportDirectory.appendingPathComponent("downloads.json")
    }

    override init() {
        super.init()
        load()
        ShiyunLog.logLaunch()
        ensureEngine()
        recoverInterruptedTasks()
        startPollTimer()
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
        ShiyunLog.write("turbodl init ok=\(engine != nil) downloads=\(records.count)")
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
        pollTimer?.invalidate()
        if let engine {
            td_engine_destroy(engine)
        }
    }

    func localURL(for record: DownloadRecord) -> URL? {
        let name = record.destinationName ?? record.name
        let url = downloadsDirectory.appendingPathComponent(name)
        return fileManager.fileExists(atPath: url.path) ? url : nil
    }

    // MARK: - Public API

    @discardableResult
    func enqueue(
        name: String,
        platform: String,
        directURL: String,
        headers: [String: String]?,
        expectedSize: Int64 = 0,
        isHls: Bool = false,
        sourceItem: ResolvedItem? = nil
    ) -> UUID? {
        guard let url = URL(string: directURL), !directURL.isEmpty else { return nil }
        let isTorrent = platform.lowercased() == "magnet" || directURL.lowercased().hasPrefix("magnet:")
        var safe = uniqueFileName(sanitize(name))
        if isHls {
            let ns = safe as NSString
            let ext = ns.pathExtension.lowercased()
            if ["m3u8", "mpd"].contains(ext) {
                safe = ns.deletingPathExtension + ".mp4"
            } else if !["mp4", "mov", "m4v"].contains(ext) {
                safe += ".mp4"
            }
        }
        var record = DownloadRecord(name: safe, platform: platform, directURL: url.absoluteString, headers: headers)
        record.state = .queued
        record.destinationName = safe
        record.isHls = isHls
        record.kind = isTorrent ? .torrent : (isHls ? .media : .http)
        record.sourceItem = sourceItem
        if expectedSize > 0 && !isHls && !isTorrent {
            record.totalBytes = expectedSize
        }
        if isTorrent {
            record.segmentCount = 1
        } else {
            record.segmentCount = connectionCount(for: platform, url: directURL)
        }
        records.insert(record, at: 0)
        ShiyunLog.info("download", "enqueue name=\(record.name) platform=\(platform) host=\(URL(string: directURL)?.host ?? "-") expectedSize=\(expectedSize) segments=\(record.segmentCount ?? 1) kind=\(record.kind?.rawValue ?? "http") headers=\(headers?.keys.sorted().joined(separator: ",") ?? "-")")
        persist()
        startTask(id: record.id)
        return record.id
    }

    /// 为连接数诊断获取任务的最新直链：优先用当前登录账号重新解析（避免过期直链），
    /// 失败时退回任务里保存的直链。只读，不改写任务状态。
    @MainActor
    func freshProbeTarget(for id: UUID) async -> SpeedProbeTarget? {
        guard let record = records.first(where: { $0.id == id }) else { return nil }
        var url = record.directURL
        var headers = record.headers ?? [:]
        if let item = record.sourceItem, let resolver = linkResolver {
            if let link = try? await resolver(item), !link.url.isEmpty {
                url = link.url
                headers = link.headers ?? headers
            }
        }
        guard !url.isEmpty, URL(string: url) != nil else { return nil }
        return SpeedProbeTarget(
            name: record.name,
            platform: record.platform,
            url: url,
            headers: headers,
            knownSize: record.totalBytes
        )
    }

    func pause(_ id: UUID) {
        guard let index = records.firstIndex(where: { $0.id == id }) else { return }
        autoResumeOnForeground.remove(id)
        pendingResume.remove(id)
        if let tid = records[index].engineTaskId, let engine {
            _ = td_task_control(engine, tid, TD.commandPause)
        }
        records[index].state = .paused
        records[index].speedBytesPerSecond = nil
        records[index].etaSeconds = nil
        speedStates.removeValue(forKey: id)
        ShiyunLog.info("download", "pause id=\(id.uuidString) received=\(records[index].receivedBytes)")
        persist()
        updateBackgroundTask()
    }

    func resume(_ id: UUID) {
        guard let index = records.firstIndex(where: { $0.id == id }) else { return }
        if records[index].state == .completed { return }
        autoResumeOnForeground.remove(id)
        guard let engine else {
            startTask(id: id)
            return
        }
        if let tid = records[index].engineTaskId {
            let rc = td_task_control(engine, tid, TD.commandResume)
            if rc == TD.ok {
                records[index].state = .running
                records[index].error = nil
                resetSpeed(for: id, index: index)
                pendingResume.remove(id)
                ShiyunLog.info("download", "resume id=\(id.uuidString) received=\(records[index].receivedBytes)")
                persist()
                updateBackgroundTask()
            } else {
                // 引擎还在 PAUSING，稍后由轮询重试。
                pendingResume.insert(id)
                records[index].state = .queued
                records[index].error = nil
                persist()
            }
            return
        }
        records[index].state = .queued
        records[index].error = nil
        records[index].engineTaskId = nil
        startTask(id: id)
    }

    func retry(_ id: UUID) {
        guard let index = records.firstIndex(where: { $0.id == id }) else { return }
        autoResumeOnForeground.remove(id)
        if records[index].kind != .torrent, records[index].sourceItem != nil, linkResolver != nil {
            Task { @MainActor in
                _ = await self.refreshSource(for: id)
                self.resume(id)
            }
            return
        }
        resume(id)
    }

    func remove(_ id: UUID) {
        if let index = records.firstIndex(where: { $0.id == id }),
           let tid = records[index].engineTaskId, let engine {
            let state = records[index].state
            if state == .completed || state == .failed {
                // 终态任务不能再 cancel（引擎返回 busy），直接回收引擎任务表项，
                // 避免旧任务 ID 残留；同时绝不能拿它去取消别的运行中任务。
                _ = td_task_forget(engine, tid)
            } else {
                _ = td_task_control(engine, tid, TD.commandCancel)
                // 引擎任务进入 CANCELLED 后才能 forget；若此刻仍忙，pollEngine 会兜底回收。
                _ = td_task_forget(engine, tid)
            }
        }
        speedStates.removeValue(forKey: id)
        pendingResume.remove(id)
        autoResumeOnForeground.remove(id)
        refreshing.remove(id)
        autoRefreshing.remove(id)
        if let index = records.firstIndex(where: { $0.id == id }) {
            records.remove(at: index)
            persist()
        }
        updateBackgroundTask()
    }

    private func updateBackgroundTask() {
        let active = records.contains { $0.state == .running || $0.state == .queued }
        if active && backgroundTask == .invalid {
            backgroundTask = UIApplication.shared.beginBackgroundTask(withName: "Shiyun Download") { [weak self] in
                guard let self else { return }
                if self.backgroundTask != .invalid {
                    UIApplication.shared.endBackgroundTask(self.backgroundTask)
                    self.backgroundTask = .invalid
                }
            }
            ShiyunLog.info("download", "begin background task")
        } else if !active && backgroundTask != .invalid {
            UIApplication.shared.endBackgroundTask(backgroundTask)
            backgroundTask = .invalid
            ShiyunLog.info("download", "end background task")
        }
    }

    // MARK: - Engine lifecycle

    private func ensureEngine() {
        guard engine == nil else { return }
        let dir = checkpointDirectory
        var options = td_engine_options()
        options.struct_size = UInt32(MemoryLayout<td_engine_options>.size)
        options.abi_version = TD.abiVersion
        let dirPtr = strdup(dir.path)
        options.checkpoint_directory = dirPtr.map { UnsafePointer($0) }
        options.max_active_tasks = UInt32(DownloadSettings.maxActiveTasks)
        options.max_total_connections = 512
        options.buffer_budget_bytes = 128 * 1024 * 1024
        options.flags = 0
        options.reserved = 0
        options.global_speed_limit_bytes_per_second = DownloadSettings.speedLimitBytesPerSecond
        var created: OpaquePointer?
        let rc = td_engine_create(&options, &created)
        if let dirPtr { free(dirPtr) }
        if rc == TD.ok {
            engine = created
        } else {
            ShiyunLog.write("td_engine_create failed rc=\(rc) error=\(lastEngineError())")
        }
    }

    private func forgetTerminalTask(_ taskId: UInt64) {
        guard let engine else { return }
        _ = td_task_forget(engine, taskId)
    }

    private func lastEngineError() -> String {
        guard let ptr = td_last_error() else { return "" }
        return String(cString: ptr)
    }

    private func startPollTimer() {
        pollTimer?.invalidate()
        let timer = Timer(timeInterval: 0.2, repeats: true) { [weak self] _ in
            self?.pollEngine()
        }
        RunLoop.main.add(timer, forMode: .common)
        pollTimer = timer
    }

    private func pollEngine() {
        guard let engine else { return }
        var events = [td_event](repeating: td_event(), count: 64)
        var count: UInt32 = 0
        let rc = events.withUnsafeMutableBufferPointer { buffer in
            td_engine_poll(engine, buffer.baseAddress, UInt32(buffer.count), &count)
        }
        if rc == TD.ok {
            for i in 0..<Int(count) {
                applySnapshot(events[i].snapshot)
            }
        }
        // 兜底查询未终态任务，保证进度与状态持续刷新。
        for index in records.indices {
            guard let tid = records[index].engineTaskId,
                  records[index].state == .running || records[index].state == .queued else { continue }
            var snapshot = td_snapshot()
            snapshot.struct_size = UInt32(MemoryLayout<td_snapshot>.size)
            snapshot.abi_version = TD.abiVersion
            if td_task_query(engine, tid, &snapshot) == TD.ok {
                applySnapshot(snapshot)
            }
        }
    }

    private func applySnapshot(_ snapshot: td_snapshot) {
        guard let index = records.firstIndex(where: { $0.engineTaskId == snapshot.task_id }) else {
            // 记录已删除的任务：终态后回收引擎任务表项。
            if snapshot.state == TD.stateCompleted || snapshot.state == TD.stateFailed || snapshot.state == TD.stateCancelled {
                forgetTerminalTask(snapshot.task_id)
            }
            return
        }
        let id = records[index].id
        let previousState = records[index].state
        let downloaded = Int64(max(0, snapshot.downloaded_bytes))
        let total = snapshot.total_bytes > 0 ? snapshot.total_bytes : records[index].totalBytes
        if total > 0 {
            records[index].totalBytes = total
        }
        records[index].receivedBytes = max(records[index].receivedBytes, downloaded)
        if records[index].totalBytes > 0 {
            records[index].receivedBytes = min(records[index].receivedBytes, records[index].totalBytes)
        }
        records[index].activeConnections = Int(snapshot.active_requests)
        records[index].peakConnections = max(records[index].peakConnections ?? 0, Int(snapshot.peak_active_requests))

        let engineState = snapshot.state
        if engineState == TD.statePaused {
            if pendingResume.contains(id), let engine, let tid = records[index].engineTaskId {
                if td_task_control(engine, tid, TD.commandResume) == TD.ok {
                    pendingResume.remove(id)
                    records[index].state = .running
                }
            } else if records[index].state != .paused {
                records[index].state = .paused
                clearSpeed(at: index)
            }
        } else if engineState == TD.stateCompleted {
            if previousState != .completed,
               let key = ProviderConcurrencyPolicy.sourceKey(
                   platform: records[index].platform,
                   url: records[index].directURL
               ) {
                RateLimitBackoffStore.clear(sourceKey: key)
            }
            records[index].state = .completed
            records[index].error = nil
            if records[index].totalBytes <= 0 {
                records[index].totalBytes = records[index].receivedBytes
            }
            if records[index].totalBytes > 0 {
                records[index].receivedBytes = records[index].totalBytes
            }
            clearSpeed(at: index)
        } else if engineState == TD.stateFailed || engineState == TD.stateCancelled {
            if autoRefreshing.contains(id) { return }
            if records[index].state != .paused {
                records[index].state = .failed
                records[index].error = describeFailure(snapshot)
                clearSpeed(at: index)
                let rateLimited = snapshot.error == TD.errorRateLimited ||
                    snapshot.http_status == 429 || snapshot.http_status == 503
                if rateLimited {
                    let key = ProviderConcurrencyPolicy.sourceKey(
                        platform: records[index].platform,
                        url: records[index].directURL
                    )
                    let failures = key.map { RateLimitBackoffStore.recordFailure(sourceKey: $0) } ?? 1
                    // 丢弃旧的原生任务句柄，重试时按退让后的低并发重新提交
                    if let tid = records[index].engineTaskId, let engine {
                        _ = td_task_control(engine, tid, TD.commandCancel)
                        _ = td_task_forget(engine, tid)
                    }
                    records[index].engineTaskId = nil
                    persist()
                    if failures <= 1 {
                        // 首次限流：按降低后的并发自动重提一次（与 Android rate_limit_retry 对齐）
                        records[index].state = .queued
                        records[index].error = nil
                        let retryId = id
                        DispatchQueue.main.async { [weak self] in
                            self?.startTask(id: retryId)
                        }
                    }
                } else if records[index].kind != .torrent,
                   shouldRefreshSource(snapshot),
                   (records[index].refreshAttempts ?? 0) < 1 {
                    records[index].refreshAttempts = (records[index].refreshAttempts ?? 0) + 1
                    autoRefreshing.insert(id)
                    Task { @MainActor in
                        _ = await self.refreshSource(for: id)
                        self.autoRefreshing.remove(id)
                        self.resume(id)
                    }
                }
            }
        } else if engineState == TD.stateQueued {
            if records[index].state != .paused {
                records[index].state = .queued
            }
        } else {
            // probing / transferring / verifying / pausing
            if records[index].state != .paused {
                records[index].state = .running
            }
            updateSpeed(for: id, index: index, received: records[index].receivedBytes)
        }

        if previousState != records[index].state {
            ShiyunLog.info("download", "state id=\(id.uuidString) \(previousState.rawValue)->\(records[index].state.rawValue) engineState=\(engineState) http=\(snapshot.http_status) err=\(snapshot.error) active=\(snapshot.active_requests) received=\(records[index].receivedBytes) total=\(records[index].totalBytes)")
            persist()
            updateBackgroundTask()
        } else if records[index].state == .running {
            maybePersistProgress()
            let now = Date()
            if let last = lastProgressLogAt[id], now.timeIntervalSince(last) < 2.0 {
                // 2 秒采样一次，避免进度回调刷屏
            } else {
                lastProgressLogAt[id] = now
                let speed = records[index].speedBytesPerSecond ?? 0
                ShiyunLog.debug("download", String(format: "progress id=%@ active=%u peak=%u received=%lld total=%lld speed=%.0fB/s engineState=%u", id.uuidString, snapshot.active_requests, snapshot.peak_active_requests, records[index].receivedBytes, records[index].totalBytes, speed, engineState))
            }
        }
    }

    private func shouldRefreshSource(_ snapshot: td_snapshot) -> Bool {
        if snapshot.error == TD.errorAuth { return true }
        return snapshot.http_status == 401 || snapshot.http_status == 403
    }

    private func describeFailure(_ snapshot: td_snapshot) -> String {
        let message = fixedCString(snapshot.message)
        if !message.isEmpty { return message }
        switch snapshot.error {
        case 1: return L10n.t("网络连接失败", "Network connection failed")
        case 2: return "HTTP \(snapshot.http_status)"
        case 3: return L10n.t("写入文件失败", "Failed to write file")
        case 4: return L10n.t("文件校验失败", "Integrity check failed")
        case 5: return L10n.t("远端文件已变化", "Remote file changed")
        case 9: return L10n.t("服务器限流，请稍后重试", "Rate limited by server")
        case 12: return L10n.t("下载链接已过期，请重试", "Download link expired")
        default: return L10n.t("下载失败（错误 \(snapshot.error)）", "Download failed (error \(snapshot.error))")
        }
    }

    // MARK: - Task submission

    private func startTask(id: UUID) {
        guard let index = records.firstIndex(where: { $0.id == id }) else { return }
        ensureEngine()
        guard let engine else {
            failTask(id: id, message: L10n.t("下载引擎初始化失败", "Download engine failed to start"))
            return
        }
        // 立刻应用最新的传输参数设置，不必重建引擎。
        _ = td_engine_set_max_active_tasks(engine, UInt32(DownloadSettings.maxActiveTasks))
        _ = td_engine_set_speed_limit(engine, DownloadSettings.speedLimitBytesPerSecond)
        let record = records[index]
        let taskId: UInt64
        let rc: Int32
        switch record.kind ?? .http {
        case .torrent:
            (rc, taskId) = submitTorrent(engine: engine, record: record)
        case .media:
            (rc, taskId) = submitMedia(engine: engine, record: record)
        case .http:
            (rc, taskId) = submitHTTP(engine: engine, record: record)
        }
        if rc == TD.ok {
            records[index].engineTaskId = taskId
            records[index].state = .running
            records[index].error = nil
            resetSpeed(for: id, index: index)
            ShiyunLog.info("download", "startTask id=\(id.uuidString) platform=\(record.platform) kind=\(record.kind?.rawValue ?? "http") taskId=\(taskId) connections=\(record.segmentCount ?? 1) windowMB=16 readTimeoutMs=30000 http=auto")
            persist()
            updateBackgroundTask()
        } else {
            let detail = lastEngineError()
            failTask(id: id, message: detail.isEmpty
                     ? L10n.t("提交下载任务失败（\(rc)）", "Failed to submit download task (\(rc))")
                     : detail)
        }
    }

    private func submitHTTP(engine: OpaquePointer, record: DownloadRecord) -> (Int32, UInt64) {
        guard let url = URL(string: record.directURL) else { return (1, 0) }
        let destination = downloadsDirectory.appendingPathComponent(record.destinationName ?? record.name).path
        let urlPtr = strdup(url.absoluteString)
        let destPtr = strdup(destination)
        let keyPtr = strdup(record.id.uuidString)
        defer {
            urlPtr.map { free($0) }
            destPtr.map { free($0) }
            keyPtr.map { free($0) }
        }

        var opts = td_task_options()
        opts.struct_size = UInt32(MemoryLayout<td_task_options>.size)
        opts.abi_version = TD.abiVersion
        opts.url = urlPtr.map { UnsafePointer($0) }
        opts.destination = destPtr.map { UnsafePointer($0) }
        opts.stable_key = keyPtr.map { UnsafePointer($0) }
        opts.connections = UInt32(max(1, connectionCount(for: record.platform, url: record.directURL)))
        // 与 Android 对齐：16MB 分片窗口、30 秒读超时、跳过临时文件最终哈希。
        opts.request_window_bytes = 16 * 1024 * 1024
        opts.connect_timeout_ms = 15_000
        opts.read_timeout_ms = 30_000
        opts.transfer_flags = (DownloadSettings.slowStart ? 64 : 0) | 4 // TransferSlowStart | TransferSkipFinalHash

        var headerPtrs: [UnsafeMutablePointer<CChar>] = []
        var headerArray: UnsafeMutablePointer<td_header>?
        let headers = record.headers ?? [:]
        if !headers.isEmpty {
            headerArray = .allocate(capacity: headers.count)
            for (i, pair) in headers.enumerated() {
                let namePtr = strdup(pair.key)
                let valuePtr = strdup(pair.value)
                if let namePtr { headerPtrs.append(namePtr) }
                if let valuePtr { headerPtrs.append(valuePtr) }
                var item = td_header()
                if let namePtr { item.name = UnsafePointer(namePtr) }
                if let valuePtr { item.value = UnsafePointer(valuePtr) }
                headerArray?[i] = item
            }
            if let headerArray {
                opts.headers = UnsafePointer(headerArray)
                opts.header_count = UInt32(headers.count)
            }
        }
        defer {
            headerArray?.deallocate()
            headerPtrs.forEach { free($0) }
        }

        let caPtr = currentCACertPointer()
        defer { if let caPtr { free(caPtr) } }
        var net = makeNetworkOptions(caPtr: caPtr)
        var policy = makePolicyOptions()
        var expected = record.totalBytes
        return withUnsafePointer(to: &net) { netPtr in
            withUnsafePointer(to: &policy) { policyPtr in
                opts.network = netPtr
                opts.policy = policyPtr
                if expected > 0 {
                    return withUnsafePointer(to: &expected) { expectedPtr in
                        opts.expected_size = expectedPtr
                        var taskId: UInt64 = 0
                        let rc = td_task_submit(engine, &opts, &taskId)
                        return (rc, taskId)
                    }
                }
                var taskId: UInt64 = 0
                let rc = td_task_submit(engine, &opts, &taskId)
                return (rc, taskId)
            }
        }
    }

    private func submitMedia(engine: OpaquePointer, record: DownloadRecord) -> (Int32, UInt64) {
        guard let url = URL(string: record.directURL) else { return (1, 0) }
        let destination = downloadsDirectory.appendingPathComponent(record.destinationName ?? record.name).path
        let urlPtr = strdup(url.absoluteString)
        let destPtr = strdup(destination)
        let keyPtr = strdup(record.id.uuidString)
        defer {
            urlPtr.map { free($0) }
            destPtr.map { free($0) }
            keyPtr.map { free($0) }
        }

        var transfer = td_task_options()
        transfer.struct_size = UInt32(MemoryLayout<td_task_options>.size)
        transfer.abi_version = TD.abiVersion
        transfer.url = urlPtr.map { UnsafePointer($0) }
        transfer.destination = destPtr.map { UnsafePointer($0) }
        transfer.stable_key = keyPtr.map { UnsafePointer($0) }
        let connections = max(1, min(TD.mediaParallelSegments, connectionCount(for: record.platform, url: record.directURL)))
        transfer.connections = UInt32(connections)
        transfer.request_window_bytes = 16 * 1024 * 1024
        transfer.connect_timeout_ms = 15_000
        transfer.read_timeout_ms = 30_000

        let caPtr = currentCACertPointer()
        defer { if let caPtr { free(caPtr) } }
        var net = makeNetworkOptions(caPtr: caPtr)
        var policy = makePolicyOptions()
        return withUnsafePointer(to: &net) { netPtr in
            withUnsafePointer(to: &policy) { policyPtr in
                transfer.network = netPtr
                transfer.policy = policyPtr
                return withUnsafePointer(to: &transfer) { transferPtr in
                    var media = td_media_options()
                    media.struct_size = UInt32(MemoryLayout<td_media_options>.size)
                    media.abi_version = TD.abiVersion
                    media.transfer = transferPtr
                    media.`protocol` = TD.mediaProtocolAuto
                    media.parallel_segments = UInt32(connections)
                    media.maximum_segment_bytes = 64 * 1024 * 1024
                    var taskId: UInt64 = 0
                    let rc = td_media_submit(engine, &media, &taskId)
                    return (rc, taskId)
                }
            }
        }
    }

    private func submitTorrent(engine: OpaquePointer, record: DownloadRecord) -> (Int32, UInt64) {
        let folderName = record.destinationName ?? record.name
        let dir = downloadsDirectory.appendingPathComponent(folderName, isDirectory: true)
        try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        let magnetPtr = strdup(record.directURL)
        let dirPtr = strdup(dir.path)
        let keyPtr = strdup(record.id.uuidString)
        defer {
            magnetPtr.map { free($0) }
            dirPtr.map { free($0) }
            keyPtr.map { free($0) }
        }

        var opts = td_torrent_options()
        opts.struct_size = UInt32(MemoryLayout<td_torrent_options>.size)
        opts.abi_version = TD.abiVersion
        opts.torrent_file_or_magnet = magnetPtr.map { UnsafePointer($0) }
        opts.destination_directory = dirPtr.map { UnsafePointer($0) }
        opts.stable_key = keyPtr.map { UnsafePointer($0) }
        opts.peer_limit = 100
        opts.seed_seconds = 0
        opts.selected_files = nil
        opts.selected_file_count = 0
        opts.reserved = 0
        var taskId: UInt64 = 0
        let rc = td_torrent_submit(engine, &opts, &taskId)
        return (rc, taskId)
    }

    private func currentCACertPointer() -> UnsafeMutablePointer<CChar>? {
        guard let caPath = Bundle.main.path(forResource: "cacert", ofType: "pem") else { return nil }
        return strdup(caPath)
    }

    private func makeNetworkOptions(caPtr: UnsafeMutablePointer<CChar>?) -> td_network_options {
        var net = td_network_options()
        net.struct_size = UInt32(MemoryLayout<td_network_options>.size)
        net.abi_version = TD.abiVersion
        // 与 Android 默认一致：AUTO（并发分片由引擎按 HTTP/1.1 调度）。
        net.http_version = 0
        net.reserved = 0
        net.ca_bundle = caPtr.map { UnsafePointer($0) }
        return net
    }

    private func makePolicyOptions() -> td_transfer_policy {
        var policy = td_transfer_policy()
        policy.struct_size = UInt32(MemoryLayout<td_transfer_policy>.size)
        policy.abi_version = TD.abiVersion
        policy.retry_count = UInt32(DownloadSettings.retryCount)
        // 0 = 不额外限制单 host 连接数（引擎默认上限 512），由任务 connections 控制。
        policy.max_connections_per_host = 0
        policy.cooldown_group = nil
        return policy
    }

    private func failTask(id: UUID, message: String) {
        guard let index = records.firstIndex(where: { $0.id == id }) else { return }
        records[index].state = .failed
        records[index].error = message
        clearSpeed(at: index)
        ShiyunLog.error("download", "fail id=\(id.uuidString) error=\(message)")
        persist()
    }

    // MARK: - Link refresh

    @MainActor
    private func refreshSource(for id: UUID) async -> Bool {
        guard !refreshing.contains(id),
              let index = records.firstIndex(where: { $0.id == id }),
              let item = records[index].sourceItem,
              let resolver = linkResolver else { return false }
        let recordId = records[index].id
        let engine = self.engine
        let tid = records[index].engineTaskId
        refreshing.insert(id)
        defer { refreshing.remove(id) }
        do {
            let link = try await resolver(item)
            let urlPtr = strdup(link.url)
            let keyPtr = strdup(recordId.uuidString)
            defer {
                urlPtr.map { free($0) }
                keyPtr.map { free($0) }
            }
            var headerPtrs: [UnsafeMutablePointer<CChar>] = []
            var headerArray: UnsafeMutablePointer<td_header>?
            let headers = link.headers ?? [:]
            if !headers.isEmpty {
                headerArray = .allocate(capacity: headers.count)
                for (i, pair) in headers.enumerated() {
                    let namePtr = strdup(pair.key)
                    let valuePtr = strdup(pair.value)
                    if let namePtr { headerPtrs.append(namePtr) }
                    if let valuePtr { headerPtrs.append(valuePtr) }
                    var item = td_header()
                    if let namePtr { item.name = UnsafePointer(namePtr) }
                    if let valuePtr { item.value = UnsafePointer(valuePtr) }
                    headerArray?[i] = item
                }
            }
            defer {
                headerArray?.deallocate()
                headerPtrs.forEach { free($0) }
            }
            var source = td_source_options()
            source.struct_size = UInt32(MemoryLayout<td_source_options>.size)
            source.abi_version = TD.abiVersion
            source.url = urlPtr.map { UnsafePointer($0) }
            if let headerArray {
                source.headers = UnsafePointer(headerArray)
                source.header_count = UInt32(headers.count)
            }
            source.representation_id = nil
            if let engine, let tid {
                let rc = td_task_replace_source(engine, tid, &source)
                guard rc == TD.ok else {
                    ShiyunLog.write("replace_source failed id=\(id.uuidString) rc=\(rc) error=\(lastEngineError())")
                    return false
                }
            }
            if let idx = records.firstIndex(where: { $0.id == id }) {
                records[idx].directURL = link.url
                records[idx].headers = link.headers
                records[idx].state = .queued
                records[idx].error = nil
            }
            ShiyunLog.write("replace_source ok id=\(id.uuidString)")
            persist()
            return true
        } catch {
            ShiyunLog.write("refresh source failed id=\(id.uuidString) error=\(ShiyunLog.describe(error))")
            return false
        }
    }

    // MARK: - Speed & progress

    private func resetSpeed(for id: UUID, index: Int) {
        speedStates[id] = SpeedState(
            lastTime: CFAbsoluteTimeGetCurrent(),
            lastBytes: records[index].receivedBytes,
            smoothed: 0
        )
        records[index].speedBytesPerSecond = nil
        records[index].etaSeconds = nil
    }

    private func clearSpeed(at index: Int) {
        speedStates.removeValue(forKey: records[index].id)
        records[index].speedBytesPerSecond = nil
        records[index].etaSeconds = nil
    }

    private func updateSpeed(for id: UUID, index: Int, received: Int64) {
        let now = CFAbsoluteTimeGetCurrent()
        guard var state = speedStates[id] else {
            speedStates[id] = SpeedState(lastTime: now, lastBytes: received, smoothed: 0)
            return
        }
        let dt = now - state.lastTime
        guard dt >= 0.25 else { return }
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

    // MARK: - Background lifecycle

    @objc private func appDidEnterBackground() {
        var changed = false
        for index in records.indices where records[index].state == .running {
            let id = records[index].id
            autoResumeOnForeground.insert(id)
            if let tid = records[index].engineTaskId, let engine {
                _ = td_task_control(engine, tid, TD.commandPause)
            }
            records[index].state = .paused
            clearSpeed(at: index)
            changed = true
        }
        if changed {
            persist()
        }
    }

    @objc private func appWillEnterForeground() {
        if let engine {
            _ = td_engine_network_changed(engine)
        }
        let ids = autoResumeOnForeground
        autoResumeOnForeground.removeAll()
        for id in ids {
            guard let index = records.firstIndex(where: { $0.id == id }),
                  records[index].state == .paused else { continue }
            resume(id)
        }
    }

    private func recoverInterruptedTasks() {
        var changed = false
        for index in records.indices {
            // 引擎每次启动都会重建，任务 ID 从 1 重新递增；历史记录里保存的
            // engineTaskId 已失效，若保留会与新任务 ID 撞车（删除旧任务时
            // 误取消正在下载的新任务）。启动时统一清空，重试/恢复时重新提交。
            if records[index].engineTaskId != nil {
                records[index].engineTaskId = nil
                changed = true
            }
            let state = records[index].state
            if state == .running || state == .queued {
                records[index].state = .paused
                records[index].error = nil
                records[index].speedBytesPerSecond = nil
                records[index].etaSeconds = nil
                if records[index].destinationName == nil {
                    records[index].destinationName = records[index].name
                }
                changed = true
            }
        }
        if changed {
            persist()
        }
        ShiyunLog.write("recovered records count=\(records.count)")
    }

    // MARK: - Persistence

    private func maybePersistProgress() {
        let now = Date()
        guard now.timeIntervalSince(lastPersistAt) >= 2 else { return }
        lastPersistAt = now
        persist()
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
        records = list
    }

    // MARK: - Helpers

    private func fixedCString<T>(_ value: T) -> String {
        var copy = value
        return withUnsafeBytes(of: &copy) { raw in
            guard let base = raw.bindMemory(to: CChar.self).baseAddress else { return "" }
            return String(cString: base)
        }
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
}
