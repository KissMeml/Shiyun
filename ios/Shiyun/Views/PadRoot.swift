import SwiftUI
import UIKit

// MARK: - iPad 专属大屏界面（iOS 15+ 通用；分屏变窄时 RootView 自动回退到手机布局）

enum PadSection: String, CaseIterable, Identifiable {
    case resolve
    case drive
    case downloads
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .resolve: return L10n.t("链接解析", "Resolve")
        case .drive: return L10n.t("我的网盘", "Drives")
        case .downloads: return L10n.t("下载管理", "Downloads")
        case .settings: return L10n.t("设置", "Settings")
        }
    }

    var icon: String {
        switch self {
        case .resolve: return "link"
        case .drive: return "externaldrive.fill"
        case .downloads: return "arrow.down.circle.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

func padVersionText() -> String {
    let short = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
    let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""
    return build.isEmpty || build == short ? short : "\(short) (\(build))"
}

struct PadRootView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.scenePhase) private var scenePhase
    @State private var section: PadSection = .resolve

    var body: some View {
        GeometryReader { geo in
            ZStack {
                PadBackdrop()
                HStack(spacing: 0) {
                    PadSidebar(model: model, section: $section)
                        .frame(width: geo.size.width >= 1000 ? 208 : 182)
                        .padGlassSurface(24)
                        .padding(.vertical, 10)
                        .padding(.leading, 10)
                        .padding(.trailing, 8)
                    Group {
                        switch section {
                        case .resolve:
                            PadResolveView()
                        case .drive:
                            PadDriveView()
                        case .downloads:
                            PadDownloadsView()
                        case .settings:
                            PadSettingsView()
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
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

private struct PadSidebar: View {
    let model: AppModel
    @ObservedObject var downloads: DownloadManager
    @Binding var section: PadSection

    init(model: AppModel, section: Binding<PadSection>) {
        self.model = model
        self._section = section
        self._downloads = ObservedObject(wrappedValue: model.downloads)
    }

    private var activeCount: Int {
        downloads.records.filter { $0.state == .running || $0.state == .queued || $0.state == .paused }.count
    }

    private var runningTasks: [DownloadRecord] {
        downloads.records.filter { $0.state == .running }
    }

    private var liveSpeed: Double {
        runningTasks.reduce(0) { $0 + ($1.speedBytesPerSecond ?? 0) }
    }

    private var pausedTasks: [DownloadRecord] {
        downloads.records.filter { $0.state == .paused || $0.state == .queued }
    }

    private var completedCount: Int {
        downloads.records.filter { $0.state == .completed }.count
    }

    private var sidebarSummary: String {
        let running = runningTasks.count
        let paused = pausedTasks.count
        if running > 0 {
            var parts = [L10n.t("\(running) 个进行中", "\(running) active")]
            if paused > 0 { parts.append(L10n.t("\(paused) 个等待", "\(paused) waiting")) }
            return parts.joined(separator: " · ")
        }
        if paused > 0 { return L10n.t("\(paused) 个任务已暂停", "\(paused) paused") }
        if completedCount > 0 { return L10n.t("空闲 · 已完成 \(completedCount) 个", "Idle · \(completedCount) done") }
        return L10n.t("空闲 · 暂无下载任务", "Idle · no downloads")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 11) {
                Image("app_icon_splash")
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 40, height: 40)
                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                VStack(alignment: .leading, spacing: 1) {
                    Text("拾云").font(.system(size: 18, weight: .bold, design: .rounded))
                    Text("Shiyun").font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(.secondary)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .padding(.top, 18)
            .padding(.bottom, 16)

            ScrollView {
                VStack(spacing: 4) {
                    ForEach(PadSection.allCases) { item in
                        Button {
                            section = item
                        } label: {
                            HStack(spacing: 11) {
                                Image(systemName: item.icon)
                                    .font(.system(size: 16, weight: .semibold))
                                    .frame(width: 22)
                                Text(item.title)
                                    .font(.system(size: 15, weight: section == item ? .semibold : .regular))
                                Spacer(minLength: 4)
                                if item == .downloads && activeCount > 0 {
                                    Text("\(activeCount)")
                                        .font(.system(size: 11, weight: .bold, design: .rounded))
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 2)
                                        .background(Capsule().fill(ShiyunPalette.blue))
                                }
                            }
                            .foregroundColor(section == item ? ShiyunPalette.blue : .primary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(section == item ? ShiyunPalette.blue.opacity(0.12) : Color.clear)
                            )
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .keyboardShortcut(KeyEquivalent(Character("\((PadSection.allCases.firstIndex(of: item) ?? 0) + 1)")), modifiers: [.command])
                        .accessibilityLabel(item.title)
                    }
                }
                .padding(.horizontal, 10)

                sidebarSpeedCard
                    .padding(.horizontal, 10)
                    .padding(.top, 14)

                if !downloads.records.isEmpty {
                    sidebarRecentCard
                        .padding(.horizontal, 10)
                        .padding(.top, 10)
                }
            }

            Spacer(minLength: 0)

            VStack(alignment: .leading, spacing: 10) {
                Button {
                    UIApplication.shared.open(ShiyunLinks.website, options: [:], completionHandler: nil)
                } label: {
                    HStack(spacing: 9) {
                        Image(systemName: "globe")
                        Text(L10n.t("拾云官网", "Official Site"))
                        Spacer()
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                }
                .buttonStyle(.plain)
                HStack(spacing: 8) {
                    Text(L10n.t("版本", "Version"))
                    Text(padVersionText())
                }
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .padding(.horizontal, 10)
            }
            .padding(.horizontal, 6)
            .padding(.bottom, 16)
        }
        .background(Color.clear)
    }

    private var sidebarSpeedCard: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 6) {
                Image(systemName: "speedometer")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(ShiyunPalette.blue)
                Text(L10n.t("实时下载速度", "Live Speed"))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.secondary)
                Spacer(minLength: 0)
                Circle()
                    .fill(runningTasks.isEmpty ? Color.secondary.opacity(0.35) : ShiyunPalette.green)
                    .frame(width: 7, height: 7)
            }
            Text(formatSpeed(runningTasks.isEmpty ? 0 : liveSpeed))
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundColor(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(sidebarSummary)
                .font(.system(size: 11))
                .foregroundColor(.secondary)
                .lineLimit(1)

            if let current = runningTasks.first {
                VStack(alignment: .leading, spacing: 4) {
                    Text(current.name)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.primary)
                        .lineLimit(1)
                    PadMiniProgress(progress: current.progress, active: true)
                    HStack(spacing: 4) {
                        Text("\(Int(current.progress * 100))%")
                        Spacer(minLength: 0)
                        if current.totalBytes > 0 {
                            Text("\(formatBytes(current.receivedBytes)) / \(formatBytes(current.totalBytes))")
                        }
                    }
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                }
                .padding(.top, 2)
            } else if let paused = pausedTasks.first {
                VStack(alignment: .leading, spacing: 4) {
                    Text(paused.name)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.primary)
                        .lineLimit(1)
                    PadMiniProgress(progress: paused.progress, active: false)
                }
                .padding(.top, 2)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padGlassSurface(14)
    }

    private var sidebarRecentCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(L10n.t("最近任务", "Recent"))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.secondary)
                Spacer(minLength: 0)
                Button {
                    section = .downloads
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L10n.t("打开下载管理", "Open Downloads"))
            }
            ForEach(Array(downloads.records.prefix(3))) { record in
                Button {
                    section = .downloads
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: padStateIcon(record.state))
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(padStateColor(record.state))
                            .frame(width: 14)
                        Text(record.name)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.primary)
                            .lineLimit(1)
                        Spacer(minLength: 2)
                        if record.state == .completed {
                            Text(L10n.t("完成", "Done"))
                                .font(.system(size: 10))
                                .foregroundColor(ShiyunPalette.green)
                        } else if record.totalBytes > 0 {
                            Text("\(Int(record.progress * 100))%")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(.secondary)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padGlassSurface(14)
    }
}

struct PadMiniProgress: View {
    let progress: Double
    let active: Bool

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.primary.opacity(0.08))
                Capsule()
                    .fill(active ? ShiyunPalette.blue : ShiyunPalette.amber)
                    .frame(width: max(4, geo.size.width * CGFloat(min(max(progress, 0), 1))))
            }
        }
        .frame(height: 5)
    }
}

// MARK: - 通用文件行 / 空态

func padFileIcon(_ item: ResolvedItem) -> String {
    if item.isFolder { return "folder.fill" }
    if item.isHls == true { return "play.rectangle.fill" }
    let ext = URL(fileURLWithPath: item.safeName).pathExtension.lowercased()
    if ["mp4", "mkv", "mov", "avi", "webm", "m4v", "ts", "flv"].contains(ext) { return "film.fill" }
    if ["mp3", "flac", "wav", "m4a", "aac", "ogg"].contains(ext) { return "music.note.fill" }
    if ["jpg", "jpeg", "png", "gif", "webp", "heic", "bmp"].contains(ext) { return "photo.fill" }
    if ["zip", "rar", "7z", "tar", "gz", "xz", "apk", "ipa", "exe", "dmg", "msi"].contains(ext) { return "shippingbox.fill" }
    if ext == "pdf" { return "doc.richtext.fill" }
    if ["txt", "md", "json", "log", "xml", "csv"].contains(ext) { return "doc.text.fill" }
    return "doc.fill"
}

func padFileColors(_ item: ResolvedItem) -> [Color] {
    if item.isFolder { return [ShiyunPalette.amber, Color(red: 1.0, green: 0.79, blue: 0.30)] }
    if item.isHls == true { return [ShiyunPalette.pink, ShiyunPalette.violet] }
    let ext = URL(fileURLWithPath: item.safeName).pathExtension.lowercased()
    if ["mp4", "mkv", "mov", "avi", "webm", "m4v", "ts", "flv"].contains(ext) { return [ShiyunPalette.violet, ShiyunPalette.pink] }
    if ["mp3", "flac", "wav", "m4a", "aac", "ogg"].contains(ext) { return [ShiyunPalette.pink, ShiyunPalette.amber] }
    if ["zip", "rar", "7z", "tar", "gz", "xz", "apk", "ipa", "exe", "dmg", "msi"].contains(ext) { return [ShiyunPalette.mint, ShiyunPalette.sky] }
    return [ShiyunPalette.blue, ShiyunPalette.sky]
}

struct PadItemRow: View {
    let item: ResolvedItem
    let isPreparing: Bool
    let onDownload: (() -> Void)?
    var onSave: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 12) {
            IconTile(systemName: padFileIcon(item), colors: padFileColors(item), size: 40)
            VStack(alignment: .leading, spacing: 4) {
                Text(item.safeName)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .lineLimit(2)
                HStack(spacing: 7) {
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
                    if item.isFolder {
                        Text(L10n.t("文件夹", "Folder"))
                    }
                }
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(1)
            }
            Spacer(minLength: 8)
            if !item.isFolder, let onDownload {
                if let onSave {
                    Button(action: onSave) {
                        Image(systemName: "externaldrive.badge.plus")
                            .frame(width: 34, height: 34)
                    }
                    .padButtonStyle().tint(ShiyunPalette.blue)
                    .disabled(isPreparing)
                    .accessibilityLabel(L10n.t("转存到网盘", "Save to Drive"))
                }
                Button(action: onDownload) {
                    Group {
                        if isPreparing {
                            ProgressView()
                        } else {
                            Image(systemName: "arrow.down")
                        }
                    }
                    .frame(width: 34, height: 34)
                }
                .buttonStyle(.borderedProminent)
                .disabled(isPreparing)
                .accessibilityLabel(L10n.t("下载", "Download"))
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .padGlassSurface(13)
        .contentShape(Rectangle())
    }
}

struct PadEmptyState: View {
    let icon: String
    let title: String
    var message: String = ""

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 40))
                .foregroundColor(.secondary.opacity(0.8))
            Text(title)
                .font(.headline)
            if !message.isEmpty {
                Text(message)
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 30)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.vertical, 40)
    }
}

// MARK: - 分享目录浏览（解析结果里的子目录，iPad 右侧栈内继续下钻）

struct PadShareFolderView: View {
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
                    Text(L10n.t("正在读取目录…", "Loading folder…")).foregroundColor(.secondary)
                }
            } else if let message {
                Section {
                    Label(message, systemImage: "exclamationmark.triangle.fill")
                        .foregroundColor(ShiyunPalette.red)
                        .font(.footnote)
                    Button(L10n.t("重试", "Retry")) { Task { await load() } }
                        .padButtonStyle().tint(ShiyunPalette.blue)
                }
            } else if items.isEmpty {
                PadEmptyState(icon: "folder", title: L10n.t("文件夹为空", "Folder is empty"), message: L10n.t("这个分享目录里没有可解析的文件。", "This shared folder has no files."))
            } else {
                Section {
                    ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                        row(for: item)
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                    }
                } header: {
                    Text(L10n.t("\(items.count) 个项目", "\(items.count) items"))
                }
            }
        }
        .listStyle(.insetGrouped)
        .padTransparentList()
        .navigationTitle(folder.safeName)
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { Task { await load() } } label: { Image(systemName: "arrow.clockwise") }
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
            NavigationLink(destination: PadShareFolderView(folder: item)) {
                PadItemRow(item: item, isPreparing: false, onDownload: nil)
            }
        } else {
            let preparing = model.preparingItemIDs.contains(item.id)
            let platform = item.provider.isEmpty ? folder.provider : item.provider
            let canSave = SaveToDriveSheet.supports(platform)
            PadItemRow(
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

// MARK: - iPad 设置页（复用完整设置表单，避免功能分叉）

struct PadSettingsView: View {
    var body: some View {
        ZStack {
            PadBackdrop()
            #if compiler(>=6.2)
            if #available(iOS 26.0, *) {
                SettingsView()
                    .frame(maxWidth: 860)
            } else {
                LegacySettingsView()
                    .frame(maxWidth: 860)
            }
            #else
            LegacySettingsView()
                .frame(maxWidth: 860)
            #endif
        }
    }
}
