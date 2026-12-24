import SwiftUI
import UIKit

/// iOS 26 以下使用的轻量经典 UI：回到第一版的系统原生 TabView + List/Form 结构，
/// 不使用全屏渐变、玻璃卡片和自定义悬浮栏，减少旧设备滚动/切换时的 GPU 合成开销。
/// 功能上保留当前版本的解析、网盘浏览、迅雷网页登录、下载队列与自动更新。
struct LegacyRootView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TabView {
            LegacyResolveView()
                .tabItem {
                    Label(L10n.t("解析", "Resolve"), systemImage: "link")
                }
            LegacyDriveView()
                .tabItem {
                    Label(L10n.t("网盘", "Drives"), systemImage: "externaldrive.fill")
                }
            LegacyDownloadsView()
                .tabItem {
                    Label(L10n.t("下载", "Downloads"), systemImage: "arrow.down.circle")
                }
            LegacySettingsView()
                .tabItem {
                    Label(L10n.t("设置", "Settings"), systemImage: "gearshape")
                }
        }
        .task {
            model.checkForUpdateIfNeeded()
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                model.checkForUpdateIfNeeded()
            }
        }
        .alert(item: $model.availableUpdate) { update in
            Alert(
                title: Text(L10n.t("发现新版本 v\(update.version)", "Update v\(update.version) available")),
                message: Text((update.notes.isEmpty
                              ? L10n.t("检测到新的拾云版本。", "A newer Shiyun release is available.")
                              : update.notes + "\n\n")
                    + L10n.t("将下载未签名 IPA 到「下载」，不会自动安装；请下载后用个人证书签名安装。",
                             "The unsigned IPA will be added to Downloads and will not install automatically; sign it with your own certificate.")),
                primaryButton: .default(Text(L10n.t("下载更新", "Download Update"))) {
                    model.downloadUpdate(update)
                },
                secondaryButton: .cancel(Text(L10n.t("稍后", "Later"))) {
                    model.availableUpdate = nil
                }
            )
        }
    }
}

// MARK: - 解析

private struct LegacyResolveView: View {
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
        NavigationView {
            List {
                Section {
                    ZStack(alignment: .topLeading) {
                        TextEditor(text: $model.linkText)
                            .frame(minHeight: 92)
                            .hideScrollContentBackground()
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .font(.body)
                        if model.linkText.isEmpty {
                            Text(L10n.t("粘贴网盘分享、视频链接、磁力或直链…", "Paste a cloud share, video link, magnet or direct URL…"))
                                .foregroundColor(.secondary)
                                .padding(.top, 8)
                                .padding(.leading, 5)
                                .allowsHitTesting(false)
                        }
                    }
                    TextField(L10n.t("提取码 / 密码（可选）", "Share code / password (optional)"), text: $model.password)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    HStack(spacing: 10) {
                        Button {
                            if let pasted = UIPasteboard.general.string, !pasted.isEmpty {
                                model.linkText = pasted
                            }
                        } label: {
                            Label(L10n.t("粘贴", "Paste"), systemImage: "doc.on.clipboard")
                        }
                        .buttonStyle(.bordered)
                        Button {
                            showScanner = true
                        } label: {
                            Label(L10n.t("扫码", "Scan"), systemImage: "qrcode.viewfinder")
                        }
                        .buttonStyle(.bordered)
                        Spacer(minLength: 2)
                        Button(action: model.resolve) {
                            if model.isResolving {
                                ProgressView()
                            } else {
                                Label(L10n.t("解析", "Resolve"), systemImage: "link")
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(model.isResolving || model.linkText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                } header: {
                    Label(L10n.t("分享链接", "Share Link"), systemImage: "link")
                } footer: {
                    Text(L10n.t(
                        "解析与下载都在本机完成。网盘账号 Cookie 只保存在本机钥匙串中。",
                        "Parsing and downloads run on-device. Drive cookies stay in this device's Keychain."
                    ))
                }

                if let error = model.errorMessage {
                    Section {
                        Label(error, systemImage: "exclamationmark.triangle.fill")
                            .foregroundColor(.red)
                            .font(.footnote)
                    }
                }

                if let parsed = model.parsed {
                    Section {
                        if !model.note.isEmpty {
                            Text(model.note)
                                .font(.footnote)
                                .foregroundColor(.secondary)
                        }
                        if model.items.isEmpty {
                            Text(L10n.t("没有可下载文件", "No files found"))
                                .foregroundColor(.secondary)
                        } else {
                            ForEach(model.items) { item in
                                legacyResolveRow(item)
                            }
                        }
                    } header: {
                        HStack {
                            Text(L10n.t("解析结果", "Results"))
                            Spacer()
                            Text(Providers.name(for: parsed.platform))
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("拾云 Shiyun")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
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
                    Button(L10n.t("清空", "Clear"), action: model.clearResult)
                        .disabled(model.parsed == nil && model.items.isEmpty)
                }
            }
        }
        .navigationViewStyle(.stack)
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
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button(L10n.t("关闭", "Close")) { showScanner = false }
                    }
                }
            }
            .navigationViewStyle(.stack)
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
    }

    @ViewBuilder
    private func legacyResolveRow(_ item: ResolvedItem) -> some View {
        if item.isFolder {
            NavigationLink(destination: LegacyShareFolderView(folder: item)) {
                LegacyItemRow(item: item, isPreparing: false, onDownload: {})
            }
        } else {
            let platform = item.provider.isEmpty ? (model.parsed?.platform ?? "") : item.provider
            let canSave = SaveToDriveSheet.supports(platform)
            LegacyItemRow(
                item: item,
                isPreparing: model.preparingItemIDs.contains(item.id),
                onDownload: { model.download(item) },
                onSave: canSave ? { saveTarget = SaveToDriveRequest(item: item, platform: platform) } : nil
            )
        }
    }
}

private struct LegacyShareFolderView: View {
    @EnvironmentObject private var model: AppModel
    let folder: ResolvedItem
    @State private var items: [ResolvedItem] = []
    @State private var loading = true
    @State private var message: String?
    @State private var reloadNonce = 0
    @State private var saveTarget: SaveToDriveRequest?

    var body: some View {
        List {
            if loading {
                HStack(spacing: 10) {
                    ProgressView()
                    Text(L10n.t("正在读取目录…", "Loading folder…")).foregroundColor(.secondary)
                }
            } else if let message {
                VStack(alignment: .leading, spacing: 8) {
                    Label(message, systemImage: "exclamationmark.triangle.fill")
                        .foregroundColor(.red)
                        .font(.footnote)
                    Button(L10n.t("重试", "Retry")) { reloadNonce += 1 }
                        .buttonStyle(.bordered)
                }
            } else if items.isEmpty {
                Text(L10n.t("文件夹为空", "This folder is empty")).foregroundColor(.secondary)
            } else {
                ForEach(items) { item in
                    if item.isFolder {
                        NavigationLink(destination: LegacyShareFolderView(folder: item)) {
                            LegacyItemRow(item: item, isPreparing: false, onDownload: {})
                        }
                    } else {
                        let platform = item.provider.isEmpty ? folder.provider : item.provider
                        let canSave = SaveToDriveSheet.supports(platform)
                        LegacyItemRow(
                            item: item,
                            isPreparing: model.preparingItemIDs.contains(item.id),
                            onDownload: { model.download(item) },
                            onSave: canSave ? { saveTarget = SaveToDriveRequest(item: item, platform: platform) } : nil
                        )
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(folder.safeName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { reloadNonce += 1 } label: { Image(systemName: "arrow.clockwise") }
                    .accessibilityLabel(L10n.t("刷新", "Refresh"))
            }
        }
        .task(id: reloadNonce) { await load() }
        .sheet(item: $saveTarget) { request in
            SaveToDriveSheet(item: request.item, platform: request.platform)
                .environmentObject(model)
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

// MARK: - 网盘

private struct LegacyDriveView: View {
    @EnvironmentObject private var model: AppModel

    private static let browsablePlatforms: Set<String> = [
        "quark", "uc", "xunlei", "baidu", "pan123", "c139", "pan115",
        "aliyun", "tianyi", "weiyun", "wopan", "ctfile", "guangya", "lanzou", "pikpak",
        "ilanzou", "feijipan",
    ]
    private var driveProviders: [Provider] {
        Providers.all.filter { $0.kind == .drive && Self.browsablePlatforms.contains($0.key) }
    }
    private var loggedIn: [Provider] { driveProviders.filter { !model.cookie(for: $0.key).isEmpty } }
    private var loggedOut: [Provider] { driveProviders.filter { model.cookie(for: $0.key).isEmpty } }
    @State private var managingProvider: Provider?

    var body: some View {
        NavigationView {
            List {
                if loggedIn.isEmpty {
                    Section {
                        Text(L10n.t("还没有登录网盘。在下方选择网盘登录后，即可在这里浏览文件并下载。",
                                    "No drive signed in yet. Sign in below to browse folders and download files here."))
                            .foregroundColor(.secondary)
                            .font(.footnote)
                    }
                } else {
                    Section(L10n.t("我的网盘", "My Drives")) {
                        ForEach(loggedIn) { provider in
                            HStack(spacing: 0) {
                                NavigationLink(destination: LegacyDriveFolderView(platform: provider.key, title: provider.displayName)) {
                                    HStack(spacing: 12) {
                                        ProviderLogoTile(platform: provider.key, size: 30, fallbackSystemName: "externaldrive.fill")
                                        Text(provider.displayName)
                                        Spacer()
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundColor(.green)
                                    }
                                }
                                Menu {
                                    Button {
                                        managingProvider = provider
                                    } label: {
                                        Label(L10n.t("账号管理 / 退出登录", "Account / Sign out"), systemImage: "person.crop.circle")
                                    }
                                } label: {
                                    Image(systemName: "ellipsis")
                                        .frame(width: 44, height: 44)
                                        .contentShape(Rectangle())
                                }
                                .accessibilityLabel(L10n.t("账号管理", "Account"))
                            }
                        }
                    }
                }
                if !loggedOut.isEmpty {
                    Section(L10n.t("登录其他网盘", "Sign in to More Drives")) {
                        ForEach(loggedOut) { provider in
                            NavigationLink(destination: AccountEditor(provider: provider)) {
                                HStack(spacing: 12) {
                                    ProviderLogoTile(platform: provider.key, size: 30, fallbackSystemName: "externaldrive.fill")
                                    Text(provider.displayName)
                                }
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(L10n.t("网盘", "Drives"))
        }
        .navigationViewStyle(.stack)
        .sheet(item: $managingProvider) { provider in
            NavigationView {
                AccountEditor(provider: provider)
            }
            .navigationViewStyle(.stack)
        }
    }
}

private struct LegacyDriveFolderView: View {
    @EnvironmentObject private var model: AppModel
    let platform: String
    let parentID: String
    let title: String
    @State private var items: [ResolvedItem] = []
    @State private var loading = true
    @State private var message: String?
    @State private var keyword = ""
    @State private var reloadNonce = 0

    init(platform: String, parentID: String = "", title: String) {
        self.platform = platform
        self.parentID = parentID
        self.title = title
    }

    var body: some View {
        List {
            if loading {
                HStack(spacing: 10) {
                    ProgressView()
                    Text(L10n.t("正在读取目录…", "Loading folder…")).foregroundColor(.secondary)
                }
            } else if let message {
                VStack(alignment: .leading, spacing: 8) {
                    Label(message, systemImage: "exclamationmark.triangle.fill")
                        .foregroundColor(.red)
                        .font(.footnote)
                    Button(L10n.t("重试", "Retry")) { reloadNonce += 1 }
                        .buttonStyle(.bordered)
                }
            } else if items.isEmpty {
                Text(keyword.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                     ? L10n.t("文件夹为空", "This folder is empty")
                     : L10n.t("没有找到匹配的文件", "No matching files"))
                    .foregroundColor(.secondary)
            } else {
                ForEach(items) { item in
                    if item.isFolder {
                        NavigationLink(destination: LegacyDriveFolderView(platform: platform, parentID: nextParentID(for: item), title: item.safeName)) {
                            LegacyItemRow(item: item, isPreparing: false, onDownload: {})
                        }
                    } else {
                        LegacyItemRow(item: item, isPreparing: model.preparingItemIDs.contains(item.id), onDownload: {
                            model.download(item)
                        })
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $keyword, placement: .navigationBarDrawer(displayMode: .always),
                    prompt: L10n.t("搜索当前网盘文件", "Search this drive"))
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { reloadNonce += 1 } label: { Image(systemName: "arrow.clockwise") }
                    .accessibilityLabel(L10n.t("刷新", "Refresh"))
            }
        }
        .task(id: "\(keyword)#\(reloadNonce)") {
            if !keyword.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                try? await Task.sleep(nanoseconds: 350_000_000)
            }
            if Task.isCancelled { return }
            await load()
        }
    }

    private func nextParentID(for folder: ResolvedItem) -> String {
        if platform == "baidu", let path = folder.path, !path.isEmpty { return path }
        return folder.rawId ?? folder.id
    }

    @MainActor
    private func load() async {
        let cookie = model.cookie(for: platform)
        guard !cookie.isEmpty else {
            items = []
            loading = false
            message = L10n.t("请先在「网盘」页面登录该网盘", "Sign in to this drive from the Drives tab first")
            return
        }
        loading = true
        message = nil
        do {
            items = try await model.listDriveDir(
                platform: platform,
                cookie: cookie,
                parentID: parentID,
                keyword: keyword.trimmingCharacters(in: .whitespacesAndNewlines)
            )
        } catch {
            items = []
            message = error.localizedDescription
        }
        loading = false
    }
}

// MARK: - 下载

private struct LegacyShareItem: Identifiable {
    let id = UUID()
    let url: URL
}

private struct LegacyDownloadsView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        LegacyDownloadsList(downloads: model.downloads)
    }
}

private struct LegacyDownloadsList: View {
    @ObservedObject var downloads: DownloadManager
    @State private var shareItem: LegacyShareItem?
    @State private var detailSelection: TaskDetailSelection?

    var body: some View {
        NavigationView {
            List {
                if downloads.records.isEmpty {
                    Section {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(L10n.t("还没有下载任务", "No downloads yet"))
                                .font(.headline)
                            Text(L10n.t("在「解析」或「网盘」页选择文件后，下载会出现在这里。",
                                        "Pick a file from Resolve or Drives and it will appear here."))
                                .font(.footnote)
                                .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 6)
                    }
                } else {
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
        }
        .navigationViewStyle(.stack)
        .sheet(item: $shareItem) { item in
            ShareSheet(activityItems: [item.url])
        }
        .sheet(item: $detailSelection) { selection in
            TaskDetailView(downloads: downloads, recordID: selection.id)
        }
    }

    @ViewBuilder
    private func recordRow(_ record: DownloadRecord) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                ProviderLogoTile(platform: record.platform, size: 34, fallbackSystemName: icon(for: record))
                VStack(alignment: .leading, spacing: 2) {
                    Text(record.name)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(2)
                    Text("\(statusText(record))" + (record.platform.isEmpty ? "" : " · \(Providers.name(for: record.platform))"))
                        .font(.caption)
                        .foregroundColor(.secondary)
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
                if record.totalBytes > 0 {
                    ShiyunWavyProgressBar(
                        progress: record.progress,
                        active: record.state == .running,
                        tint: ShiyunPalette.blue,
                        height: 8
                    )
                } else if record.state == .running {
                    ProgressView()
                        .progressViewStyle(.linear)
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
                            .font(.caption.weight(.semibold))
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
                    .foregroundColor(.red)
                    .lineLimit(3)
            }

            if record.state == .completed, let url = downloads.localURL(for: record) {
                Label(
                    L10n.t(
                        "已保存：文件 › 我的 iPhone › 拾云 Shiyun › Downloads/\(url.lastPathComponent)",
                        "Saved: Files › On My iPhone › 拾云 Shiyun › Downloads/\(url.lastPathComponent)"
                    ),
                    systemImage: "folder"
                )
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(2)
            }

            actionButtons(for: record)
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private func actionButtons(for record: DownloadRecord) -> some View {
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
                        shareItem = LegacyShareItem(url: url)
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
        case .completed: return "checkmark.circle.fill"
        case .failed: return "exclamationmark.triangle.fill"
        case .paused: return "pause.circle.fill"
        default: return "arrow.down.circle.fill"
        }
    }

    private func statusText(_ record: DownloadRecord) -> String {
        switch record.state {
        case .queued: return L10n.t("排队中", "Queued")
        case .running: return record.isHls == true ? L10n.t("HLS 下载中", "Downloading HLS") : L10n.t("下载中", "Downloading")
        case .paused: return L10n.t("已暂停", "Paused")
        case .completed: return L10n.t("已完成", "Completed")
        case .failed: return L10n.t("失败", "Failed")
        }
    }
}

// MARK: - 设置

private struct LegacySettingsView: View {
    @EnvironmentObject private var model: AppModel
    @AppStorage("ios_download_threads") private var downloadThreads = 0
    @AppStorage(DownloadSettings.maxActiveTasksKey) private var maxActiveTasks = 3
    @AppStorage(DownloadSettings.speedLimitKBpsKey) private var speedLimitKBps = 0
    @AppStorage(DownloadSettings.retryCountKey) private var retryCount = 5
    @AppStorage(DownloadSettings.slowStartKey) private var slowStart = false
    @State private var showLogSheet = false
    @State private var showLogViewer = false
    @State private var showSpeedProbe = false
    @State private var showAnnouncements = false

    private var videoProviders: [Provider] { Providers.all.filter { $0.kind == .video } }
    private var githubProviders: [Provider] { Providers.all.filter { $0.kind == .github } }

    private var appVersion: String {
        let short = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""
        return build.isEmpty || build == short ? short : "\(short) (\(build))"
    }

    var body: some View {
        NavigationView {
            Form {
                Section(L10n.t("通用", "General")) {
                    Picker(L10n.t("界面语言", "Language"), selection: $model.language) {
                        ForEach(AppLanguage.allCases) { lang in
                            Text(lang.label).tag(lang)
                        }
                    }
                }

                Section {
                    Picker(L10n.t("下载线程数", "Download threads"), selection: $downloadThreads) {
                        Text(L10n.t("自动", "Auto")).tag(0)
                        Text("16").tag(16)
                        Text("32").tag(32)
                        Text("64").tag(64)
                        Text("128").tag(128)
                        Text("256").tag(256)
                        Text("512").tag(512)
                    }
                    NavigationLink(destination: ProviderConcurrencyView()) {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L10n.t("分网盘并发", "Per-drive concurrency"))
                                Text(L10n.t("按网盘单独调高/调低，或关闭安全兜底", "Tune each drive or disable safe caps"))
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        } icon: {
                            Image(systemName: "slider.horizontal.3")
                        }
                    }
                } header: {
                    Text(L10n.t("下载", "Downloads"))
                } footer: {
                    Text(L10n.t(
                        "自动模式按网盘安全上限：夸克 32、迅雷 8、百度 4 等；手动可选 16–512 线程，并可在「分网盘并发」里按单个网盘覆盖或关闭安全兜底，修改只影响之后新添加的任务。",
                        "Auto follows per-provider safe caps; manual 16–512 threads, with per-drive overrides or safe-cap toggle; applies to new downloads only."
                    ))
                }

                Section {
                    Picker(L10n.t("最大同时下载任务数", "Max concurrent downloads"), selection: $maxActiveTasks) {
                        ForEach(DownloadSettings.maxActiveTasksOptions, id: \.self) { value in
                            Text("\(value)").tag(value)
                        }
                    }
                    Picker(L10n.t("下载速度限制", "Speed limit"), selection: $speedLimitKBps) {
                        Text(L10n.t("不限速", "Unlimited")).tag(0)
                        ForEach(DownloadSettings.speedLimitKBpsOptions.filter { $0 > 0 }, id: \.self) { value in
                            Text("\(value) KB/s").tag(value)
                        }
                    }
                    Picker(L10n.t("失败自动重试", "Auto-retry on failure"), selection: $retryCount) {
                        ForEach(DownloadSettings.retryCountOptions, id: \.self) { value in
                            Text("\(value)").tag(value)
                        }
                    }
                    Toggle(L10n.t("慢启动（先少连接再并发）", "Slow start (fewer connections first)"), isOn: $slowStart)
                } header: {
                    Text(L10n.t("传输", "Transfer"))
                } footer: {
                    Text(L10n.t(
                        "同时任务数、全局限速与重试次数立即作用于新提交的任务；慢启动只影响 HTTP 直链任务。",
                        "Concurrency, speed limit and retries apply to newly submitted tasks; slow start affects HTTP direct-link tasks only."
                    ))
                }

                accountSection(
                    title: L10n.t("视频与社交平台", "Video & Social"),
                    footer: L10n.t("多数视频链接无需登录即可解析，填写 Cookie 可解锁更高清晰度。",
                                   "Most video links resolve without login; cookies unlock higher quality."),
                    providers: videoProviders
                )
                accountSection(
                    title: "GitHub",
                    footer: L10n.t("可选令牌用于提升 GitHub API 限额。", "Optional token raises the GitHub API rate limit."),
                    providers: githubProviders
                )

                Section(L10n.t("支持与关于", "Support & About")) {
                    Button {
                        model.checkForUpdateManually()
                    } label: {
                        Label(
                            model.isCheckingUpdate
                                ? L10n.t("正在检测更新…", "Checking for updates…")
                                : L10n.t("检测更新", "Check for updates"),
                            systemImage: "arrow.triangle.2.circlepath"
                        )
                    }
                    .disabled(model.isCheckingUpdate)
                    Button {
                        showAnnouncements = true
                    } label: {
                        Label(L10n.t("官方公告", "Announcements"), systemImage: "megaphone.fill")
                    }
                    Button {
                        model.replayOnboarding()
                    } label: {
                        Label(L10n.t("重新查看新手引导", "Replay onboarding"), systemImage: "book")
                    }
                    NavigationLink(destination: SupportView()) {
                        Label(L10n.t("支持开发与求星标", "Support development & star"), systemImage: "heart.fill")
                    }
                    Link(destination: ShiyunLinks.website) {
                        HStack {
                            Label(L10n.t("拾云官网", "Official website"), systemImage: "globe")
                            Spacer()
                            Text("kissmeml.github.io/Shiyun").foregroundColor(.secondary)
                        }
                    }
                    Link(destination: ShiyunLinks.repository) {
                        HStack {
                            Text(L10n.t("项目仓库", "Repository"))
                            Spacer()
                            Text("KissMeml/Shiyun").foregroundColor(.secondary)
                        }
                    }
                    HStack {
                        Text(L10n.t("应用", "App"))
                        Spacer()
                        Text("Shiyun 拾云").foregroundColor(.secondary)
                    }
                    // 隐藏入口：长按版本行 1.2 秒打开连接数诊断。
                    HStack {
                        Text(L10n.t("版本", "Version"))
                        Spacer()
                        Text(appVersion).foregroundColor(.secondary)
                    }
                    .contentShape(Rectangle())
                    .onLongPressGesture(minimumDuration: 1.2) { showSpeedProbe = true }
                    Button {
                        showLogViewer = true
                    } label: {
                        Label(L10n.t("查看全部日志", "View All Logs"), systemImage: "doc.text.magnifyingglass")
                    }
                    Button {
                        showLogSheet = true
                    } label: {
                        Label(L10n.t("导出全部日志", "Export All Logs"), systemImage: "doc.text")
                    }
                }

                Section(L10n.t("隐私与开源", "Privacy & Open Source")) {
                    Text(L10n.t(
                        "解析与下载均在本机完成，不上传链接、文件名、Cookie 或账号信息；不含上游匿名统计、社区与版本策略服务。",
                        "Parsing and downloading happen on-device. Links, filenames, cookies and accounts are never uploaded. No upstream analytics, community or version-policy services are included."
                    ))
                    Text(L10n.t(
                        "下载核心：三端统一使用 TurboDL（MIT）原生引擎；本项目基于 YunGet 二次开发，遵循 AGPL-3.0。",
                        "Downloads use the shared TurboDL (MIT) engine on all platforms. Based on YunGet, licensed under AGPL-3.0."
                    ))
                }
            }
            .navigationTitle(L10n.t("设置", "Settings"))
        }
        .navigationViewStyle(.stack)
        .sheet(isPresented: $showAnnouncements) {
            AnnouncementsView()
        }
        .sheet(isPresented: $showLogSheet) {
            ShareSheet(activityItems: [ShiyunLog.exportURL()])
        }
        .sheet(isPresented: $showLogViewer) {
            LogViewerView()
        }
        .sheet(isPresented: $showSpeedProbe) {
            SpeedProbeView().environmentObject(model)
        }
    }

    @ViewBuilder
    private func accountSection(title: String, footer: String, providers: [Provider]) -> some View {
        Section {
            ForEach(providers) { provider in
                NavigationLink(destination: AccountEditor(provider: provider)) {
                    HStack(spacing: 12) {
                        ProviderLogoTile(platform: provider.key, size: 30, fallbackSystemName: "externaldrive.fill")
                        Text(provider.displayName)
                        Spacer()
                        if !model.cookie(for: provider.key).isEmpty {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                        }
                    }
                }
            }
        } header: {
            Text(title)
        } footer: {
            Text(footer)
        }
    }
}

// MARK: - 共用轻量列表行

private struct LegacyItemRow: View {
    let item: ResolvedItem
    let isPreparing: Bool
    let onDownload: () -> Void
    var onSave: (() -> Void)? = nil

    private var icon: String {
        if item.isFolder { return "folder.fill" }
        if item.isHls == true { return "play.rectangle.fill" }
        let ext = URL(fileURLWithPath: item.safeName).pathExtension.lowercased()
        if ["mp4", "mkv", "mov", "avi", "webm", "m4v", "ts", "flv"].contains(ext) { return "film.fill" }
        if ["mp3", "flac", "wav", "m4a", "aac", "ogg"].contains(ext) { return "music.note.fill" }
        if ["jpg", "jpeg", "png", "gif", "webp", "heic", "bmp"].contains(ext) { return "photo.fill" }
        if ["zip", "rar", "7z", "tar", "gz", "xz", "apk", "ipa", "exe", "dmg", "msi"].contains(ext) { return "shippingbox.fill" }
        if ext == "pdf" { return "doc.richtext.fill" }
        return "doc.fill"
    }

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundColor(.accentColor)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.safeName)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(2)
                HStack(spacing: 6) {
                    if !item.provider.isEmpty {
                        Text(Providers.name(for: item.provider))
                    }
                    if item.byteSize > 0 {
                        if !item.provider.isEmpty { Text("·") }
                        Text(formatBytes(item.byteSize))
                    }
                    if let quality = item.quality, !quality.isEmpty {
                        if !item.provider.isEmpty || item.byteSize > 0 { Text("·") }
                        Text(quality)
                    }
                }
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(1)
            }
            Spacer(minLength: 6)
            if !item.isFolder {
                if let onSave {
                    Button(action: onSave) {
                        Image(systemName: "externaldrive.badge.plus")
                            .font(.system(size: 20))
                    }
                    .buttonStyle(.borderless)
                    .disabled(isPreparing)
                    .accessibilityLabel(L10n.t("转存到网盘", "Save to Drive"))
                }
                Button(action: onDownload) {
                    if isPreparing {
                        ProgressView()
                    } else {
                        Image(systemName: "arrow.down.circle.fill")
                            .font(.system(size: 22))
                    }
                }
                .buttonStyle(.borderless)
                .disabled(isPreparing)
                .accessibilityLabel(L10n.t("下载", "Download"))
            }
        }
        .padding(.vertical, 4)
    }
}
