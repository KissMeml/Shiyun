import SwiftUI

struct SaveToDriveRequest: Identifiable {
    let id = UUID()
    let item: ResolvedItem
    let platform: String
}

/// 转存到网盘目录选择器：浏览当前账号的个人网盘目录（只进文件夹），
/// 确认后把解析结果里选中的文件保存到当前目录。
/// 与 Android 各平台 SaveSheet 等价，统一走 Go 解析核心的 ListDriveDir / SaveShareToDrive。
struct SaveToDriveSheet: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss

    let item: ResolvedItem
    let platform: String

    @State private var folderStack: [FolderCrumb] = []
    @State private var folders: [ResolvedItem] = []
    @State private var loading = true
    @State private var saving = false
    @State private var errorMessage: String?

    struct FolderCrumb: Hashable {
        let id: String
        let title: String
    }

    private static let supportedPlatforms: Set<String> = [
        "quark", "uc", "xunlei", "baidu", "c139", "pan123", "pan115", "guangya",
    ]

    static func supports(_ platform: String) -> Bool {
        supportedPlatforms.contains(platform.lowercased())
    }

    private var cookie: String {
        model.cookie(for: platform)
    }

    private var currentFolderID: String {
        folderStack.last?.id ?? ""
    }

    private var currentPathTitle: String {
        guard let last = folderStack.last else {
            return Providers.name(for: platform)
        }
        return "\(Providers.name(for: platform)) / \(last.title)"
    }

    var body: some View {
        NavigationView {
            List {
                Section {
                    HStack(spacing: 8) {
                        Text(L10n.t("待转存文件", "File"))
                            .foregroundColor(.secondary)
                        Spacer(minLength: 8)
                        Text(item.safeName)
                            .lineLimit(2)
                            .multilineTextAlignment(.trailing)
                    }
                    HStack(spacing: 8) {
                        Text(L10n.t("保存到", "Destination"))
                            .foregroundColor(.secondary)
                        Spacer(minLength: 8)
                        Text(currentPathTitle)
                            .lineLimit(2)
                            .multilineTextAlignment(.trailing)
                    }
                }

                if cookie.isEmpty {
                    Section {
                        Label(
                            L10n.t("请先在「网盘」页登录\(Providers.name(for: platform))后再转存", "Sign in to \(Providers.name(for: platform)) from the Drives tab first"),
                            systemImage: "exclamationmark.triangle.fill"
                        )
                        .foregroundColor(.orange)
                        .font(.footnote)
                    }
                }

                if let errorMessage {
                    Section {
                        Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                            .foregroundColor(.red)
                            .font(.footnote)
                    }
                }

                Section {
                    if !folderStack.isEmpty {
                        Button {
                            folderStack.removeLast()
                        } label: {
                            Label(L10n.t("返回上一级", "Parent folder"), systemImage: "arrow.up.left")
                        }
                    }
                    if loading {
                        HStack(spacing: 10) {
                            ProgressView()
                            Text(L10n.t("正在读取目录…", "Loading folder…"))
                                .foregroundColor(.secondary)
                        }
                    } else if folders.isEmpty {
                        Text(L10n.t("当前目录没有子文件夹，可直接转存到此处。", "No subfolders here; you can save to this folder directly."))
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(folders) { folder in
                            Button {
                                enter(folder)
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: "folder.fill")
                                        .foregroundColor(.accentColor)
                                    Text(folder.safeName)
                                        .lineLimit(2)
                                    Spacer(minLength: 6)
                                    Image(systemName: "chevron.right")
                                        .font(.caption.weight(.semibold))
                                        .foregroundColor(.secondary)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                } header: {
                    Text(L10n.t("选择目标目录", "Choose folder"))
                }

                Section {
                    Button {
                        save()
                    } label: {
                        HStack(spacing: 8) {
                            if saving {
                                ProgressView()
                            } else {
                                Image(systemName: "externaldrive.badge.plus")
                            }
                            Text(saving
                                 ? L10n.t("正在转存…", "Saving…")
                                 : L10n.t("转存到当前目录", "Save to this folder"))
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(saving || loading || cookie.isEmpty)
                } footer: {
                    Text(L10n.t(
                        "转存会写入你当前登录的网盘账号，和 Android 的「转存到网盘」功能一致。",
                        "Saving writes into your signed-in drive account, matching Android's Save to Drive."
                    ))
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(L10n.t("转存到网盘", "Save to Drive"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.t("取消", "Cancel")) {
                        dismiss()
                    }
                    .disabled(saving)
                }
            }
            .task(id: currentFolderID) {
                await loadFolders()
            }
        }
        .navigationViewStyle(.stack)
    }

    private func targetDirID(for folder: ResolvedItem) -> String {
        if platform == "baidu", let path = folder.path, !path.isEmpty {
            return path
        }
        return folder.rawId ?? folder.id
    }

    private func enter(_ folder: ResolvedItem) {
        folderStack.append(FolderCrumb(id: targetDirID(for: folder), title: folder.safeName))
    }

    @MainActor
    private func loadFolders() async {
        loading = true
        errorMessage = nil
        guard !cookie.isEmpty else {
            folders = []
            loading = false
            return
        }
        do {
            let all = try await model.listDriveDir(
                platform: platform,
                cookie: cookie,
                parentID: currentFolderID,
                keyword: ""
            )
            folders = all.filter { $0.isFolder }
        } catch {
            folders = []
            errorMessage = error.localizedDescription
        }
        loading = false
    }

    private func save() {
        guard !saving else { return }
        saving = true
        errorMessage = nil
        let target = currentFolderID
        Task { @MainActor in
            do {
                try await model.saveShareToDrive(item: item, platform: platform, targetDirID: target)
                saving = false
                model.showToast(L10n.t(
                    "已转存到\(Providers.name(for: platform))",
                    "Saved to \(Providers.name(for: platform))"
                ))
                dismiss()
            } catch {
                saving = false
                errorMessage = error.localizedDescription
            }
        }
    }
}
