import Foundation
import UIKit
import SwiftUI
import Combine
import CTurboDL

/// 连接数诊断用的测速目标（只保留完成一次本地测速所需的字段）。
struct SpeedProbeTarget: Sendable {
    let name: String
    let platform: String
    let url: String
    let headers: [String: String]
    let knownSize: Int64
}

/// 单档测速结果。
struct SpeedProbeTier: Sendable {
    let connections: Int
    let mibPerSec: Double?
    let peakActive: UInt32
    let httpStatus: UInt32
    let completed: Bool
    let error: String?
    let note: String
}

/// 一次连接的诊断输出：可读报告 + 落盘文件（供分享）。
struct SpeedProbeReport: Sendable {
    let text: String
    let fileURL: URL?
}

/// iOS 连接数诊断：复用 TurboDL C-ABI 原生引擎，对同一个下载任务按 1–512
/// 连接逐档测一段稳定时间的吞吐，用来判断服务端是「每连接限速」「账号/IP 聚合限速」
/// 还是「对高并发有惩罚」。
///
/// 与 Android 的 `diagnoseConnections`、Windows 的 `speedprobe` 同口径：
/// 每档独立引擎 + 独立临时目录，测完即取消并删除临时文件，不改动现有下载任务。
enum SpeedProbeEngine {
    private enum TD {
        static let abiVersion: UInt32 = 1
        static let ok: Int32 = 0
        static let stateTransferring: UInt32 = 2
        static let stateCompleted: UInt32 = 6
        static let stateFailed: UInt32 = 7
        static let stateCancelled: UInt32 = 8
        static let commandCancel: UInt32 = 3
    }

    static let defaultTiers: [Int] = [1, 4, 8, 16, 32, 64, 128, 256, 512]
    static let defaultWarmupMs: Int = 3_000
    static let defaultWindowMs: Int = 12_000

    // MARK: - Public sweep

    static func sweep(
        target: SpeedProbeTarget,
        tiers: [Int] = defaultTiers,
        warmupMs: Int = defaultWarmupMs,
        windowMs: Int = defaultWindowMs,
        onProgress: @escaping (String) -> Void
    ) async -> SpeedProbeReport {
        onProgress("准备诊断：\(target.platform) · \(target.name)")
        let root = workRoot()
        try? FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)

        var results: [SpeedProbeTier] = []
        for (index, connections) in tiers.enumerated() {
            if Task.isCancelled { break }
            onProgress("运行中 \(index + 1)/\(tiers.count)：\(connections) 连接…")
            let result = await measureTier(
                target: target,
                connections: connections,
                warmupMs: warmupMs,
                windowMs: windowMs,
                root: root
            )
            results.append(result)
        }
        try? FileManager.default.removeItem(at: root)

        let text = formatReport(
            target: target,
            tiers: tiers,
            warmupMs: warmupMs,
            windowMs: windowMs,
            results: results
        )
        let fileURL = writeReport(text)
        if FileManager.default.fileExists(atPath: fileURL?.path ?? "") {
            ShiyunLog.write("speedProbe done tiers=\(tiers.count) results=\(results.count)")
        }
        return SpeedProbeReport(text: text, fileURL: fileURL)
    }

    // MARK: - One tier

    private static func measureTier(
        target: SpeedProbeTarget,
        connections: Int,
        warmupMs: Int,
        windowMs: Int,
        root: URL
    ) async -> SpeedProbeTier {
        let fm = FileManager.default
        let tierDir = root.appendingPathComponent("tier-\(connections)-\(UUID().uuidString)", isDirectory: true)
        let cpDir = tierDir.appendingPathComponent("cp", isDirectory: true)
        let dest = tierDir.appendingPathComponent("probe.bin")
        try? fm.createDirectory(at: cpDir, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: tierDir) }

        guard let engine = createEngine(checkpointDir: cpDir.path) else {
            return SpeedProbeTier(
                connections: connections, mibPerSec: nil, peakActive: 0, httpStatus: 0,
                completed: false, error: "引擎初始化失败：\(lastError())", note: ""
            )
        }
        defer { td_engine_destroy(engine) }

        let (rc, taskId) = submit(
            engine: engine,
            target: target,
            destination: dest.path,
            connections: connections,
            stableKey: "speedprobe-\(connections)-\(UUID().uuidString)"
        )
        guard rc == TD.ok else {
            ShiyunLog.error("probe", "tier \(connections) submit failed rc=\(rc) err=\(lastError())")
            return SpeedProbeTier(
                connections: connections, mibPerSec: nil, peakActive: 0, httpStatus: 0,
                completed: false, error: "提交任务失败(\(rc))：\(lastError())", note: ""
            )
        }
        ShiyunLog.info("probe", "tier \(connections) submit ok task=\(taskId) host=\(URL(string: target.url)?.host ?? "-") knownSize=\(target.knownSize) headers=\(target.headers.keys.sorted().joined(separator: ","))")

        var lastSnap = td_snapshot()
        var transferStart: Date?
        var measureStart: Date?
        var measureStartBytes: UInt64 = 0
        var peakActive: UInt32 = 0
        var completed = false
        var failure: String?
        var note = ""
        let startedAt = Date()
        let maxWaitMs = warmupMs + windowMs + 45_000

        while true {
            if Task.isCancelled {
                failure = "已取消"
                break
            }
            drainEvents(engine: engine)

            var snap = td_snapshot()
            snap.struct_size = UInt32(MemoryLayout<td_snapshot>.size)
            snap.abi_version = TD.abiVersion
            let qrc = td_task_query(engine, taskId, &snap)
            if qrc != TD.ok {
                failure = "查询任务失败(\(qrc))"
                break
            }
            lastSnap = snap
            let now = Date()

            if snap.state == TD.stateTransferring, transferStart == nil {
                transferStart = now
            }
            if let ts = transferStart, measureStart == nil,
               now.timeIntervalSince(ts) * 1000 >= Double(warmupMs) {
                measureStart = now
                measureStartBytes = snap.downloaded_bytes
            }
            if measureStart != nil, snap.state == TD.stateTransferring {
                peakActive = max(peakActive, snap.active_requests)
            }
            if snap.state == TD.stateCompleted {
                completed = true
                break
            }
            if snap.state == TD.stateFailed || snap.state == TD.stateCancelled {
                let msg = fixedCString(snap.message)
                failure = "state=\(snap.state) http=\(snap.http_status)" + (msg.isEmpty ? "" : " msg=\(msg)")
                break
            }
            if let ms = measureStart, now.timeIntervalSince(ms) * 1000 >= Double(windowMs) {
                break
            }
            if now.timeIntervalSince(startedAt) * 1000 >= Double(maxWaitMs) {
                let msg = fixedCString(snap.message)
                failure = "超过最长等待时间，已中止（state=\(lastSnap.state) http=\(lastSnap.http_status)" + (msg.isEmpty ? "" : " msg=\(msg)") + "）"
                ShiyunLog.warn("probe", "tier \(connections) timeout state=\(lastSnap.state) http=\(lastSnap.http_status) active=\(lastSnap.active_requests) received=\(lastSnap.downloaded_bytes) msg=\(msg)")
                break
            }
            try? await Task.sleep(nanoseconds: 200_000_000)
        }

        var windowBytes: UInt64 = 0
        var windowSeconds = 0.0
        if let ms = measureStart {
            windowSeconds = max(0.1, Date().timeIntervalSince(ms))
            if lastSnap.downloaded_bytes >= measureStartBytes {
                windowBytes = lastSnap.downloaded_bytes - measureStartBytes
            }
        } else if completed {
            let base = transferStart ?? startedAt
            windowSeconds = max(0.1, Date().timeIntervalSince(base))
            windowBytes = lastSnap.downloaded_bytes
            note = transferStart == nil ? "completed_before_window" : "completed_during_warmup"
        } else if let ts = transferStart {
            windowSeconds = max(0.1, Date().timeIntervalSince(ts))
            windowBytes = lastSnap.downloaded_bytes
        }

        if !completed {
            _ = td_task_control(engine, taskId, TD.commandCancel)
            for _ in 0..<10 {
                drainEvents(engine: engine)
                var snap = td_snapshot()
                snap.struct_size = UInt32(MemoryLayout<td_snapshot>.size)
                snap.abi_version = TD.abiVersion
                if td_task_query(engine, taskId, &snap) != TD.ok { break }
                if snap.state == TD.stateCancelled || snap.state == TD.stateFailed || snap.state == TD.stateCompleted { break }
                try? await Task.sleep(nanoseconds: 80_000_000)
            }
        }

        let speed: Double? = windowSeconds > 0 && windowBytes > 0
            ? Double(windowBytes) / 1_048_576.0 / windowSeconds
            : nil
        ShiyunLog.info("probe", String(format: "tier %d result speed=%@ MiB/s peak=%u http=%u completed=%d err=%@", connections, speed.map { String(format: "%.2f", $0) } ?? "nil", peakActive, lastSnap.http_status, completed ? 1 : 0, failure ?? "-"))
        return SpeedProbeTier(
            connections: connections,
            mibPerSec: speed,
            peakActive: peakActive,
            httpStatus: lastSnap.http_status,
            completed: completed,
            error: failure,
            note: note
        )
    }

    // MARK: - C bridge

    private static func createEngine(checkpointDir: String) -> OpaquePointer? {
        var options = td_engine_options()
        options.struct_size = UInt32(MemoryLayout<td_engine_options>.size)
        options.abi_version = TD.abiVersion
        let dirPtr = strdup(checkpointDir)
        options.checkpoint_directory = dirPtr.map { UnsafePointer($0) }
        defer { dirPtr.map { free($0) } }
        options.max_active_tasks = 1
        options.max_total_connections = 512
        options.buffer_budget_bytes = 64 * 1024 * 1024
        options.flags = 0
        options.reserved = 0
        options.global_speed_limit_bytes_per_second = 0

        var created: OpaquePointer?
        let rc = td_engine_create(&options, &created)
        return rc == TD.ok ? created : nil
    }

    private static func submit(
        engine: OpaquePointer,
        target: SpeedProbeTarget,
        destination: String,
        connections: Int,
        stableKey: String
    ) -> (Int32, UInt64) {
        let urlPtr = strdup(target.url)
        let destPtr = strdup(destination)
        let keyPtr = strdup(stableKey)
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
        opts.connections = UInt32(max(1, min(512, connections)))
        opts.request_window_bytes = 16 * 1024 * 1024
        opts.connect_timeout_ms = 15_000
        opts.read_timeout_ms = 60_000
        // Skip final hash for the temporary probe file; expected_size lets the engine
        // skip the probing round-trip on providers that throttle HEAD/probe requests.
        opts.transfer_flags = 4

        var headerPtrs: [UnsafeMutablePointer<CChar>] = []
        var headerArray: UnsafeMutablePointer<td_header>?
        if !target.headers.isEmpty {
            headerArray = .allocate(capacity: target.headers.count)
            for (i, pair) in target.headers.enumerated() {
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
                opts.header_count = UInt32(target.headers.count)
            }
        }
        defer {
            headerArray?.deallocate()
            headerPtrs.forEach { free($0) }
        }

        var caPtr: UnsafeMutablePointer<CChar>? = nil
        if let caPath = Bundle.main.path(forResource: "cacert", ofType: "pem") {
            caPtr = strdup(caPath)
        }
        defer { caPtr.map { free($0) } }

        var net = td_network_options()
        net.struct_size = UInt32(MemoryLayout<td_network_options>.size)
        net.abi_version = TD.abiVersion
        net.http_version = 1 // 分片并发走 HTTP/1.1，避免 HTTP/2 复用成单连接
        net.reserved = 0
        net.ca_bundle = caPtr.map { UnsafePointer($0) }

        var policy = td_transfer_policy()
        policy.struct_size = UInt32(MemoryLayout<td_transfer_policy>.size)
        policy.abi_version = TD.abiVersion
        policy.retry_count = 2
        policy.max_connections_per_host = 0
        policy.cooldown_group = nil

        var expected = target.knownSize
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

    private static func drainEvents(engine: OpaquePointer) {
        var events = [td_event](repeating: td_event(), count: 64)
        var count: UInt32 = 0
        _ = events.withUnsafeMutableBufferPointer { buffer in
            td_engine_poll(engine, buffer.baseAddress, UInt32(buffer.count), &count)
        }
    }

    private static func lastError() -> String {
        guard let ptr = td_last_error() else { return "" }
        return String(cString: ptr)
    }

    private static func fixedCString<T>(_ value: T) -> String {
        var copy = value
        return withUnsafeBytes(of: &copy) { raw in
            guard let base = raw.bindMemory(to: CChar.self).baseAddress else { return "" }
            return String(cString: base)
        }
    }

    // MARK: - Report

    private static func formatReport(
        target: SpeedProbeTarget,
        tiers: [Int],
        warmupMs: Int,
        windowMs: Int,
        results: [SpeedProbeTier]
    ) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        let host = URL(string: target.url)?.host ?? "-"

        var lines: [String] = []
        lines.append(L10n.t("拾云 · 连接数诊断", "Shiyun · Connection sweep"))
        lines.append(L10n.t("时间：\(formatter.string(from: Date()))", "Time: \(formatter.string(from: Date()))"))
        lines.append(L10n.t("任务：\(target.name)", "Task: \(target.name)"))
        lines.append(L10n.t("平台：\(target.platform)  主机：\(host)", "Platform: \(target.platform)  Host: \(host)"))
        if target.knownSize > 0 {
            lines.append(L10n.t("文件大小：\(target.knownSize / 1_048_576) MB", "File size: \(target.knownSize / 1_048_576) MB"))
            if target.knownSize < 64 * 1_048_576 {
                lines.append(L10n.t("⚠ 文件较小，可能在窗口内下完导致数据不可比；建议用 ≥200MB 的文件复测。", "⚠ Small file may finish within the window; use a ≥200 MB file for reliable results."))
            }
        }
        lines.append(L10n.t(
            "档位：\(tiers.map(String.init).joined(separator: " / ")) 连接 · 预热 \(warmupMs / 1000)s · 每档测 \(windowMs / 1000)s",
            "Tiers: \(tiers.map(String.init).joined(separator: " / ")) connections · warmup \(warmupMs / 1000)s · window \(windowMs / 1000)s"
        ))
        lines.append("")

        for r in results {
            let head = String(format: "%3d 连接", r.connections)
            if let speed = r.mibPerSec {
                var line = String(format: "%@：%7.2f MiB/s  活跃峰值 %u", head, speed, r.peakActive)
                if r.completed { line += L10n.t("  (已完成)", "  (completed)") }
                if !r.note.isEmpty { line += "  [\(r.note)]" }
                lines.append(line)
            } else {
                let detail = r.error ?? L10n.t("没有得到有效速度", "no valid speed")
                lines.append("\(head)：❌ \(detail)")
            }
        }
        lines.append("")
        lines.append(verdict(results))
        return lines.joined(separator: "\n")
    }

    private static func verdict(_ results: [SpeedProbeTier]) -> String {
        let ok = results.compactMap { r -> (Int, Double)? in
            guard let s = r.mibPerSec, s > 0 else { return nil }
            return (r.connections, s)
        }
        guard let best = ok.max(by: { $0.1 < $1.1 }) else {
            return L10n.t(
                "结论：没有测出有效速度。先检查链接是否过期/账号是否登录，或换一个 ≥200MB 的文件再测。",
                "Verdict: no valid speed. Check whether the link expired or the account is signed in, or retry with a ≥200 MB file."
            )
        }
        guard ok.count >= 2, let minSpeed = ok.map({ $0.1 }).min(), minSpeed > 0 else {
            return L10n.t("结论：样本不足，无法判断限速模型。", "Verdict: not enough samples to identify the throttle model.")
        }
        let maxSpeed = best.1
        let highest = ok.max(by: { $0.0 < $1.0 }) ?? best
        if maxSpeed / minSpeed < 1.25 {
            return L10n.t(
                "结论：各档位基本持平（最快 \(String(format: "%.2f", maxSpeed)) MiB/s）——更像账号/IP/平台聚合限速。增加连接无效，提速只能靠官方权益、会员账号或换限速更宽松的网盘。",
                "Verdict: speed is flat across tiers (best \(String(format: "%.2f", maxSpeed)) MiB/s) — likely per-account/IP/platform throttling. More connections won't help; use official benefits, a VIP account, or a less throttled drive."
            )
        }
        if best.0 < highest.0, best.1 > highest.1 * 1.2 {
            return L10n.t(
                "结论：先升后降——服务端对高并发有惩罚。建议取峰值档位 \(best.0) 连接（\(String(format: "%.2f", best.1)) MiB/s），不要盲目拉高。",
                "Verdict: speed rises then drops — the server penalizes high concurrency. Use the peak tier \(best.0) connections (\(String(format: "%.2f", best.1)) MiB/s) instead of pushing higher."
            )
        }
        return L10n.t(
            "结论：吞吐随连接数上升（最快 \(best.0) 连接，\(String(format: "%.2f", best.1)) MiB/s）——存在每连接限速，可适当提高该网盘的默认并发；注意 429/风控，建议留余量。",
            "Verdict: throughput grows with connections (best \(best.0) connections, \(String(format: "%.2f", best.1)) MiB/s) — per-connection throttling. You can raise this provider's default concurrency with some headroom for 429/risk control."
        )
    }

    private static func workRoot() -> URL {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return support
            .appendingPathComponent("Shiyun", isDirectory: true)
            .appendingPathComponent("speedprobe", isDirectory: true)
    }

    private static func writeReport(_ text: String) -> URL? {
        let fm = FileManager.default
        guard let support = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else { return nil }
        let dir = support
            .appendingPathComponent("Shiyun", isDirectory: true)
            .appendingPathComponent("diagnostics", isDirectory: true)
        do {
            try fm.createDirectory(at: dir, withIntermediateDirectories: true)
            let url = dir.appendingPathComponent("conn-sweep-\(Int(Date().timeIntervalSince1970)).txt")
            try text.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            ShiyunLog.write("speedProbe write report failed: \(ShiyunLog.describe(error))")
            return nil
        }
    }
}

final class SpeedProbeRunner: ObservableObject {
    @Published var running = false
    @Published var status = ""
    @Published var report = ""
    @Published var reportURL: URL?

    private var job: Task<Void, Never>?

    func start(
        target: SpeedProbeTarget,
        tiers: [Int] = SpeedProbeEngine.defaultTiers,
        warmupMs: Int = SpeedProbeEngine.defaultWarmupMs,
        windowMs: Int = SpeedProbeEngine.defaultWindowMs
    ) {
        job?.cancel()
        running = true
        report = ""
        reportURL = nil
        status = L10n.t("准备测速…", "Preparing…")
        job = Task { @MainActor [weak self] in
            guard let self else { return }
            let result = await SpeedProbeEngine.sweep(
                target: target,
                tiers: tiers,
                warmupMs: warmupMs,
                windowMs: windowMs
            ) { [weak self] message in
                Task { @MainActor in
                    self?.status = message
                }
            }
            if Task.isCancelled {
                self.running = false
                self.status = L10n.t("已取消", "Cancelled")
                return
            }
            self.running = false
            self.status = L10n.t("诊断完成", "Done")
            self.report = result.text
            self.reportURL = result.fileURL
        }
    }

    func cancel() {
        job?.cancel()
        status = L10n.t("已取消", "Cancelled")
        running = false
    }
}


/// iOS 连接数诊断界面：选一个已有下载任务，按档位扫描吞吐并给出判读。
struct SpeedProbeView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @StateObject private var runner = SpeedProbeRunner()
    @State private var selectedId: UUID?
    @State private var showShare = false

    private var candidates: [DownloadRecord] {
        model.downloads.records.filter { record in
            (record.kind ?? .http) == .http && !(record.isHls ?? false) && !record.directURL.isEmpty && record.platform.lowercased() != "magnet"
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(L10n.t("连接数诊断", "Connection diagnostics"))
                    .font(.headline)
                Spacer()
                Button(L10n.t("关闭", "Close")) { dismiss() }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(L10n.t(
                        "选一个已添加的下载任务（建议 ≥200MB、非 HLS），用当前登录账号按 1–512 连接逐档测速。每档独立临时文件，测完自动删除，不影响原任务。",
                        "Pick an existing download task (≥200 MB, non-HLS). It tests 1–512 connections with the current account. Each tier uses a temporary file that is deleted afterwards; your tasks are untouched."
                    ))
                    .font(.footnote)
                    .foregroundColor(.secondary)

                    if candidates.isEmpty {
                        Text(L10n.t(
                            "暂无可用的 HTTP 下载任务。请先在解析页添加一个较大的文件到下载队列，再回来诊断。",
                            "No HTTP download task yet. Add a large file to the download queue first, then come back."
                        ))
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    } else {
                        Text(L10n.t("选择测速任务", "Choose a task"))
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        VStack(spacing: 8) {
                            ForEach(Array(candidates.prefix(12)), id: \.id) { record in
                                Button {
                                    selectedId = record.id
                                } label: {
                                    HStack(spacing: 10) {
                                        Image(systemName: selectedId == record.id ? "checkmark.circle.fill" : "circle")
                                            .foregroundColor(selectedId == record.id ? .accentColor : .secondary)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(record.name)
                                                .font(.subheadline)
                                                .foregroundColor(.primary)
                                                .lineLimit(1)
                                            Text("\(record.platform) · \(sizeLabel(record.totalBytes))")
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                        }
                                        Spacer()
                                    }
                                    .padding(10)
                                    .background(Color(UIColor.secondarySystemBackground))
                                    .cornerRadius(10)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    if runner.running {
                        HStack(spacing: 10) {
                            ProgressView()
                            Text(runner.status)
                                .font(.footnote)
                                .foregroundColor(.secondary)
                        }
                        Button(L10n.t("取消", "Cancel")) { runner.cancel() }
                            .buttonStyle(.bordered)
                    } else {
                        Button {
                            start()
                        } label: {
                            Label(L10n.t("开始连接数诊断（1–512）", "Start connection sweep (1–512)"), systemImage: "speedometer")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(candidates.isEmpty)
                    }

                    if !runner.report.isEmpty {
                        HStack(spacing: 10) {
                            Button {
                                UIPasteboard.general.string = runner.report
                                model.showToast(L10n.t("已复制诊断结果", "Diagnostics copied"))
                            } label: {
                                Label(L10n.t("复制", "Copy"), systemImage: "doc.on.doc")
                            }
                            Button {
                                showShare = true
                            } label: {
                                Label(L10n.t("分享", "Share"), systemImage: "square.and.arrow.up")
                            }
                            Spacer()
                        }
                        .buttonStyle(.bordered)

                        Text(runner.report)
                            .font(.system(.caption, design: .monospaced))
                            .textSelection(.enabled)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(UIColor.secondarySystemBackground))
                            .cornerRadius(10)
                    }
                }
                .padding(16)
            }
        }
        .onAppear {
            if selectedId == nil {
                selectedId = candidates.first?.id
            }
        }
        .sheet(isPresented: $showShare) {
            if let url = runner.reportURL {
                ShareSheet(activityItems: [url])
            } else {
                ShareSheet(activityItems: [runner.report])
            }
        }
    }

    private func start() {
        guard let id = selectedId ?? candidates.first?.id else { return }
        Task { @MainActor in
            runner.status = L10n.t("正在获取最新直链…", "Resolving fresh link…")
            guard let target = await model.downloads.freshProbeTarget(for: id) else {
                runner.status = L10n.t("无法获取该任务的直链", "Could not resolve a link for this task")
                return
            }
            runner.start(target: target)
        }
    }

    private func sizeLabel(_ bytes: Int64) -> String {
        guard bytes > 0 else { return L10n.t("大小未知", "unknown size") }
        return String(format: "%.1f MB", Double(bytes) / 1_048_576.0)
    }
}
