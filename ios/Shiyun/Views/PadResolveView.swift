import SwiftUI
import UIKit

/// iPad 解析页：左侧固定输入栏 + 右侧解析结果与子目录导航栈，空间不足时由 RootView 回退手机布局。
struct PadResolveView: View {
    @EnvironmentObject private var model: AppModel
    @ObservedObject private var bookmarks = BookmarkStore.shared
    @State private var showScanner = false
    @State private var showBookmarks = false
    @State private var showAnnouncements = false
    @State private var saveTarget: SaveToDriveRequest?

    private var isBookmarked: Bool {
        bookmarks.contains(text: model.linkText, password: model.password)
    }

    private func toggleBookmark() {
        let platform = model.parsed?.platform ?? ""
        let title = model.items.first(where: { !$0.isFolder })?.safeName
            ?? model.linkText.trimmingCharacters(in: .whitespacesAndNewlines)
        let added = bookmarks.toggle(text: model.linkText, password: model.password, title: title, platform: platform)
        model.showToast(added ? L10n.t("已收藏链接", "Link saved") : L10n.t("已取消收藏", "Link removed"))
    }

    var body: some View {
        GeometryReader { geo in
            HStack(spacing: 0) {
                inputPane
                    .frame(width: max(280, min(364, geo.size.width * 0.42)))
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                Divider()
                NavigationView {
                    resultsPane
                        .navigationTitle(L10n.t("解析结果", "Results"))
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItemGroup(placement: .navigationBarTrailing) {
                                Button { showAnnouncements = true } label: { Image(systemName: "megaphone") }
                                    .accessibilityLabel(L10n.t("官方公告", "Announcements"))
                                Button { showBookmarks = true } label: { Image(systemName: "bookmarks") }
                                    .accessibilityLabel(L10n.t("收藏的链接", "Saved links"))
                                Button { toggleBookmark() } label: {
                                    Image(systemName: isBookmarked ? "bookmark.fill" : "bookmark")
                                }
                                .disabled(model.linkText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                                .accessibilityLabel(isBookmarked ? L10n.t("取消收藏", "Remove bookmark") : L10n.t("收藏链接", "Save link"))
                                if model.parsed != nil || !model.items.isEmpty {
                                    Button(L10n.t("清空", "Clear"), action: model.clearResult)
                                }
                            }
                        }
                }
                .navigationViewStyle(.stack)
            }
        }
        .sheet(isPresented: $showAnnouncements) { AnnouncementsView() }
        .sheet(isPresented: $showBookmarks) {
            BookmarkListView(store: bookmarks) { bookmark in
                showBookmarks = false
                model.linkText = bookmark.text
                model.password = bookmark.password
                model.resolve()
            }
            .environmentObject(model)
        }
        .sheet(item: $saveTarget) { request in
            SaveToDriveSheet(item: request.item, platform: request.platform)
                .environmentObject(model)
        }
        .sheet(isPresented: $showScanner) {
            NavigationView {
                QrScannerView { code in
                    model.linkText = code
                    showScanner = false
                    model.resolve()
                }
                .navigationTitle(L10n.t("扫描二维码", "Scan QR Code"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(L10n.t("关闭", "Close")) { showScanner = false }
                    }
                }
            }
            .navigationViewStyle(.stack)
        }
    }

    private var inputPane: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.t("链接解析", "Resolve"))
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                    Text(L10n.t("粘贴网盘分享、视频链接、磁力或直链", "Paste a cloud share, video, magnet or direct URL"))
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }

                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 8) {
                        Image(systemName: "link").foregroundColor(ShiyunPalette.blue)
                        Text(L10n.t("分享链接 / 直链", "Share link / direct URL"))
                            .font(.system(size: 14, weight: .semibold))
                        Spacer()
                        if let parsed = model.parsed {
                            StatusPill(text: Providers.name(for: parsed.platform), color: ShiyunPalette.blue, icon: "checkmark.circle.fill")
                        }
                    }

                    ZStack(alignment: .topLeading) {
                        TextEditor(text: $model.linkText)
                            .frame(minHeight: 118)
                            .hideScrollContentBackground()
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .font(.body)
                            .padding(4)
                            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color(UIColor.systemBackground)))
                        if model.linkText.isEmpty {
                            Text(L10n.t("粘贴网盘分享、视频链接、磁力或直链…", "Paste a cloud share, video link, magnet or direct URL…"))
                                .foregroundColor(.secondary)
                                .font(.body)
                                .padding(.top, 12)
                                .padding(.leading, 9)
                                .allowsHitTesting(false)
                        }
                    }

                    TextField(L10n.t("提取码 / 密码（可选）", "Share code / password (optional)"), text: $model.password)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .font(.subheadline)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 9)
                        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color(UIColor.systemBackground)))

                    HStack(spacing: 8) {
                        Button {
                            if let pasted = UIPasteboard.general.string, !pasted.isEmpty {
                                model.linkText = pasted
                            }
                        } label: {
                            Label(L10n.t("粘贴", "Paste"), systemImage: "doc.on.clipboard")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        Button {
                            showScanner = true
                        } label: {
                            Label(L10n.t("扫码", "Scan"), systemImage: "qrcode.viewfinder")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                    }

                    Button(action: model.resolve) {
                        HStack(spacing: 8) {
                            if model.isResolving {
                                ProgressView()
                            } else {
                                Image(systemName: "sparkles")
                            }
                            Text(model.isResolving ? L10n.t("正在解析…", "Resolving…") : L10n.t("开始解析", "Resolve Link"))
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(ShiyunPalette.blue)
                    .controlSize(.large)
                    .disabled(model.isResolving || model.linkText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .keyboardShortcut(KeyEquivalent("\r"), modifiers: [.command])

                    HStack {
                        Button {
                            model.linkText = ""
                            model.password = ""
                            model.clearResult()
                        } label: {
                            Label(L10n.t("清空", "Clear"), systemImage: "xmark.circle")
                        }
                        .buttonStyle(.plain)
                        .foregroundColor(.secondary)
                        .disabled(model.linkText.isEmpty && model.password.isEmpty)
                        Spacer()
                        Button {
                            toggleBookmark()
                        } label: {
                            Label(isBookmarked ? L10n.t("已收藏", "Saved") : L10n.t("收藏链接", "Save Link"),
                                  systemImage: isBookmarked ? "bookmark.fill" : "bookmark")
                        }
                        .buttonStyle(.plain)
                        .foregroundColor(isBookmarked ? ShiyunPalette.blue : .secondary)
                        .disabled(model.linkText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    .font(.footnote)
                }
                .padding(16)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color(UIColor.systemBackground)))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.primary.opacity(0.07), lineWidth: 1))

                if let error = model.errorMessage, !error.isEmpty {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                        Text(error).font(.footnote)
                        Spacer(minLength: 0)
                    }
                    .foregroundColor(ShiyunPalette.red)
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(ShiyunPalette.red.opacity(0.10)))
                }

                if !bookmarks.items.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(L10n.t("最近收藏", "Saved Links"))
                                .font(.system(size: 14, weight: .semibold))
                            Spacer()
                            Button(L10n.t("全部", "All")) { showBookmarks = true }
                                .font(.caption)
                                .buttonStyle(.plain)
                                .foregroundColor(ShiyunPalette.blue)
                        }
                        ForEach(Array(bookmarks.items.prefix(5))) { bookmark in
                            Button {
                                model.linkText = bookmark.text
                                model.password = bookmark.password
                                model.resolve()
                            } label: {
                                HStack(spacing: 9) {
                                    ProviderLogoTile(platform: bookmark.platform, size: 24, fallbackSystemName: "bookmark.fill")
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(bookmark.title.isEmpty ? bookmark.text : bookmark.title)
                                            .font(.system(size: 13, weight: .medium))
                                            .lineLimit(1)
                                        Text(bookmark.text)
                                            .font(.caption2)
                                            .foregroundColor(.secondary)
                                            .lineLimit(1)
                                    }
                                    Spacer(minLength: 0)
                                }
                                .padding(8)
                                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color(UIColor.systemBackground)))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Text(L10n.t("解析与下载都在本机完成，网盘凭证只保存在本机钥匙串。", "Parsing and downloads run on-device. Drive credentials stay in this device's Keychain."))
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            .padding(20)
        }
    }

    @ViewBuilder
    private var resultsPane: some View {
        if model.isResolving {
            VStack(spacing: 12) {
                ProgressView()
                Text(L10n.t("正在解析链接…", "Resolving link…"))
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if let parsed = model.parsed {
            List {
                if !model.note.isEmpty {
                    Section {
                        Text(model.note)
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                }
                Section {
                    if model.items.isEmpty {
                        PadEmptyState(
                            icon: "tray",
                            title: L10n.t("没有可下载文件", "No files found"),
                            message: L10n.t("换一个链接、补充提取码，或检查账号登录状态后再试。", "Try another link, enter the share code, or check your drive sign-in.")
                        )
                    } else {
                        ForEach(Array(model.items.enumerated()), id: \.offset) { _, item in
                            resultRow(item, platform: parsed.platform)
                        }
                    }
                } header: {
                    HStack {
                        Text(L10n.t("共 \(model.items.count) 项", "\(model.items.count) items"))
                        Spacer()
                        Text(Providers.name(for: parsed.platform))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .listStyle(.insetGrouped)
        } else {
            PadEmptyState(
                icon: "link.badge.plus",
                title: L10n.t("等待解析", "Ready to resolve"),
                message: L10n.t("在左侧粘贴分享链接或直链，解析结果会显示在这里；也可以从收藏里快速选择。", "Paste a share link or direct URL on the left; results will appear here.")
            )
        }
    }

    @ViewBuilder
    private func resultRow(_ item: ResolvedItem, platform: String) -> some View {
        if item.isFolder {
            NavigationLink(destination: PadShareFolderView(folder: item)) {
                PadItemRow(item: item, isPreparing: false, onDownload: nil)
            }
        } else {
            let preparing = model.preparingItemIDs.contains(item.id)
            let itemPlatform = item.provider.isEmpty ? platform : item.provider
            let canSave = SaveToDriveSheet.supports(itemPlatform)
            PadItemRow(
                item: item,
                isPreparing: preparing,
                onDownload: { model.download(item) },
                onSave: canSave ? { saveTarget = SaveToDriveRequest(item: item, platform: itemPlatform) } : nil
            )
        }
    }
}
