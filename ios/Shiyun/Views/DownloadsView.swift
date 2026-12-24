#if compiler(>=6.2)

import SwiftUI

@available(iOS 26.0, *)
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

@available(iOS 26.0, *)
private struct DownloadsContent: View {
    @ObservedObject var downloads: DownloadManager
    @State private var shareItem: ShareItem?
    @State private var detailSelection: TaskDetailSelection?

    private var activeCount: Int {
        downloads.records.filter { $0.state == .running || $0.state == .queued || $0.state == .paused }.count
    }

    private var completedCount: Int {
        downloads.records.filter { $0.state == .completed }.count
    }

    var body: some View {
        NavigationStack {
            List {
                if downloads.records.isEmpty {
                    Section {
                        ContentUnavailableView(
                            L10n.t("还没有下载任务", "No downloads yet"),
                            systemImage: "arrow.down.circle.fill",
                            description: Text(L10n.t(
                                "在「解析」或「网盘」页选择文件后，下载会出现在这里。",
                                "Pick a file from Resolve or Drives and it will appear here."
                            ))
                        )
                    }
                } else {
                    Section {
                        LabeledContent(L10n.t("进行中", "Active"), value: "\(activeCount)")
                        LabeledContent(L10n.t("已完成", "Completed"), value: "\(completedCount)")
                    }
                    Section {
                        ForEach(downloads.records) { record in
                            recordRow(record)
                        }
                    } footer: {
                        Text(L10n.t(
                            "下载保存在「文件」App：我的 iPhone › 拾云 Shiyun › Downloads。完成后的任务可直接在卡片下方「打开文件夹」「分享」或「删除任务」。",
                            "Downloads are saved in Files › On My iPhone › 拾云 Shiyun › Downloads. Use Open Folder, Share or Delete directly on each completed task."
                        ))
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(L10n.t("下载", "Downloads"))
            .sheet(item: $shareItem) { item in
                ShareSheet(activityItems: [item.url])
            }
            .sheet(item: $detailSelection) { selection in
                TaskDetailView(downloads: downloads, recordID: selection.id)
            }
        }
    }

    @ViewBuilder
    private func recordRow(_ record: DownloadRecord) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                ProviderLogoTile(
                    platform: record.platform,
                    size: 42,
                    fallbackSystemName: icon(for: record)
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
                Button {
                    detailSelection = TaskDetailSelection(id: record.id)
                } label: {
                    Image(systemName: "info.circle")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.secondary)
                        .frame(width: 34, height: 34)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L10n.t("任务详情", "Task Details"))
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

            actionBar(for: record)
        }
        .padding(.vertical, 4)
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
    private func actionBar(for record: DownloadRecord) -> some View {
        switch record.state {
        case .running:
            HStack(spacing: 10) {
                DownloadActionButton(title: L10n.t("暂停", "Pause"), systemImage: "pause.fill", style: .primary) {
                    downloads.pause(record.id)
                }
                DownloadActionButton(title: L10n.t("删除任务", "Delete"), systemImage: "trash", style: .destructive) {
                    downloads.remove(record.id)
                }
            }
        case .paused:
            HStack(spacing: 10) {
                DownloadActionButton(title: L10n.t("继续", "Resume"), systemImage: "play.fill", style: .primary) {
                    downloads.resume(record.id)
                }
                DownloadActionButton(title: L10n.t("删除任务", "Delete"), systemImage: "trash", style: .destructive) {
                    downloads.remove(record.id)
                }
            }
        case .failed:
            HStack(spacing: 10) {
                DownloadActionButton(title: L10n.t("重试", "Retry"), systemImage: "arrow.clockwise", style: .primary) {
                    downloads.retry(record.id)
                }
                DownloadActionButton(title: L10n.t("删除任务", "Delete"), systemImage: "trash", style: .destructive) {
                    downloads.remove(record.id)
                }
            }
        case .completed:
            if let url = downloads.localURL(for: record) {
                HStack(spacing: 10) {
                    DownloadActionButton(title: L10n.t("打开文件夹", "Open Folder"), systemImage: "folder.fill", style: .primary) {
                        FilesAppOpener.open(directory: url.deletingLastPathComponent()) {}
                    }
                    DownloadActionButton(title: L10n.t("分享", "Share"), systemImage: "square.and.arrow.up", style: .normal) {
                        shareItem = ShareItem(url: url)
                    }
                    DownloadActionButton(title: L10n.t("删除任务", "Delete"), systemImage: "trash", style: .destructive) {
                        downloads.remove(record.id)
                    }
                }
            } else {
                DownloadActionButton(title: L10n.t("删除任务", "Delete"), systemImage: "trash", style: .destructive) {
                    downloads.remove(record.id)
                }
            }
        case .queued:
            DownloadActionButton(title: L10n.t("删除任务", "Delete"), systemImage: "trash", style: .destructive) {
                downloads.remove(record.id)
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

#endif
