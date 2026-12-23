#if compiler(>=6.2)

import SwiftUI
import UIKit

/// iOS 26 原生 UI：系统导航栏 + List 表单 + Liquid Glass 按钮。
@available(iOS 26.0, *)
struct ResolveView: View {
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
        let added = bookmarks.toggle(
            text: model.linkText,
            password: model.password,
            title: title,
            platform: platform
        )
        model.showToast(added ? L10n.t("已收藏链接", "Link saved") : L10n.t("已取消收藏", "Link removed"))
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ZStack(alignment: .topLeading) {
                        TextEditor(text: $model.linkText)
                            .frame(minHeight: 104)
                            .scrollContentBackground(.hidden)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .font(.body)
                        if model.linkText.isEmpty {
                            Text(L10n.t("粘贴网盘分享、视频链接、磁力或直链…", "Paste a cloud share, video link, magnet or direct URL…"))
                                .foregroundColor(.secondary)
                                .font(.body)
                                .padding(.top, 8)
                                .padding(.leading, 5)
                                .allowsHitTesting(false)
                        }
                    }

                    TextField(
                        L10n.t("提取码 / 密码（可选）", "Share code / password (optional)"),
                        text: $model.password
                    )
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.subheadline)

                    GlassEffectContainer(spacing: 10) {
                        HStack(spacing: 10) {
                            Button {
                                if let pasted = UIPasteboard.general.string, !pasted.isEmpty {
                                    model.linkText = pasted
                                }
                            } label: {
                                Label(L10n.t("粘贴", "Paste"), systemImage: "doc.on.clipboard")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.glass)

                            Button {
                                showScanner = true
                            } label: {
                                Label(L10n.t("扫码", "Scan"), systemImage: "qrcode.viewfinder")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.glass)
                        }
                    }
                } header: {
                    Label(L10n.t("分享链接 / 直链", "Share link / direct URL"), systemImage: "link")
                } footer: {
                    Text(L10n.t(
                        "解析与下载都在本机完成，网盘凭证仅保存在本机钥匙串。",
                        "Parsing and downloads run on-device. Drive credentials stay in this device's Keychain."
                    ))
                }

                Section {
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
                    .buttonStyle(.glassProminent)
                    .tint(ShiyunPalette.blue)
                    .controlSize(.large)
                    .disabled(model.isResolving || model.linkText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }

                if let error = model.errorMessage, !error.isEmpty {
                    Section {
                        Label {
                            Text(error)
                        } icon: {
                            Image(systemName: "exclamationmark.triangle.fill")
                        }
                        .foregroundStyle(ShiyunPalette.red)
                        .font(.footnote)
                    }
                }

                if let parsed = model.parsed {
                    resultSection(parsed)
                }
            }
            .listStyle(.insetGrouped)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("拾云 Shiyun")
            .navigationDestination(for: ResolvedItem.self) { folder in
                ShareFolderView(folder: folder)
            }
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        showAnnouncements = true
                    } label: {
                        Image(systemName: "megaphone")
                    }
                    .accessibilityLabel(L10n.t("官方公告", "Announcements"))
                    Button {
                        showBookmarks = true
                    } label: {
                        Image(systemName: "bookmarks")
                    }
                    .accessibilityLabel(L10n.t("收藏的链接", "Saved links"))
                    Button {
                        toggleBookmark()
                    } label: {
                        Image(systemName: isBookmarked ? "bookmark.fill" : "bookmark")
                    }
                    .disabled(model.linkText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityLabel(isBookmarked ? L10n.t("取消收藏", "Remove bookmark") : L10n.t("收藏链接", "Save link"))
                    if model.parsed != nil || !model.items.isEmpty {
                        Button(L10n.t("清空", "Clear"), action: model.clearResult)
                    }
                }
            }
            .sheet(isPresented: $showAnnouncements) {
                AnnouncementsView()
            }
            .sheet(isPresented: $showBookmarks) {
                BookmarkListView(store: bookmarks) { bookmark in
                    showBookmarks = false
                    model.linkText = bookmark.text
                    model.password = bookmark.password
                    model.resolve()
                }
            }
            .sheet(item: $saveTarget) { request in
                SaveToDriveSheet(item: request.item, platform: request.platform)
                    .environmentObject(model)
            }
            .sheet(isPresented: $showScanner) {
                NavigationStack {
                    QrScannerView { code in
                        model.linkText = code
                        showScanner = false
                        model.resolve()
                    }
                    .navigationTitle(L10n.t("扫描二维码", "Scan QR Code"))
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(L10n.t("关闭", "Close")) {
                                showScanner = false
                            }
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func resultSection(_ parsed: ParsedLink) -> some View {
        Section {
            if model.items.isEmpty {
                ContentUnavailableView(
                    L10n.t("没有可下载文件", "No files found"),
                    systemImage: "tray",
                    description: Text(L10n.t(
                        "换一个链接、补充提取码，或检查账号登录状态后再试。",
                        "Try another link, enter the share code, or check your drive sign-in."
                    ))
                )
            } else {
                ForEach(Array(model.items.enumerated()), id: \.offset) { _, item in
                    row(for: item)
                }
            }
        } header: {
            HStack {
                Text(L10n.t("解析结果", "Results"))
                Spacer()
                StatusPill(
                    text: Providers.name(for: parsed.platform),
                    color: ShiyunPalette.blue,
                    icon: "checkmark.circle.fill"
                )
            }
        } footer: {
            if !model.note.isEmpty {
                Text(model.note)
            }
        }
    }

    @ViewBuilder
    private func row(for item: ResolvedItem) -> some View {
        if item.isFolder {
            NavigationLink(value: item) {
                ItemRow(item: item, isPreparing: false, onDownload: {})
            }
        } else {
            let preparing = model.preparingItemIDs.contains(item.id)
            let platform = item.provider.isEmpty ? (model.parsed?.platform ?? "") : item.provider
            let canSave = SaveToDriveSheet.supports(platform)
            ItemRow(
                item: item,
                isPreparing: preparing,
                onDownload: { model.download(item) },
                onSave: canSave ? { saveTarget = SaveToDriveRequest(item: item, platform: platform) } : nil
            )
        }
    }
}

@available(iOS 26.0, *)
struct ShareFolderView: View {
    @EnvironmentObject private var model: AppModel
    let folder: ResolvedItem
    @State private var items: [ResolvedItem] = []
    @State private var loading = true
    @State private var message: String?
    @State private var saveTarget: SaveToDriveRequest?

    var body: some View {
        List {
            if loading {
                HStack(spacing: 10) {
                    ProgressView()
                    Text(L10n.t("正在读取目录…", "Loading folder…"))
                        .foregroundColor(.secondary)
                }
            } else if let message {
                Section {
                    Label(message, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(ShiyunPalette.red)
                        .font(.footnote)
                    Button(L10n.t("重试", "Retry")) {
                        Task { await load() }
                    }
                    .buttonStyle(.glass)
                }
            } else if items.isEmpty {
                ContentUnavailableView(
                    L10n.t("文件夹为空", "Folder is empty"),
                    systemImage: "folder",
                    description: Text(L10n.t("这个分享目录里没有可解析的文件。", "There are no files in this shared folder."))
                )
            } else {
                Section {
                    ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                        row(for: item)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(folder.safeName)
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await load() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .accessibilityLabel(L10n.t("刷新", "Refresh"))
            }
        }
        .sheet(item: $saveTarget) { request in
            SaveToDriveSheet(item: request.item, platform: request.platform)
                .environmentObject(model)
        }
    }

    @ViewBuilder
    private func row(for item: ResolvedItem) -> some View {
        if item.isFolder {
            NavigationLink(value: item) {
                ItemRow(item: item, isPreparing: false, onDownload: {})
            }
        } else {
            let preparing = model.preparingItemIDs.contains(item.id)
            let platform = item.provider.isEmpty ? folder.provider : item.provider
            let canSave = SaveToDriveSheet.supports(platform)
            ItemRow(
                item: item,
                isPreparing: preparing,
                onDownload: { model.download(item) },
                onSave: canSave ? { saveTarget = SaveToDriveRequest(item: item, platform: platform) } : nil
            )
        }
    }

    @MainActor
    private func load() async {
        loading = true
        message = nil
        do {
            items = try await model.children(of: folder)
        } catch {
            items = []
            message = error.localizedDescription
        }
        loading = false
    }
}

#endif
