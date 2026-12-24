import SwiftUI

struct TaskDetailSelection: Identifiable {
    let id: UUID
}

struct TaskDetailView: View {
    @ObservedObject var downloads: DownloadManager
    let recordID: UUID
    @Environment(\.dismiss) private var dismiss

    private var record: DownloadRecord? {
        downloads.records.first { $0.id == recordID }
    }

    var body: some View {
        if #available(iOS 16.0, *) {
            NavigationStack { content }
        } else {
            NavigationView { content }
                .navigationViewStyle(.stack)
        }
    }

    private var content: some View {
        Group {
            if let record {
                List {
                    Section(L10n.t("基本信息", "Overview")) {
                        infoRow(L10n.t("文件名", "File"), record.name)
                        infoRow(L10n.t("平台", "Platform"), Providers.name(for: record.platform))
                        infoRow(L10n.t("状态", "State"), stateLabel(record.state))
                        if record.totalBytes > 0 {
                            infoRow(L10n.t("进度", "Progress"), "\(Int(record.progress * 100))%")
                        }
                        infoRow(L10n.t("已下载", "Downloaded"), formatBytes(record.receivedBytes))
                        if record.totalBytes > 0 {
                            infoRow(L10n.t("文件大小", "Total size"), formatBytes(record.totalBytes))
                        }
                    }
                    Section(L10n.t("传输", "Transfer")) {
                        infoRow(L10n.t("配置连接数", "Configured connections"), "\(record.segmentCount ?? 1)")
                        infoRow(L10n.t("活动连接数", "Active connections"), record.activeConnections.map(String.init) ?? "—")
                        infoRow(L10n.t("峰值连接数", "Peak connections"), record.peakConnections.map(String.init) ?? "—")
                        infoRow(L10n.t("任务类型", "Task kind"), kindLabel(record))
                        if let speed = record.speedBytesPerSecond, speed > 0, record.state == .running {
                            infoRow(L10n.t("当前速度", "Speed"), formatSpeed(speed))
                            if let eta = record.etaSeconds, eta.isFinite, eta > 0 {
                                infoRow(L10n.t("剩余时间", "ETA"), formatETA(eta))
                            }
                        }
                        if let taskID = record.engineTaskId {
                            infoRow(L10n.t("引擎任务 ID", "Engine task ID"), "\(taskID)")
                        }
                        infoRow(L10n.t("直链主机", "Link host"), URL(string: record.directURL)?.host ?? "—")
                        if let headers = record.headers, !headers.isEmpty {
                            infoRow(L10n.t("请求头字段", "Header keys"), headers.keys.sorted().joined(separator: ", "))
                        }
                        infoRow(L10n.t("自动刷新次数", "Auto refreshes"), "\(record.refreshAttempts ?? 0)")
                    }
                    Section(L10n.t("保存与时间", "Storage & time")) {
                        infoRow(L10n.t("保存文件", "File name"), record.destinationName ?? record.name)
                        infoRow(L10n.t("创建时间", "Created"), Self.dateFormatter.string(from: record.createdAt))
                    }
                    if let error = record.error, !error.isEmpty {
                        Section(L10n.t("错误信息", "Error")) {
                            Text(error)
                                .font(.footnote)
                                .foregroundColor(ShiyunPalette.red)
                                .textSelection(.enabled)
                        }
                    }
                }
                .listStyle(.insetGrouped)
            } else {
                Text(L10n.t("任务已不存在", "Task no longer exists"))
                    .foregroundColor(.secondary)
            }
        }
        .navigationTitle(L10n.t("任务详情", "Task Details"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button(L10n.t("关闭", "Close")) { dismiss() }
            }
        }
    }

    private func infoRow(_ title: String, _ value: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(title)
                .font(.footnote)
                .foregroundColor(.secondary)
            Spacer(minLength: 8)
            Text(value)
                .font(.footnote)
                .multilineTextAlignment(.trailing)
                .textSelection(.enabled)
        }
    }

    private func stateLabel(_ state: DownloadRecord.State) -> String {
        switch state {
        case .queued: return L10n.t("排队中", "Queued")
        case .running: return L10n.t("下载中", "Downloading")
        case .paused: return L10n.t("已暂停", "Paused")
        case .completed: return L10n.t("已完成", "Completed")
        case .failed: return L10n.t("失败", "Failed")
        }
    }

    private func kindLabel(_ record: DownloadRecord) -> String {
        switch record.kind ?? .http {
        case .http: return "HTTP"
        case .media: return record.isHls == true ? "HLS/DASH" : "Media"
        case .torrent: return "BT / Magnet"
        }
    }

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return f
    }()
}
