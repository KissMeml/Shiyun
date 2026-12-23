#if compiler(>=6.2)

import SwiftUI
import UIKit

/// iOS 26 原生 UI：系统导航栏 + List 表单 + Liquid Glass 按钮。
@available(iOS 26.0, *)
struct ResolveView: View {
    @EnvironmentObject private var model: AppModel
    @State private var showScanner = false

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
                if model.parsed != nil || !model.items.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(L10n.t("清空", "Clear"), action: model.clearResult)
                    }
                }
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
            ItemRow(item: item, isPreparing: preparing) {
                model.download(item)
            }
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
