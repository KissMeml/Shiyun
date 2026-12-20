import SwiftUI
import UIKit

struct ResolveView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ZStack(alignment: .topLeading) {
                        TextEditor(text: $model.linkText)
                            .frame(minHeight: 92)
                            .scrollContentBackground(.hidden)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .font(.body)
                        if model.linkText.isEmpty {
                            Text(L10n.t("粘贴网盘分享、视频链接、磁力或直链…", "Paste a cloud share, video link, magnet or direct URL…"))
                                .foregroundStyle(.tertiary)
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
                    HStack(spacing: 12) {
                        Button {
                            if let pasted = UIPasteboard.general.string, !pasted.isEmpty {
                                model.linkText = pasted
                            }
                        } label: {
                            Label(L10n.t("粘贴", "Paste"), systemImage: "doc.on.clipboard")
                        }
                        .buttonStyle(.bordered)
                        Spacer()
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
                            .foregroundStyle(.red)
                            .font(.footnote)
                    }
                }

                if let parsed = model.parsed {
                    Section {
                        if !model.note.isEmpty {
                            Text(model.note)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        if model.items.isEmpty {
                            Text(L10n.t("没有发现可下载文件", "No downloadable items were found"))
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(model.items) { item in
                                row(for: item)
                            }
                        }
                    } header: {
                        HStack {
                            Text(L10n.t("解析结果", "Results"))
                            Spacer()
                            Text(Providers.name(for: parsed.platform))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("拾云 Shiyun")
            .navigationBarTitleDisplayMode(.large)
            .navigationDestination(for: ResolvedItem.self) { folder in
                ShareFolderView(folder: folder)
            }
            .toolbar {
                if model.parsed != nil || !model.items.isEmpty {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button(L10n.t("清空", "Clear"), action: model.clearResult)
                    }
                }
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
            ItemRow(item: item, isPreparing: preparing) {
                model.download(item)
            }
        }
    }
}

struct ShareFolderView: View {
    @EnvironmentObject private var model: AppModel
    let folder: ResolvedItem
    @State private var items: [ResolvedItem] = []
    @State private var loading = true
    @State private var message: String?

    var body: some View {
        List {
            if loading {
                HStack(spacing: 10) {
                    ProgressView()
                    Text(L10n.t("正在读取目录…", "Loading folder…"))
                        .foregroundStyle(.secondary)
                }
            } else if let message {
                VStack(alignment: .leading, spacing: 8) {
                    Label(message, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                        .font(.footnote)
                    Button(L10n.t("重试", "Retry")) {
                        Task { await load() }
                    }
                    .buttonStyle(.bordered)
                }
            } else if items.isEmpty {
                Text(L10n.t("文件夹为空", "This folder is empty"))
                    .foregroundStyle(.secondary)
            } else {
                Section {
                    ForEach(items) { item in
                        if item.isFolder {
                            NavigationLink(value: item) {
                                ItemRow(item: item, isPreparing: false, onDownload: {})
                            }
                        } else {
                            let preparing = model.preparingItemIDs.contains(item.id)
                            ItemRow(item: item, isPreparing: preparing) {
                                model.download(item)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(folder.safeName)
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    Task { await load() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .accessibilityLabel(L10n.t("刷新", "Refresh"))
            }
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
