import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var model: AppModel

    private var driveProviders: [Provider] { Providers.all.filter { $0.kind == .drive } }
    private var videoProviders: [Provider] { Providers.all.filter { $0.kind == .video } }
    private var githubProviders: [Provider] { Providers.all.filter { $0.kind == .github } }

    var body: some View {
        NavigationView {
            Form {
                Section {
                    Picker(L10n.t("界面语言", "Language"), selection: $model.language) {
                        ForEach(AppLanguage.allCases) { lang in
                            Text(lang.label).tag(lang)
                        }
                    }
                } header: {
                    Text(L10n.t("通用", "General"))
                }

                accountSection(
                    title: L10n.t("网盘账号", "Cloud Drives"),
                    footer: L10n.t("凭证使用 iOS 钥匙串加密保存，仅在本机解析与下载时使用。",
                                   "Credentials are stored in the iOS Keychain and only used on-device."),
                    providers: driveProviders
                )

                accountSection(
                    title: L10n.t("视频与社交平台", "Video & Social"),
                    footer: L10n.t("多数视频链接无需登录即可解析，填写 Cookie 可解锁更高清晰度。",
                                   "Most video links resolve without login; cookies unlock higher quality."),
                    providers: videoProviders
                )

                accountSection(
                    title: "GitHub",
                    footer: L10n.t("Optional token raises the GitHub API rate limit.",
                                   "Optional token raises the GitHub API rate limit."),
                    providers: githubProviders
                )

                Section {
                    infoRow(L10n.t("应用", "App"), value: "Shiyun 拾云")
                    infoRow(L10n.t("版本", "Version"), value: "0.1.0")
                    Link(destination: URL(string: "https://github.com/KissMeml/Shiyun")!) {
                        infoRow(L10n.t("项目仓库", "Repository"), value: "KissMeml/Shiyun")
                    }
                } header: {
                    Text(L10n.t("关于", "About"))
                }

                Section {
                    Text(L10n.t(
                        "解析与下载均在本机完成，不上传链接、文件名、Cookie 或账号信息；不含上游匿名统计、社区与版本策略服务。",
                        "Parsing and downloading happen on-device. Links, filenames, cookies and accounts are never uploaded. No upstream analytics, community or version-policy services are included."
                    ))
                    Text(L10n.t(
                        "下载核心：iOS 端使用系统 URLSession；Windows/Android 使用 TurboDL（MIT）。本项目基于 YunGet 二次开发，遵循 AGPL-3.0。",
                        "Downloads use URLSession on iOS and TurboDL (MIT) on Windows/Android. Based on YunGet, licensed under AGPL-3.0."
                    ))
                } header: {
                    Text(L10n.t("隐私与开源", "Privacy & Open Source"))
                }
            }
            .navigationTitle(L10n.t("设置", "Settings"))
        }
        .navigationViewStyle(.stack)
    }

    private func infoRow(_ title: String, value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private func accountSection(title: String, footer: String, providers: [Provider]) -> some View {
        Section {
            ForEach(providers) { provider in
                NavigationLink(destination: AccountEditor(provider: provider)) {
                    HStack {
                        Text(provider.displayName)
                        Spacer()
                        if !model.cookie(for: provider.key).isEmpty {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.green)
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

struct AccountEditor: View {
    @EnvironmentObject private var model: AppModel
    let provider: Provider
    @State private var value = ""
    @State private var checking = false
    @State private var result: String?
    @State private var resultOK = false
    @State private var saved = false

    var body: some View {
        Form {
            Section {
                TextEditor(text: $value)
                    .frame(minHeight: 130)
                    .font(.system(.footnote, design: .monospaced))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .hideScrollContentBackground()
            } header: {
                Text(provider.displayName)
            } footer: {
                Text(provider.hint)
            }

            Section {
                Button {
                    model.saveAccount(platform: provider.key, value: value)
                    saved = true
                    result = nil
                } label: {
                    Label(saved ? L10n.t("已保存", "Saved") : L10n.t("保存", "Save"), systemImage: "checkmark.circle")
                }
                Button {
                    verify()
                } label: {
                    if checking {
                        ProgressView()
                    } else {
                        Label(L10n.t("验证登录态", "Verify Login"), systemImage: "checkmark.shield")
                    }
                }
                .disabled(checking || value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                if let result {
                    Label(result, systemImage: resultOK ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(resultOK ? .green : .orange)
                        .font(.footnote)
                }
            }
        }
        .navigationTitle(provider.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            value = model.cookie(for: provider.key)
        }
        .onChange(of: value) { _ in
            saved = false
        }
    }

    private func verify() {
        checking = true
        result = nil
        let cookie = value
        let platform = provider.key
        Task {
            do {
                let payload = try await model.verifyCookie(platform: platform, value: cookie)
                resultOK = payload.ok
                if payload.ok {
                    result = payload.nickname.isEmpty
                        ? L10n.t("登录状态有效", "Login is valid")
                        : "\(L10n.t("已登录", "Signed in")): \(payload.nickname)"
                    model.saveAccount(platform: platform, value: cookie)
                    saved = true
                } else {
                    result = L10n.t("未通过登录验证", "Login check did not pass")
                }
            } catch {
                resultOK = false
                result = error.localizedDescription
            }
            checking = false
        }
    }
}
