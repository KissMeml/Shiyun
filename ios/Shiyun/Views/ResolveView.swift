import SwiftUI
import UIKit

struct ResolveView: View {
    @EnvironmentObject private var model: AppModel
    @State private var showScanner = false

    var body: some View {
        NavigationView {
            ZStack {
                ShiyunBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        hero
                        inputCard
                        if let error = model.errorMessage {
                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundColor(ShiyunPalette.red)
                                Text(error)
                                    .font(.footnote)
                                    .foregroundColor(ShiyunPalette.red)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .padding(14)
                            .background(ShiyunPalette.red.opacity(0.10))
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                        if let parsed = model.parsed {
                            resultSection(parsed)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 10)
                    .padding(.bottom, 28)
                }
            }
            .navigationBarHidden(true)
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
                        Button(L10n.t("关闭", "Close")) {
                            showScanner = false
                        }
                    }
                }
            }
            .navigationViewStyle(.stack)
        }
    }

    private var hero: some View {
        HStack(alignment: .center, spacing: 13) {
            IconTile(systemName: "cloud.fill", colors: [ShiyunPalette.blue, ShiyunPalette.sky], size: 52)
            VStack(alignment: .leading, spacing: 3) {
                Text(L10n.t("拾云 Shiyun", "Shiyun"))
                    .font(.system(size: 27, weight: .bold, design: .rounded))
                Text(L10n.t("链接变文件，全程本机完成", "Turn links into local files, on-device"))
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
            Spacer()
        }
        .padding(.top, 4)
    }

    private var inputCard: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack(spacing: 8) {
                Image(systemName: "link")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(ShiyunPalette.blue)
                Text(L10n.t("分享链接 / 直链", "Share link / direct URL"))
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                Spacer()
                if model.parsed != nil || !model.items.isEmpty {
                    Button(L10n.t("清空", "Clear"), action: model.clearResult)
                        .font(.caption.weight(.semibold))
                        .foregroundColor(.secondary)
                }
            }

            ZStack(alignment: .topLeading) {
                TextEditor(text: $model.linkText)
                    .frame(minHeight: 108)
                    .padding(7)
                    .hideScrollContentBackground()
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.system(size: 15))
                    .background(Color(UIColor.tertiarySystemFill))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                if model.linkText.isEmpty {
                    Text(L10n.t("粘贴网盘分享、视频链接、磁力或直链…", "Paste a cloud share, video link, magnet or direct URL…"))
                        .foregroundColor(.secondary.opacity(0.72))
                        .font(.system(size: 15))
                        .padding(.top, 15)
                        .padding(.leading, 12)
                        .padding(.trailing, 12)
                        .allowsHitTesting(false)
                }
            }

            HStack(spacing: 9) {
                Image(systemName: "key.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.secondary)
                TextField(
                    L10n.t("提取码 / 密码（可选）", "Share code / password (optional)"),
                    text: $model.password
                )
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .font(.system(size: 14))
            }
            .padding(.horizontal, 13)
            .frame(minHeight: 44)
            .background(Color(UIColor.tertiarySystemFill))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

            HStack(spacing: 9) {
                Button {
                    if let pasted = UIPasteboard.general.string, !pasted.isEmpty {
                        model.linkText = pasted
                    }
                } label: {
                    Label(L10n.t("粘贴", "Paste"), systemImage: "doc.on.clipboard")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(ShiyunSecondaryButtonStyle())

                Button {
                    showScanner = true
                } label: {
                    Label(L10n.t("扫码", "Scan"), systemImage: "qrcode.viewfinder")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(ShiyunSecondaryButtonStyle())
            }

            Button(action: model.resolve) {
                HStack(spacing: 8) {
                    if model.isResolving {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "sparkles")
                    }
                    Text(model.isResolving ? L10n.t("正在解析…", "Resolving…") : L10n.t("开始解析", "Resolve Link"))
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(ShiyunPrimaryButtonStyle())
            .disabled(model.isResolving || model.linkText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

            Text(L10n.t(
                "解析与下载都在本机完成，网盘凭证仅保存在本机钥匙串。",
                "Parsing and downloads run on-device. Drive credentials stay in this device's Keychain."
            ))
            .font(.caption2)
            .foregroundColor(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
        .glassCard(padding: 17, radius: 26)
    }

    @ViewBuilder
    private func resultSection(_ parsed: ParsedLink) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 10) {
                ShiyunSectionHeader(
                    title: L10n.t("解析结果", "Results"),
                    subtitle: model.note.isEmpty ? nil : model.note
                )
                Spacer(minLength: 4)
                StatusPill(
                    text: Providers.name(for: parsed.platform),
                    color: ShiyunPalette.blue,
                    icon: "checkmark.circle.fill"
                )
            }
            if model.items.isEmpty {
                EmptyStateCard(
                    icon: "tray",
                    title: L10n.t("没有可下载文件", "No files found"),
                    message: L10n.t("换一个链接、补充提取码，或检查账号登录状态后再试。",
                                    "Try another link, enter the share code, or check your drive sign-in.")
                )
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(model.items.enumerated()), id: \.offset) { index, item in
                        row(for: item)
                        if index < model.items.count - 1 {
                            Divider().padding(.leading, 58)
                        }
                    }
                }
                .glassCard(padding: 8, radius: 24)
            }
        }
    }

    @ViewBuilder
    private func row(for item: ResolvedItem) -> some View {
        if item.isFolder {
            NavigationLink(destination: ShareFolderView(folder: item)) {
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
}

struct ShareFolderView: View {
    @EnvironmentObject private var model: AppModel
    let folder: ResolvedItem
    @State private var items: [ResolvedItem] = []
    @State private var loading = true
    @State private var message: String?

    var body: some View {
        ZStack {
            ShiyunBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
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
                            Label(message, systemImage: "exclamationmark.triangle.fill")
                                .foregroundColor(ShiyunPalette.red)
                                .font(.footnote)
                            Button(L10n.t("重试", "Retry")) {
                                Task { await load() }
                            }
                            .buttonStyle(ShiyunSecondaryButtonStyle())
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .glassCard(padding: 18, radius: 22)
                    } else if items.isEmpty {
                        EmptyStateCard(
                            icon: "folder",
                            title: L10n.t("文件夹为空", "Folder is empty"),
                            message: L10n.t("这个分享目录里没有可解析的文件。", "There are no files in this shared folder."),
                            colors: [ShiyunPalette.amber, ShiyunPalette.pink]
                        )
                    } else {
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

    @ViewBuilder
    private func row(for item: ResolvedItem) -> some View {
        if item.isFolder {
            NavigationLink(destination: ShareFolderView(folder: item)) {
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
