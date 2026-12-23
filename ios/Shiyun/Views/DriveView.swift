#if compiler(>=6.2)

import SwiftUI

/// 网盘目录路由（iOS 26 原生 NavigationStack value 导航）。
@available(iOS 26.0, *)
struct DriveFolderRoute: Hashable {
    let platform: String
    let parentID: String
    let title: String
}

/// 网盘 Tab：列出已登录网盘，点进去浏览个人网盘目录并下载文件。
@available(iOS 26.0, *)
struct DriveView: View {
    @EnvironmentObject private var model: AppModel

    private static let browsablePlatforms: Set<String> = [
        "quark", "uc", "xunlei", "baidu", "pan123", "c139", "pan115",
        "aliyun", "tianyi", "weiyun", "wopan", "ctfile", "guangya", "lanzou", "pikpak",
        "ilanzou", "feijipan",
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
            List {
                Section {
                    LabeledContent(L10n.t("已登录网盘", "Signed in"), value: "\(loggedIn.count)")
                    LabeledContent(L10n.t("支持浏览", "Browsable"), value: "\(Self.browsablePlatforms.count)")
                }

                if loggedIn.isEmpty {
                    Section {
                        ContentUnavailableView(
                            L10n.t("还没有登录网盘", "No drive signed in yet"),
                            systemImage: "externaldrive.badge.plus",
                            description: Text(L10n.t(
                                "在下方选择网盘登录，登录后即可在这里浏览文件并直接下载。",
                                "Sign in below to browse folders and download files directly here."
                            ))
                        )
                    }
                } else {
                    Section {
                        ForEach(loggedIn, id: \.key) { provider in
                            HStack(spacing: 0) {
                                NavigationLink(value: DriveFolderRoute(
                                    platform: provider.key,
                                    parentID: "",
                                    title: provider.displayName
                                )) {
                                    providerRow(provider, logged: true, showChevron: false)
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
                    } header: {
                        Text(L10n.t("我的网盘", "My Drives"))
                    } footer: {
                        Text(L10n.t("点击进入根目录，支持逐级浏览、搜索与下载", "Tap to browse folders, search and download"))
                    }
                }

                if !loggedOut.isEmpty {
                    Section {
                        ForEach(loggedOut, id: \.key) { provider in
                            NavigationLink(value: provider) {
                                providerRow(provider, logged: false, showChevron: false)
                            }
                        }
                    } header: {
                        Text(L10n.t("登录其他网盘", "Sign in to More Drives"))
                    } footer: {
                        Text(L10n.t("支持网页登录或账号密码登录", "Web login or password sign-in"))
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(L10n.t("我的网盘", "Drives"))
            .navigationDestination(for: DriveFolderRoute.self) { route in
                DriveFolderView(
                    platform: route.platform,
                    parentID: route.parentID,
                    title: route.title
                )
            }
            .navigationDestination(for: Provider.self) { provider in
                AccountEditor(provider: provider).id(provider.key)
            }
            .sheet(item: $managingProvider) { provider in
                NavigationStack {
                    AccountEditor(provider: provider)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button(L10n.t("完成", "Done")) {
                                    managingProvider = nil
                                }
                            }
                        }
                }
            }
        }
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
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }
}

/// 浏览某个网盘账号的个人目录；支持搜索、进入子文件夹与下载文件。
@available(iOS 26.0, *)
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
        List {
            if let error = model.errorMessage, !error.isEmpty {
                Section {
                    Label(error, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(ShiyunPalette.red)
                        .font(.footnote)
                }
            }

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
                        reloadNonce += 1
                    }
                    .buttonStyle(.glass)
                }
            } else if items.isEmpty {
                ContentUnavailableView(
                    keyword.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        ? L10n.t("文件夹为空", "This folder is empty")
                        : L10n.t("没有找到匹配的文件", "No matching files"),
                    systemImage: "folder",
                    description: Text(keyword.isEmpty
                        ? L10n.t("这个目录里暂时没有文件。", "There are no files in this folder yet.")
                        : L10n.t("换个关键词试试。", "Try a different search term."))
                )
            } else {
                Section {
                    ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                        row(for: item)
                    }
                } header: {
                    Text(L10n.t("\(items.count) 个项目", "\(items.count) items"))
                }
            }
        }
        .listStyle(.insetGrouped)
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
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    reloadNonce += 1
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .accessibilityLabel(L10n.t("刷新", "Refresh"))
            }
        }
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
        } else {
            let preparing = model.preparingItemIDs.contains(item.id)
            ItemRow(item: item, isPreparing: preparing, onDownload: {
                model.download(item)
            })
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

#endif
