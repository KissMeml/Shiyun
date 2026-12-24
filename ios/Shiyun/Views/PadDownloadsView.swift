import SwiftUI
import UIKit

/// iPad 下载页：左侧任务列表 + 右侧实时详情与操作面板。
struct PadDownloadsView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        PadDownloadsContent(downloads: model.downloads)
    }
}

private struct PadShareItem: Identifiable {
    let id = UUID()
    let url: URL
}

private struct PadDownloadsContent: View {
    @ObservedObject var downloads: DownloadManager
    @State private var selectedID: UUID?
    @State private var shareItem: PadShareItem?

    private var selectedRecord: DownloadRecord? {
        if let id = selectedID, let found = downloads.records.first(where: { $0.id == id }) {
            return found
        }
        return downloads.records.first
    }

    private var activeCount: Int {
        downloads.records.filter { $0.state == .running || $0.state == .queued || $0.state == .paused }.count
    }

    private var completedCount: Int {
        downloads.records.filter { $0.state == .completed }.count
    }

    var body: some View {
        GeometryReader { geo in
            HStack(spacing: 0) {
                taskListPane
                    .frame(width: max(256, min(342, geo.size.width * 0.42)))
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                Divider()
                detailScroll
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color(UIColor.systemGroupedBackground))
            }
        }
        .onAppear { syncSelection() }
        .onChange(of: downloads.records.map { $0.id }) { _ in syncSelection() }
        .sheet(item: $shareItem) { item in
            ShareSheet(activityItems: [item.url])
        }
    }

    private var taskListPane: some View {
        VStack(spacing: 0) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(L10n.t("下载管理", "Downloads"))
                            .font(.system(size: 26, weight: .bold, design: .rounded))
                        Text(L10n.t("进行中 \(activeCount) · 已完成 \(completedCount)", "\(activeCount) active · \(completedCount) completed"))
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }
                .padding(.horizontal, 18)
                .padding(.top, 18)
                .padding(.bottom, 10)

                if downloads.records.isEmpty {
                    PadEmptyState(
                        icon: "arrow.down.circle",
                        title: L10n.t("还没有下载任务", "No downloads yet"),
                        message: L10n.t("在「链接解析」或「我的网盘」中选择文件，任务会出现在这里。", "Pick a file from Resolve or Drives and it will appear here.")
                    )
                } else {
                    ScrollView {
                        LazyVStack(spacing: 8) {
                            ForEach(downloads.records) { record in
                                Button {
                                    selectedID = record.id
                                } label: {
                                    row(record, selected: selectedID == record.id || (selectedID == nil && record.id == downloads.records.first?.id))
                                }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    contextActions(record)
                                }
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.bottom, 18)
                    }
                }
            }
    }

    private var detailScroll: some View {
        ScrollView {
            if let record = selectedRecord {
                detailPane(record)
                    .padding(26)
                    .frame(maxWidth: 780, alignment: .leading)
            } else {
                PadEmptyState(
                    icon: "arrow.down.circle",
                    title: L10n.t("选择一个下载任务", "Select a download"),
                    message: L10n.t("任务进度、连接数与操作会显示在这里。", "Progress, connections and actions appear here.")
                )
            }
        }
    }

    private func syncSelection() {
        if let id = selectedID, downloads.records.contains(where: { $0.id == id }) {
            return
        }
        selectedID = downloads.records.first?.id
    }

    private func row(_ record: DownloadRecord, selected: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                ProviderLogoTile(platform: record.platform, size: 34, fallbackSystemName: "arrow.down.circle")
                VStack(alignment: .leading, spacing: 2) {
                    Text(record.name)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundColor(.primary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    HStack(spacing: 6) {
                        Text(padStateText(record.state))
                            .foregroundColor(padStateColor(record.state))
                            .fontWeight(.medium)
                        if !record.platform.isEmpty {
                            Text("· \(Providers.name(for: record.platform))")
                        }
                    }
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                }
                Spacer(minLength: 2)
                if record.state == .running, let speed = record.speedBytesPerSecond, speed > 0 {
                    Text(formatSpeed(speed))
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundColor(ShiyunPalette.blue)
                } else if record.totalBytes > 0 && (record.state == .running || record.state == .paused || record.state == .queued) {
                    Text("\(Int(record.progress * 100))%")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundColor(padStateColor(record.state))
                }
            }
            if record.state == .running || record.state == .paused || record.state == .queued {
                ShiyunWavyProgressBar(
                    progress: record.progress,
                    active: record.state == .running,
                    tint: ShiyunPalette.blue,
                    height: 6
                )
            }
        }
        .padding(11)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(selected ? ShiyunPalette.blue.opacity(0.11) : Color(UIColor.systemBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(selected ? ShiyunPalette.blue.opacity(0.35) : Color.primary.opacity(0.06), lineWidth: 1)
        )
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private func detailPane(_ record: DownloadRecord) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top, spacing: 14) {
                ProviderLogoTile(platform: record.platform, size: 52, fallbackSystemName: "arrow.down.circle")
                VStack(alignment: .leading, spacing: 6) {
                    Text(record.name)
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 8) {
                        StatusPill(text: padStateText(record.state), color: padStateColor(record.state), icon: padStateIcon(record.state))
                        if !record.platform.isEmpty {
                            Text(Providers.name(for: record.platform))
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                Spacer(minLength: 0)
            }

            if record.state == .running || record.state == .paused || record.state == .queued {
                VStack(alignment: .leading, spacing: 10) {
                    ShiyunWavyProgressBar(
                        progress: record.progress,
                        active: record.state == .running,
                        tint: ShiyunPalette.blue,
                        height: 10
                    )
                    HStack(alignment: .firstTextBaseline) {
                        Text(record.totalBytes > 0
                             ? "\(formatBytes(record.receivedBytes)) / \(formatBytes(record.totalBytes))"
                             : formatBytes(record.receivedBytes))
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                        Spacer()
                        if record.totalBytes > 0 {
                            Text("\(Int(record.progress * 100))%")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundColor(ShiyunPalette.blue)
                        }
                    }
                    if record.state == .running {
                        HStack(spacing: 16) {
                            if let speed = record.speedBytesPerSecond, speed > 0 {
                                Label(formatSpeed(speed), systemImage: "speedometer")
                            }
                            if let eta = record.etaSeconds, eta.isFinite, eta > 0 {
                                Label(L10n.t("剩余约 \(formatETA(eta))", "~\(formatETA(eta)) left"), systemImage: "clock")
                            }
                        }
                        .font(.footnote)
                        .foregroundColor(.secondary)
                    }
                }
                .padding(16)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color(UIColor.systemBackground)))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color.primary.opacity(0.06), lineWidth: 1))
            }

            actionRow(record)

            if let error = record.error, !error.isEmpty, record.state == .failed {
                VStack(alignment: .leading, spacing: 6) {
                    Label(L10n.t("错误信息", "Error"), systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote.weight(.semibold))
                        .foregroundColor(ShiyunPalette.red)
                    Text(error)
                        .font(.footnote)
                        .foregroundColor(ShiyunPalette.red)
                        .textSelection(.enabled)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(ShiyunPalette.red.opacity(0.10)))
            }

            detailCard(L10n.t("传输", "Transfer")) {
                detailRow(L10n.t("配置连接数", "Configured connections"), "\(record.segmentCount ?? 1)")
                detailRow(L10n.t("活动连接数", "Active connections"), record.activeConnections.map(String.init) ?? "—")
                detailRow(L10n.t("峰值连接数", "Peak connections"), record.peakConnections.map(String.init) ?? "—")
                detailRow(L10n.t("任务类型", "Task kind"), padKindText(record))
                if let taskID = record.engineTaskId {
                    detailRow(L10n.t("引擎任务 ID", "Engine task ID"), "\(taskID)")
                }
                detailRow(L10n.t("直链主机", "Link host"), URL(string: record.directURL)?.host ?? "—")
                if let headers = record.headers, !headers.isEmpty {
                    detailRow(L10n.t("请求头字段", "Header keys"), headers.keys.sorted().joined(separator: ", "))
                }
                detailRow(L10n.t("自动刷新次数", "Auto refreshes"), "\(record.refreshAttempts ?? 0)")
            }

            detailCard(L10n.t("保存与时间", "Storage & time")) {
                detailRow(L10n.t("保存文件", "File name"), record.destinationName ?? record.name)
                detailRow(L10n.t("创建时间", "Created"), Self.dateFormatter.string(from: record.createdAt))
                if record.state == .completed, let url = downloads.localURL(for: record) {
                    detailRow(L10n.t("本地路径", "Local path"), "Downloads/\(url.lastPathComponent)")
                }
            }

            Text(L10n.t("下载保存在「文件」App：我的 iPhone › 拾云 Shiyun › Downloads。", "Downloads are saved in Files › On My iPhone › 拾云 Shiyun › Downloads."))
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }

    @ViewBuilder
    private func actionRow(_ record: DownloadRecord) -> some View {
        HStack(spacing: 10) {
            switch record.state {
            case .running:
                Button {
                    downloads.pause(record.id)
                } label: {
                    Label(L10n.t("暂停", "Pause"), systemImage: "pause.fill").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(ShiyunPalette.blue)
                Button(role: .destructive) {
                    downloads.remove(record.id)
                } label: {
                    Label(L10n.t("删除任务", "Delete"), systemImage: "trash").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            case .paused:
                Button {
                    downloads.resume(record.id)
                } label: {
                    Label(L10n.t("继续", "Resume"), systemImage: "play.fill").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(ShiyunPalette.blue)
                Button(role: .destructive) {
                    downloads.remove(record.id)
                } label: {
                    Label(L10n.t("删除任务", "Delete"), systemImage: "trash").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            case .failed:
                Button {
                    downloads.retry(record.id)
                } label: {
                    Label(L10n.t("重试", "Retry"), systemImage: "arrow.clockwise").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(ShiyunPalette.blue)
                Button(role: .destructive) {
                    downloads.remove(record.id)
                } label: {
                    Label(L10n.t("删除任务", "Delete"), systemImage: "trash").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            case .completed:
                if let url = downloads.localURL(for: record) {
                    Button {
                        FilesAppOpener.open(directory: url.deletingLastPathComponent()) {}
                    } label: {
                        Label(L10n.t("打开文件夹", "Open Folder"), systemImage: "folder.fill").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(ShiyunPalette.blue)
                    Button {
                        shareItem = PadShareItem(url: url)
                    } label: {
                        Label(L10n.t("分享", "Share"), systemImage: "square.and.arrow.up").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
                Button(role: .destructive) {
                    downloads.remove(record.id)
                } label: {
                    Label(L10n.t("删除任务", "Delete"), systemImage: "trash").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            case .queued:
                Button(role: .destructive) {
                    downloads.remove(record.id)
                } label: {
                    Label(L10n.t("删除任务", "Delete"), systemImage: "trash").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
        }
    }

    @ViewBuilder
    private func contextActions(_ record: DownloadRecord) -> some View {
        switch record.state {
        case .running:
            Button { downloads.pause(record.id) } label: { Label(L10n.t("暂停", "Pause"), systemImage: "pause.fill") }
            Button(role: .destructive) { downloads.remove(record.id) } label: { Label(L10n.t("删除任务", "Delete"), systemImage: "trash") }
        case .paused:
            Button { downloads.resume(record.id) } label: { Label(L10n.t("继续", "Resume"), systemImage: "play.fill") }
            Button(role: .destructive) { downloads.remove(record.id) } label: { Label(L10n.t("删除任务", "Delete"), systemImage: "trash") }
        case .failed:
            Button { downloads.retry(record.id) } label: { Label(L10n.t("重试", "Retry"), systemImage: "arrow.clockwise") }
            Button(role: .destructive) { downloads.remove(record.id) } label: { Label(L10n.t("删除任务", "Delete"), systemImage: "trash") }
        case .completed:
            if let url = downloads.localURL(for: record) {
                Button { FilesAppOpener.open(directory: url.deletingLastPathComponent()) {} } label: { Label(L10n.t("打开文件夹", "Open Folder"), systemImage: "folder.fill") }
                Button { shareItem = PadShareItem(url: url) } label: { Label(L10n.t("分享", "Share"), systemImage: "square.and.arrow.up") }
            }
            Button(role: .destructive) { downloads.remove(record.id) } label: { Label(L10n.t("删除任务", "Delete"), systemImage: "trash") }
        case .queued:
            Button(role: .destructive) { downloads.remove(record.id) } label: { Label(L10n.t("删除任务", "Delete"), systemImage: "trash") }
        }
    }

    private func detailCard<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color(UIColor.systemBackground)))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color.primary.opacity(0.06), lineWidth: 1))
    }

    private func detailRow(_ title: String, _ value: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Text(title)
                .font(.footnote)
                .foregroundColor(.secondary)
                .frame(width: 130, alignment: .leading)
            Text(value)
                .font(.footnote)
                .multilineTextAlignment(.leading)
                .textSelection(.enabled)
            Spacer(minLength: 0)
        }
    }

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return f
    }()
}

func padStateText(_ state: DownloadRecord.State) -> String {
    switch state {
    case .queued: return L10n.t("排队中", "Queued")
    case .running: return L10n.t("下载中", "Downloading")
    case .paused: return L10n.t("已暂停", "Paused")
    case .completed: return L10n.t("已完成", "Completed")
    case .failed: return L10n.t("失败", "Failed")
    }
}

func padStateIcon(_ state: DownloadRecord.State) -> String {
    switch state {
    case .completed: return "checkmark"
    case .failed: return "exclamationmark"
    case .paused: return "pause"
    default: return "arrow.down"
    }
}

func padStateColor(_ state: DownloadRecord.State) -> Color {
    switch state {
    case .completed: return ShiyunPalette.green
    case .failed: return ShiyunPalette.red
    case .paused: return ShiyunPalette.amber
    default: return ShiyunPalette.blue
    }
}

func padKindText(_ record: DownloadRecord) -> String {
    switch record.kind ?? .http {
    case .http: return "HTTP"
    case .media: return record.isHls == true ? "HLS/DASH" : "Media"
    case .torrent: return "BT / Magnet"
    }
}
