import SwiftUI

struct DownloadsView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        DownloadsContent(downloads: model.downloads)
    }
}

private struct ShareItem: Identifiable {
    let id = UUID()
    let url: URL
}

private struct ExportItem: Identifiable {
    let id = UUID()
    let url: URL
}

private struct DownloadsContent: View {
    @ObservedObject var downloads: DownloadManager
    @State private var shareItem: ShareItem?
    @State private var exportItem: ExportItem?
    @State private var previewItem: ExportItem?

    private var activeCount: Int {
        downloads.records.filter { $0.state == .running || $0.state == .queued || $0.state == .paused }.count
    }

    private var completedCount: Int {
        downloads.records.filter { $0.state == .completed }.count
    }

    var body: some View {
        NavigationView {
            ZStack {
                ShiyunBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        hero
                        if downloads.records.isEmpty {
                            EmptyStateCard(
                                icon: "arrow.down.circle.fill",
                                title: L10n.t("还没有下载任务", "No downloads yet"),
                                message: L10n.t(
                                    "在「解析」或「网盘」页选择文件后，下载会出现在这里。",
                                    "Pick a file from Resolve or Drives and it will appear here."
                                )
                            )
                        } else {
                            HStack(spacing: 12) {
                                statTile(value: "\(activeCount)", title: L10n.t("进行中", "Active"), icon: "bolt.fill",
                                         colors: [ShiyunPalette.blue, ShiyunPalette.sky])
                                statTile(value: "\(completedCount)", title: L10n.t("已完成", "Completed"), icon: "checkmark.circle.fill",
                                         colors: [ShiyunPalette.green, ShiyunPalette.mint])
                            }
                            LazyVStack(spacing: 12) {
                                ForEach(downloads.records) { record in
                                    recordCard(record)
                                }
                            }
                            Text(L10n.t(
                                "下载保存在「文件」App：我的 iPhone › 拾云 Shiyun › Downloads。完成后可点「打开文件夹」前往「文件」App，或从右上角菜单另存/分享。",
                                "Downloads are saved in Files › On My iPhone › 拾云 Shiyun › Downloads. Tap Open Folder, or use the top-right menu to save or share a completed file."
                            ))
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.top, 2)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 10)
                    .padding(.bottom, 28)
                }
            }
            .navigationBarHidden(true)
        }
        .navigationViewStyle(.stack)
        .sheet(item: $shareItem) { item in
            ShareSheet(activityItems: [item.url])
        }
        .sheet(item: $exportItem) { item in
            SaveToFilesSheet(url: item.url) {
                exportItem = nil
            }
        }
        .sheet(item: $previewItem) { item in
            QuickLookSheet(url: item.url)
        }
    }

    private var hero: some View {
        HStack(spacing: 12) {
            IconTile(systemName: "arrow.down.circle.fill", colors: [ShiyunPalette.violet, ShiyunPalette.blue], size: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.t("下载", "Downloads"))
                    .font(.system(size: 27, weight: .bold, design: .rounded))
                Text(L10n.t("后台队列、断点续传与速度曲线", "Background queue, resume and live progress"))
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
            Spacer()
        }
        .padding(.top, 4)
    }

    private func statTile(value: String, title: String, icon: String, colors: [Color]) -> some View {
        HStack(spacing: 11) {
            IconTile(systemName: icon, colors: colors, size: 38)
            VStack(alignment: .leading, spacing: 1) {
                Text(value)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                Text(title)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
        .glassCard(padding: 12, radius: 20)
    }

    @ViewBuilder
    private func recordCard(_ record: DownloadRecord) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                IconTile(
                    systemName: icon(for: record),
                    colors: providerColors(for: record.platform),
                    size: 42
                )
                VStack(alignment: .leading, spacing: 4) {
                    Text(record.name)
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .lineLimit(2)
                    HStack(spacing: 6) {
                        StatusPill(text: statusText(record), color: statusColor(record), icon: statusIcon(record))
                        if !record.platform.isEmpty {
                            Text(Providers.name(for: record.platform))
                                .font(.caption2)
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                        }
                    }
                }
                Spacer(minLength: 4)
                HStack(spacing: 6) {
                    Button {
                        downloads.remove(record.id)
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(ShiyunPalette.red)
                            .frame(width: 44, height: 44)
                            .background(ShiyunPalette.red.opacity(0.12))
                            .clipShape(Circle())
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(L10n.t("移除任务", "Remove"))
                    Menu {
                        if let url = downloads.localURL(for: record) {
                            Button {
                                exportItem = ExportItem(url: url)
                            } label: {
                                Label(L10n.t("保存到文件", "Save to Files"), systemImage: "square.and.arrow.down")
                            }
                            Button {
                                shareItem = ShareItem(url: url)
                            } label: {
                                Label(L10n.t("分享", "Share"), systemImage: "square.and.arrow.up")
                            }
                        }
                        Button(role: .destructive) {
                            downloads.remove(record.id)
                        } label: {
                            Label(L10n.t("移除任务", "Remove"), systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.secondary)
                            .frame(width: 44, height: 44)
                            .background(Color(UIColor.tertiarySystemFill))
                            .clipShape(Circle())
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel(L10n.t("更多操作", "More"))
                }
            }

            if record.state == .running || record.state == .paused || record.state == .queued {
                if record.isHls == true && record.totalBytes == 0 && record.state == .running {
                    ProgressView()
                        .progressViewStyle(.linear)
                        .tint(ShiyunPalette.blue)
                } else {
                    progressBar(record.progress, active: record.state == .running)
                }
                HStack {
                    Text(record.totalBytes > 0
                         ? "\(formatBytes(record.receivedBytes)) / \(formatBytes(record.totalBytes))"
                         : formatBytes(record.receivedBytes))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Spacer()
                    if record.totalBytes > 0 {
                        Text("\(Int(record.progress * 100))%")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundColor(statusColor(record))
                    } else if record.isHls == true {
                        Text(L10n.t("HLS 分片", "HLS segments"))
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
                if record.state == .running,
                   let speed = record.speedBytesPerSecond, speed > 0 {
                    HStack {
                        Text(formatSpeed(speed))
                        Spacer()
                        if let eta = record.etaSeconds, eta.isFinite, eta > 0 {
                            Text(L10n.t("剩余约 \(formatETA(eta))", "~\(formatETA(eta)) left"))
                        }
                    }
                    .font(.caption2)
                    .foregroundColor(.secondary)
                }
            }

            if let error = record.error, !error.isEmpty, record.state == .failed {
                Text(error)
                    .font(.caption)
                    .foregroundColor(ShiyunPalette.red)
                    .lineLimit(3)
            }

            if record.state == .completed, let url = downloads.localURL(for: record) {
                Label(
                    L10n.t(
                        "已保存：文件 › 我的 iPhone › 拾云 Shiyun › Downloads/\(url.lastPathComponent)",
                        "Saved: Files › On My iPhone › 拾云 Shiyun › Downloads/\(url.lastPathComponent)"
                    ),
                    systemImage: "folder.fill"
                )
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(2)
            }

            HStack(spacing: 9) {
                actionButton(for: record)
                Spacer()
            }
        }
        .glassCard(padding: 15, radius: 24)
        .contextMenu {
            if let url = downloads.localURL(for: record) {
                Button {
                    exportItem = ExportItem(url: url)
                } label: {
                    Label(L10n.t("保存到文件", "Save to Files"), systemImage: "square.and.arrow.down")
                }
                Button {
                    shareItem = ShareItem(url: url)
                } label: {
                    Label(L10n.t("分享", "Share"), systemImage: "square.and.arrow.up")
                }
            }
            Button(role: .destructive) {
                downloads.remove(record.id)
            } label: {
                Label(L10n.t("移除任务", "Remove"), systemImage: "trash")
            }
        }
    }

    private func progressBar(_ progress: Double, active: Bool) -> some View {
        ShiyunWavyProgressBar(
            progress: progress,
            active: active,
            tint: ShiyunPalette.blue,
            height: 9
        )
    }

    @ViewBuilder
    private func actionButton(for record: DownloadRecord) -> some View {
        switch record.state {
        case .running:
            Button {
                downloads.pause(record.id)
            } label: {
                Label(L10n.t("暂停", "Pause"), systemImage: "pause.fill")
            }
            .buttonStyle(ShiyunSecondaryButtonStyle())
        case .paused:
            Button {
                downloads.resume(record.id)
            } label: {
                Label(L10n.t("继续", "Resume"), systemImage: "play.fill")
            }
            .buttonStyle(ShiyunSecondaryButtonStyle())
        case .failed:
            Button {
                downloads.retry(record.id)
            } label: {
                Label(L10n.t("重试", "Retry"), systemImage: "arrow.clockwise")
            }
            .buttonStyle(ShiyunPrimaryButtonStyle())
        case .completed:
            if let url = downloads.localURL(for: record) {
                Button {
                    FilesAppOpener.open(directory: url.deletingLastPathComponent()) {
                        previewItem = ExportItem(url: url)
                    }
                } label: {
                    Label(L10n.t("打开文件夹", "Open Folder"), systemImage: "folder")
                }
                .buttonStyle(ShiyunPrimaryButtonStyle())
            }
        case .queued:
            HStack(spacing: 7) {
                ProgressView()
                Text(L10n.t("排队中", "Queued"))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }

    private func icon(for record: DownloadRecord) -> String {
        switch record.state {
        case .completed: return "checkmark"
        case .failed: return "exclamationmark"
        case .paused: return "pause.fill"
        default: return "arrow.down"
        }
    }

    private func statusText(_ record: DownloadRecord) -> String {
        switch record.state {
        case .queued: return L10n.t("排队中", "Queued")
        case .running:
            return record.isHls == true
                ? L10n.t("HLS 下载中", "Downloading HLS")
                : L10n.t("下载中", "Downloading")
        case .paused: return L10n.t("已暂停", "Paused")
        case .completed: return L10n.t("已完成", "Completed")
        case .failed: return L10n.t("失败", "Failed")
        }
    }

    private func statusIcon(_ record: DownloadRecord) -> String {
        switch record.state {
        case .completed: return "checkmark"
        case .failed: return "exclamationmark"
        case .paused: return "pause"
        default: return "arrow.down"
        }
    }

    private func statusColor(_ record: DownloadRecord) -> Color {
        switch record.state {
        case .completed: return ShiyunPalette.green
        case .failed: return ShiyunPalette.red
        case .paused: return ShiyunPalette.amber
        default: return ShiyunPalette.blue
        }
    }
}
