import SwiftUI

/// 网盘 Tab：列出已登录网盘，点进去浏览个人网盘目录并下载文件。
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

    var body: some View {
        NavigationView {
            List {
                if loggedIn.isEmpty {
                    Section {
                        VStack(alignment: .leading, spacing: 8) {
                            Label(L10n.t("还没有登录网盘", "No drive signed in yet"), systemImage: "externaldrive")
                                .font(.headline)
                            Text(L10n.t(
                                "在下方选择网盘登录，或到「设置 → 网盘账号」登录；登录后即可在这里浏览文件并下载。",
                                "Sign in below or in Settings › Cloud Drives; signed-in drives can be browsed and downloaded here."
                            ))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                } else {
                    Section {
                        ForEach(loggedIn) { provider in
                            NavigationLink(destination: DriveFolderView(
                                platform: provider.key,
                                title: provider.displayName
                            )) {
                                HStack(spacing: 12) {
                                    Image(systemName: "externaldrive.fill")
                                        .font(.title3)
                                        .foregroundStyle(Color.accentColor)
                                        .frame(width: 28)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(provider.displayName)
                                            .font(.subheadline)
                                        Text(L10n.t("已登录 · 点击浏览文件", "Signed in · tap to browse files"))
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.green)
                                }
                                .padding(.vertical, 2)
                            }
                        }
                    } header: {
                        Text(L10n.t("我的网盘", "My Drives"))
                    } footer: {
                        Text(L10n.t(
                            "点击网盘查看根目录，文件夹可逐级进入，文件可点击下载按钮保存到「下载」。",
                            "Tap a drive to open its root folder, enter folders, and download files to Downloads."
                        ))
                    }
                }

                if !loggedOut.isEmpty {
                    Section {
                        ForEach(loggedOut) { provider in
                            NavigationLink(destination: AccountEditor(provider: provider)) {
                                HStack(spacing: 12) {
                                    Image(systemName: "plus.circle.fill")
                                        .font(.title3)
                                        .foregroundStyle(Color.accentColor)
                                        .frame(width: 28)
                                    Text(provider.displayName)
                                        .font(.subheadline)
                                    Spacer()
                                    Text(L10n.t("去登录", "Sign in"))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    } header: {
                        Text(L10n.t("登录其他网盘", "Sign in to More Drives"))
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(L10n.t("网盘", "Drives"))
        }
        .navigationViewStyle(.stack)
    }
}

/// 浏览某个网盘账号的个人目录；支持搜索、进入子文件夹与下载文件。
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
                        .foregroundStyle(.red)
                        .font(.footnote)
                }
            }

            if loading {
                Section {
                    HStack(spacing: 10) {
                        ProgressView()
                        Text(L10n.t("正在读取目录…", "Loading folder…"))
                            .foregroundStyle(.secondary)
                    }
                }
            } else if let message {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Label(message, systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                            .font(.footnote)
                        Button(L10n.t("重试", "Retry")) {
                            reloadNonce += 1
                        }
                        .buttonStyle(.bordered)
                    }
                }
            } else if items.isEmpty {
                Section {
                    Text(keyword.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                         ? L10n.t("文件夹为空", "This folder is empty")
                         : L10n.t("没有找到匹配的文件", "No matching files"))
                        .foregroundStyle(.secondary)
                }
            } else {
                Section {
                    ForEach(items) { item in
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

    @ViewBuilder
    private func row(for item: ResolvedItem) -> some View {
        if item.isFolder {
            NavigationLink(destination: DriveFolderView(
                platform: platform,
                parentID: nextParentID(for: item),
                title: item.safeName
            )) {
                ItemRow(item: item, isPreparing: false, onDownload: {})
            }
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
            message = L10n.t("请先在「设置 → 网盘账号」登录该网盘", "Sign in to this drive in Settings › Cloud Drives first")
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
