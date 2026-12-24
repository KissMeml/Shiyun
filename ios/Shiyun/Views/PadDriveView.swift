import SwiftUI

/// iPad 网盘页：左侧网盘/账号列表，右侧显示当前网盘的登录表单或目录浏览（支持继续下钻）。
struct PadDriveView: View {
    @EnvironmentObject private var model: AppModel
    @State private var selectedKey = ""
    @State private var managingProvider: Provider?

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
    private var currentProvider: Provider? { driveProviders.first { $0.key == selectedKey } }
    private var accountSignature: String {
        model.accounts.keys.sorted().joined(separator: ",")
    }

    var body: some View {
        GeometryReader { geo in
            HStack(spacing: 0) {
                providerPane
                    .frame(width: max(206, min(256, geo.size.width * 0.38)))
                Divider()
                detailPane
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(PadBackdrop())
        .onAppear { ensureSelection() }
        .onChange(of: accountSignature) { _ in ensureSelection() }
        .sheet(item: $managingProvider) { provider in
            NavigationView {
                AccountEditor(provider: provider)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(L10n.t("完成", "Done")) { managingProvider = nil }
                        }
                    }
            }
            .navigationViewStyle(.stack)
        }
    }

    private var providerPane: some View {
        ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(L10n.t("我的网盘", "Drives"))
                            .font(.system(size: 26, weight: .bold, design: .rounded))
                        Text(L10n.t("已登录 \(loggedIn.count) 个 · 支持浏览 \(Self.browsablePlatforms.count) 个", "\(loggedIn.count) signed in · \(Self.browsablePlatforms.count) browsable"))
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                    .padding(.bottom, 2)

                    if !loggedIn.isEmpty {
                        Text(L10n.t("已登录网盘", "Signed In"))
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 4)
                        ForEach(loggedIn) { provider in
                            providerRow(provider, logged: true)
                        }
                    }

                    if !loggedOut.isEmpty {
                        Text(L10n.t("登录其他网盘", "More Drives"))
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 4)
                            .padding(.top, 4)
                        ForEach(loggedOut) { provider in
                            providerRow(provider, logged: false)
                        }
                    }
                }
                .padding(18)
            }
            .background(Color.clear)
    }

    @ViewBuilder
    private var detailPane: some View {
        if let provider = currentProvider {
            if model.cookie(for: provider.key).isEmpty {
                NavigationView {
                    ZStack {
                        PadBackdrop()
                        AccountEditor(provider: provider)
                    }
                }
                .navigationViewStyle(.stack)
            } else {
                NavigationView {
                    ZStack {
                        PadBackdrop()
                        PadDriveFolderView(platform: provider.key, parentID: "", title: provider.displayName)
                            .id("\(provider.key)-\(accountSignature)")
                    }
                }
                .navigationViewStyle(.stack)
            }
        } else {
            PadEmptyState(
                icon: "externaldrive",
                title: L10n.t("选择一个网盘", "Select a drive"),
                message: L10n.t("从左侧选择已登录网盘即可浏览目录并下载文件。", "Choose a signed-in drive on the left to browse folders and download files.")
            )
        }
    }

    private func ensureSelection() {
        if driveProviders.contains(where: { $0.key == selectedKey }) {
            return
        }
        selectedKey = loggedIn.first?.key ?? driveProviders.first?.key ?? ""
    }

    private func providerRow(_ provider: Provider, logged: Bool) -> some View {
        let selected = selectedKey == provider.key
        return HStack(spacing: 0) {
            Button {
                selectedKey = provider.key
            } label: {
                HStack(spacing: 11) {
                    ProviderLogoTile(platform: provider.key, size: 34, fallbackSystemName: logged ? "externaldrive.fill" : "plus")
                        .opacity(logged ? 1 : 0.55)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(provider.displayName)
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundColor(.primary)
                            .lineLimit(1)
                        Text(logged ? L10n.t("已登录 · 浏览文件", "Signed in · browse") : L10n.t("去登录", "Sign in"))
                            .font(.caption2)
                            .foregroundColor(logged ? .secondary : ShiyunPalette.blue)
                    }
                    Spacer(minLength: 4)
                    if logged {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(ShiyunPalette.green)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 9)
                .background(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(selected ? ShiyunPalette.blue.opacity(0.15) : Color.clear)
                )
                .padGlassSurface(11)
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .stroke(selected ? ShiyunPalette.blue.opacity(0.35) : Color.clear, lineWidth: 1)
                )
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if logged {
                Menu {
                    Button {
                        managingProvider = provider
                    } label: {
                        Label(L10n.t("账号管理 / 退出登录", "Account / Sign out"), systemImage: "person.crop.circle")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.secondary)
                        .frame(width: 32, height: 42)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel(L10n.t("账号管理", "Account"))
            }
        }
    }
}

struct PadDriveFolderView: View {
    @EnvironmentObject private var model: AppModel
    let platform: String
    let parentID: String
    let title: String

    @State private var items: [ResolvedItem] = []
    @State private var loading = true
    @State private var message: String?
    @State private var keyword = ""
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
                Section {
                    Label(message, systemImage: "exclamationmark.triangle.fill")
                        .foregroundColor(ShiyunPalette.red)
                        .font(.footnote)
                    Button(L10n.t("重试", "Retry")) { reloadNonce += 1 }
                        .padButtonStyle().tint(ShiyunPalette.blue)
                }
            } else if items.isEmpty {
                PadEmptyState(
                    icon: "folder",
                    title: keyword.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        ? L10n.t("文件夹为空", "This folder is empty")
                        : L10n.t("没有找到匹配的文件", "No matching files"),
                    message: keyword.isEmpty
                        ? L10n.t("这个目录里暂时没有文件。", "There are no files in this folder yet.")
                        : L10n.t("换个关键词试试。", "Try a different search term.")
                )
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
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $keyword, placement: .navigationBarDrawer(displayMode: .always), prompt: L10n.t("搜索当前网盘文件", "Search this drive"))
        .task(id: "\(keyword)#\(reloadNonce)") {
            if !keyword.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                try? await Task.sleep(nanoseconds: 350_000_000)
            }
            if Task.isCancelled { return }
            await load()
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { reloadNonce += 1 } label: { Image(systemName: "arrow.clockwise") }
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
            NavigationLink(destination: PadDriveFolderView(
                platform: platform,
                parentID: nextParentID(for: item),
                title: item.safeName
            )) {
                PadItemRow(item: item, isPreparing: false, onDownload: nil)
            }
        } else {
            let preparing = model.preparingItemIDs.contains(item.id)
            let canSave = SaveToDriveSheet.supports(platform)
            PadItemRow(
                item: item,
                isPreparing: preparing,
                onDownload: { model.download(item) },
                onSave: canSave ? { saveTarget = SaveToDriveRequest(item: item, platform: platform) } : nil
            )
        }
    }

    private func nextParentID(for folder: ResolvedItem) -> String {
        if platform == "baidu", let path = folder.path, !path.isEmpty {
            return path
        }
        return folder.rawId ?? folder.id
    }

    @MainActor
    private func load() async {
        let cookie = model.cookie(for: platform)
        guard !cookie.isEmpty else {
            items = []
            loading = false
            message = L10n.t("请先登录该网盘", "Sign in to this drive first")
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
