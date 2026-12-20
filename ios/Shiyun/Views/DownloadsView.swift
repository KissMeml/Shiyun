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

private struct DownloadsContent: View {
    @ObservedObject var downloads: DownloadManager
    @State private var shareItem: ShareItem?

    var body: some View {
        NavigationView {
            Group {
                if downloads.records.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "arrow.down.circle")
                            .font(.system(size: 52))
                            .foregroundStyle(.tertiary)
                        Text(L10n.t("还没有下载任务", "No downloads yet"))
                            .font(.headline)
                        Text(L10n.t("在「解析」页粘贴链接并选择文件开始下载", "Paste a link on the Resolve tab and pick a file to download"))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(32)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        Section {
                            ForEach(downloads.records) { record in
                                row(record)
                            }
                        } footer: {
                            Text(L10n.t(
                                "下载保存在「文件」App 的 我的 iPhone › 拾云 › Downloads，可在该目录中查看或分享。",
                                "Downloads are saved in Files › On My iPhone › Shiyun › Downloads."
                            ))
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle(L10n.t("下载", "Downloads"))
        }
        .navigationViewStyle(.stack)
        .sheet(item: $shareItem) { item in
            ShareSheet(activityItems: [item.url])
        }
    }

    @ViewBuilder
    private func row(_ record: DownloadRecord) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(record.name)
                        .font(.subheadline)
                        .lineLimit(2)
                    Text(statusText(record))
                        .font(.caption)
                        .foregroundStyle(statusColor(record))
                }
                Spacer(minLength: 8)
                controls(record)
            }
            if record.state == .running || record.state == .paused || record.state == .queued {
                ProgressView(value: record.progress)
                    .tint(statusColor(record))
                if record.totalBytes > 0 {
                    Text("\(formatBytes(record.receivedBytes)) / \(formatBytes(record.totalBytes))")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            if let error = record.error, !error.isEmpty, record.state == .failed {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .lineLimit(3)
            }
        }
        .padding(.vertical, 2)
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) {
                downloads.remove(record.id)
            } label: {
                Label(L10n.t("移除", "Remove"), systemImage: "trash")
            }
        }
    }

    private func statusText(_ record: DownloadRecord) -> String {
        switch record.state {
        case .queued: return L10n.t("排队中", "Queued")
        case .running:
            if record.totalBytes > 0 {
                return "\(Int(record.progress * 100))% · \(Providers.name(for: record.platform))"
            }
            return L10n.t("下载中", "Downloading")
        case .paused: return L10n.t("已暂停", "Paused")
        case .completed: return L10n.t("已完成", "Completed")
        case .failed: return L10n.t("下载失败", "Failed")
        }
    }

    private func statusColor(_ record: DownloadRecord) -> Color {
        switch record.state {
        case .completed: return .green
        case .failed: return .red
        case .paused: return .orange
        default: return .accentColor
        }
    }

    @ViewBuilder
    private func controls(_ record: DownloadRecord) -> some View {
        switch record.state {
        case .running:
            Button {
                downloads.pause(record.id)
            } label: {
                Image(systemName: "pause.circle.fill")
                    .font(.title2)
            }
            .buttonStyle(.borderless)
        case .paused:
            Button {
                downloads.resume(record.id)
            } label: {
                Image(systemName: "play.circle.fill")
                    .font(.title2)
            }
            .buttonStyle(.borderless)
        case .failed:
            Button {
                downloads.retry(record.id)
            } label: {
                Image(systemName: "arrow.clockwise.circle.fill")
                    .font(.title2)
            }
            .buttonStyle(.borderless)
        case .completed:
            if let url = downloads.localURL(for: record) {
                Button {
                    shareItem = ShareItem(url: url)
                } label: {
                    Image(systemName: "square.and.arrow.up.circle.fill")
                        .font(.title2)
                }
                .buttonStyle(.borderless)
            }
        case .queued:
            ProgressView()
        }
    }
}
