import SwiftUI

/// 三端一致的官方公告页（iOS 15+ 通用）：来源说明 + 刷新 + 镜像/离线缓存兜底。
struct AnnouncementsView: View {
    @ObservedObject private var store = AnnouncementStore.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        if #available(iOS 16.0, *) {
            NavigationStack { chrome }
        } else {
            NavigationView { chrome }
                .navigationViewStyle(.stack)
        }
    }

    private var chrome: some View {
        content
            .navigationTitle(L10n.t("拾云官方公告", "Shiyun Announcements"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(L10n.t("关闭", "Close")) { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        Task { await store.refresh() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .disabled(store.isLoading)
                    .accessibilityLabel(L10n.t("刷新公告", "Refresh announcements"))
                }
            }
    }

    private var content: some View {
        List {
            Section {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "megaphone.fill")
                        .foregroundColor(ShiyunPalette.blue)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(L10n.t(
                            "来源：github.com/KissMeml/Shiyun（announcements.json · 支持镜像与本机离线缓存）",
                            "Source: github.com/KissMeml/Shiyun (announcements.json · mirrors and offline cache)"
                        ))
                        .font(.footnote)
                        .foregroundColor(.secondary)
                        if !store.source.isEmpty {
                            Text(L10n.t("当前通道：\(store.source)", "Channel: \(store.source)"))
                                .font(.caption2)
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                        }
                    }
                }
                if store.isLoading {
                    HStack(spacing: 8) {
                        ProgressView()
                        Text(L10n.t("正在拉取公告…", "Fetching announcements…"))
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                }
                if let err = store.errorMessage, !err.isEmpty {
                    Text(err)
                        .font(.footnote)
                        .foregroundColor(ShiyunPalette.red)
                }
            }

            Section {
                if !store.isLoading && store.items.isEmpty {
                    Text(L10n.t(
                        "暂无公告内容，点击右上角刷新拉取最新公告。",
                        "No announcements yet. Tap Refresh to fetch the latest."
                    ))
                    .font(.footnote)
                    .foregroundColor(.secondary)
                }
                ForEach(store.items) { item in
                    announcementCard(item)
                }
            }
        }
        .listStyle(.insetGrouped)
        .task {
            await store.loadIfNeeded()
        }
    }

    private func announcementCard(_ item: ShiyunAnnouncement) -> some View {
        let read = store.isRead(item.id)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 6) {
                if item.pinned {
                    Text(L10n.t("置顶", "Pinned"))
                        .font(.caption2.bold())
                        .foregroundColor(ShiyunPalette.blue)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(ShiyunPalette.blue.opacity(0.14)))
                }
                if item.important && !read {
                    Text(L10n.t("重要未读", "Unread"))
                        .font(.caption2.bold())
                        .foregroundColor(ShiyunPalette.red)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(ShiyunPalette.red.opacity(0.12)))
                }
                Spacer(minLength: 4)
                if !item.date.isEmpty {
                    Text(item.date)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            Text(item.title)
                .font(.headline)
            if !item.body.isEmpty {
                markdownText(item.body)
                    .font(.subheadline)
                    .foregroundColor(.primary)
            }
            if !read {
                Button {
                    store.markRead(item.id)
                } label: {
                    Label(L10n.t("标为已读", "Mark as read"), systemImage: "checkmark.circle")
                        .font(.footnote)
                }
                .buttonStyle(.borderless)
            }
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private func markdownText(_ body: String) -> some View {
        if let attributed = try? AttributedString(markdown: body) {
            Text(attributed)
        } else {
            Text(body)
        }
    }
}
