import SwiftUI

/// 现代 UI 的网盘目录路由（iOS 16+ NavigationStack value 导航）。
@available(iOS 16.0, *)
struct DriveFolderRoute: Hashable {
    let platform: String
    let parentID: String
    let title: String
}

/// 网盘 Tab：列出已登录网盘，点进去浏览个人网盘目录并下载文件。
@available(iOS 16.0, *)
struct DriveView: View {
    @EnvironmentObject private var model: AppModel

    private static let browsablePlatforms: Set<String> = [
        "quark", "uc", "xunlei", "baidu", "pan123", "c139", "pan115",
        "aliyun", "tianyi", "weiyun", "wopan", "ctfile", "guangya", "lanzou", "pikpak",
    ]
    private var driveProviders: [Provider] {
        Providers.all.filter { $0.kind == .drive && Self.browsablePlatforms.contains($0.key) }
    }
    private var loggedIn: [Provider] {
        driveProviders.filter { !model.cookie(for: $0.key).isEmpty }
    }
    private var loggedOut: [Provider] {
        driveProviders.filter { model.cookie(for: $0.key).isEmpty }
    }
    @State private var path = NavigationPath()
    @State private var managingProvider: Provider?

    var body: some View {
        NavigationStack(path: $path) {
            ZStack {
                ShiyunBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        hero

                        HStack(spacing: 12) {
                            statTile(
                                value: "\(loggedIn.count)",
                                title: L10n.t("已登录网盘", "Signed in"),
                                icon: "checkmark.seal.fill",
                                colors: [ShiyunPalette.green, ShiyunPalette.mint]
                            )
                            statTile(
                                value: "\(Self.browsablePlatforms.count)",
                                title: L10n.t("支持浏览", "Browsable"),
                                icon: "externaldrive.fill",
                                colors: [ShiyunPalette.blue, ShiyunPalette.sky]
                            )
                        }

                        if loggedIn.isEmpty {
                            EmptyStateCard(
                                icon: "externaldrive.badge.plus",
                                title: L10n.t("还没有登录网盘", "No drive signed in yet"),
                                message: L10n.t(
                                    "在下方选择网盘登录，登录后即可在这里浏览文件并直接下载。",
                                    "Sign in below to browse folders and download files directly here."
                                )
                            )
                        } else {
                            VStack(alignment: .leading, spacing: 10) {
                                ShiyunSectionHeader(
                                    title: L10n.t("我的网盘", "My Drives"),
                                    subtitle: L10n.t("点击进入根目录，支持逐级浏览、搜索与下载",
                                                    "Tap to browse folders, search and download")
                                )
                                VStack(spacing: 0) {
                                    ForEach(Array(loggedIn.enumerated()), id: \.offset) { index, provider in
                                        HStack(spacing: 0) {
                                            NavigationLink(value: DriveFolderRoute(
                                                platform: provider.key,
                                                parentID: "",
                                                title: provider.displayName
                                            )) {
                                                providerRow(provider, logged: true, showChevron: false)
                                            }
                                            .buttonStyle(.plain)
                                            Menu {
                                                Button {
                                                    managingProvider = provider
                                                } label: {
                                                    Label(L10n.t("账号管理 / 退出登录", "Account / Sign out"), systemImage: "person.crop.circle")
                                                }
                                            } label: {
                                                Image(systemName: "ellipsis")
                                                    .font(.system(size: 15, weight: .bold))
                                                    .foregroundColor(.secondary)
                                                    .frame(width: 44, height: 44)
                                                    .contentShape(Rectangle())
                                            }
                                            .accessibilityLabel(L10n.t("账号管理", "Account"))
                                        }
                                        if index < loggedIn.count - 1 {
                                            Divider().padding(.leading, 58)
                                        }
                                    }
                                }
                                .glassCard(padding: 8, radius: 24)
                            }
                        }

                        if !loggedOut.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                ShiyunSectionHeader(
                                    title: L10n.t("登录其他网盘", "Sign in to More Drives"),
                                    subtitle: L10n.t("支持网页登录、账号密码与手动粘贴 Cookie/Token",
                                                    "Web login, password sign-in or paste Cookie/Token")
                                )
                                VStack(spacing: 0) {
                                    ForEach(Array(loggedOut.enumerated()), id: \.offset) { index, provider in
                                        NavigationLink(destination: AccountEditor(provider: provider)) {
                                            providerRow(provider, logged: false)
                                        }
                                        .buttonStyle(.plain)
                                        if index < loggedOut.count - 1 {
                                            Divider().padding(.leading, 58)
                                        }
                                    }
                                }
                                .glassCard(padding: 8, radius: 24)
                            }
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 10)
                    .padding(.bottom, 28)
                }
            }
            .navigationBarHidden(true)
            .navigationDestination(for: DriveFolderRoute.self) { route in
                DriveFolderView(
                    platform: route.platform,
                    parentID: route.parentID,
                    title: route.title
                )
            }
            .sheet(item: $managingProvider) { provider in
                NavigationView {
                    AccountEditor(provider: provider)
                }
                .navigationViewStyle(.stack)
            }
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 12) {
                IconTile(systemName: "externaldrive.fill", colors: [ShiyunPalette.mint, ShiyunPalette.sky], size: 48)
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("我的网盘", "Drives"))
                        .font(.system(size: 27, weight: .bold, design: .rounded))
                    Text(L10n.t("登录一次，随时浏览与下载", "Sign in once, browse and download anytime"))
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
                Spacer()
            }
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
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
        .glassCard(padding: 12, radius: 20)
    }

    private func providerRow(_ provider: Provider, logged: Bool, showChevron: Bool = true) -> some View {
        HStack(spacing: 12) {
            IconTile(
                systemName: logged ? "externaldrive.fill" : "plus",
                colors: providerColors(for: provider.key),
                size: 40
            )
            VStack(alignment: .leading, spacing: 3) {
                Text(provider.displayName)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(.primary)
                Text(logged
                     ? L10n.t("已登录 · 点击浏览文件", "Signed in · tap to browse files")
                     : L10n.t("去登录", "Sign in"))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer(minLength: 6)
            if logged {
                StatusPill(text: L10n.t("已登录", "Signed in"), color: ShiyunPalette.green, icon: "checkmark")
            }
            if showChevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.secondary.opacity(0.55))
            }
        }
        .padding(.vertical, 9)
        .padding(.horizontal, 4)
        .contentShape(Rectangle())
    }
}

/// 浏览某个网盘账号的个人目录；支持搜索、进入子文件夹与下载文件。
@available(iOS 16.0, *)
struct DriveFolderView: View {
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
        ZStack {
            ShiyunBackground()
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12) {
                    if let error = model.errorMessage, !error.isEmpty {
                        noticeCard(error, icon: "exclamationmark.triangle.fill", color: ShiyunPalette.red)
                    }

                    if loading {
                        HStack(spacing: 10) {
                            ProgressView()
                            Text(L10n.t("正在读取目录…", "Loading folder…"))
                                .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .glassCard(padding: 22, radius: 22)
                    } else if let message {
                        VStack(alignment: .leading, spacing: 10) {
                            noticeCard(message, icon: "exclamationmark.triangle.fill", color: ShiyunPalette.red, wrapped: false)
                            Button(L10n.t("重试", "Retry")) {
                                reloadNonce += 1
                            }
                            .buttonStyle(ShiyunSecondaryButtonStyle())
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .glassCard(padding: 18, radius: 22)
                    } else if items.isEmpty {
                        EmptyStateCard(
                            icon: "folder",
                            title: keyword.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                ? L10n.t("文件夹为空", "This folder is empty")
                                : L10n.t("没有找到匹配的文件", "No matching files"),
                            message: keyword.isEmpty
                                ? L10n.t("这个目录里暂时没有文件。", "There are no files in this folder yet.")
                                : L10n.t("换个关键词试试。", "Try a different search term."),
                            colors: [ShiyunPalette.amber, ShiyunPalette.pink]
                        )
                    } else {
                        HStack {
                            Text(L10n.t("\(items.count) 个项目", "\(items.count) items"))
                                .font(.caption.weight(.semibold))
                                .foregroundColor(.secondary)
                            Spacer()
                        }
                        .padding(.horizontal, 6)
                        VStack(spacing: 0) {
                            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                                row(for: item)
                                if index < items.count - 1 {
                                    Divider().padding(.leading, 58)
                                }
                            }
                        }
                        .glassCard(padding: 8, radius: 24)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .searchable(
            text: $keyword,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: L10n.t("搜索当前网盘文件", "Search this drive")
        )
        .task(id: "\(keyword)#\(reloadNonce)") {
            if !keyword.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                try? await Task.sleep(nanoseconds: 350_000_000)
            }
            if Task.isCancelled { return }
            await load()
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    reloadNonce += 1
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .accessibilityLabel(L10n.t("刷新", "Refresh"))
            }
        }
    }

    private func noticeCard(_ text: String, icon: String, color: Color, wrapped: Bool = true) -> some View {
        let body = HStack(alignment: .top, spacing: 9) {
            Image(systemName: icon)
                .foregroundColor(color)
            Text(text)
                .font(.footnote)
                .foregroundColor(color)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(13)
        .background(color.opacity(0.10))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        return wrapped ? AnyView(body) : AnyView(body.frame(maxWidth: .infinity))
    }

    @ViewBuilder
    private func row(for item: ResolvedItem) -> some View {
        if item.isFolder {
            NavigationLink(value: DriveFolderRoute(
                platform: platform,
                parentID: nextParentID(for: item),
                title: item.safeName
            )) {
                ItemRow(item: item, isPreparing: false, onDownload: {})
            }
            .buttonStyle(.plain)
        } else {
            let preparing = model.preparingItemIDs.contains(item.id)
            ItemRow(item: item, isPreparing: preparing) {
                model.download(item)
            }
        }
    }

    private func nextParentID(for folder: ResolvedItem) -> String {
        // 百度个人盘列表接口按路径（dir=/folder）定位，其余网盘按目录 ID 定位。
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
