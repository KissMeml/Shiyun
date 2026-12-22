#if compiler(>=6.2)

import SwiftUI

@available(iOS 26.0, *)
struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    @AppStorage("ios_download_threads") private var downloadThreads = 0
    @State private var showLogSheet = false

    private var videoProviders: [Provider] { Providers.all.filter { $0.kind == .video } }
    private var githubProviders: [Provider] { Providers.all.filter { $0.kind == .github } }

    private var appVersion: String {
        let short = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""
        return build.isEmpty || build == short ? short : "\(short) (\(build))"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker(L10n.t("下载线程数", "Download threads"), selection: $downloadThreads) {
                        Text(L10n.t("自动", "Auto")).tag(0)
                        Text("4").tag(4)
                        Text("8").tag(8)
                        Text("16").tag(16)
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text(L10n.t("下载", "Downloads"))
                } footer: {
                    Text(L10n.t(
                        "自动模式最多 16 个分片连接；改小可降低网盘限流风险。修改只影响之后新添加的任务。",
                        "Auto uses up to 16 segment connections; lower it if a provider rate-limits you. Applies to new downloads only."
                    ))
                }

                Section {
                    Picker(L10n.t("界面语言", "Language"), selection: $model.language) {
                        ForEach(AppLanguage.allCases) { lang in
                            Text(lang.label).tag(lang)
                        }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text(L10n.t("界面语言", "Language"))
                }

                Section {
                    ForEach(Array(videoProviders.enumerated()), id: \.offset) { _, provider in
                        NavigationLink {
                            AccountEditor(provider: provider)
                        } label: {
                            providerLabel(provider)
                        }
                    }
                } header: {
                    Text(L10n.t("视频与社交平台", "Video & Social"))
                } footer: {
                    Text(L10n.t("多数视频链接无需登录即可解析，填写 Cookie 可解锁更高清晰度。",
                                "Most video links resolve without login; cookies unlock higher quality."))
                }

                Section {
                    ForEach(Array(githubProviders.enumerated()), id: \.offset) { _, provider in
                        NavigationLink {
                            AccountEditor(provider: provider)
                        } label: {
                            providerLabel(provider)
                        }
                    }
                } header: {
                    Text("GitHub")
                } footer: {
                    Text(L10n.t("可选令牌用于提升 GitHub API 限额。", "Optional token raises the GitHub API rate limit."))
                }

                Section {
                    NavigationLink {
                        SupportView()
                    } label: {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L10n.t("支持开发与求星标", "Support development & star"))
                                Text(L10n.t("微信 / 支付宝赞赏码与 GitHub Star", "WeChat / Alipay QR & GitHub star"))
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        } icon: {
                            Image(systemName: "heart.fill")
                                .foregroundStyle(ShiyunPalette.pink)
                        }
                    }
                    Link(destination: URL(string: "https://github.com/KissMeml/Shiyun")!) {
                        Label {
                            Text(L10n.t("项目仓库", "Repository"))
                        } icon: {
                            Image(systemName: "chevron.left.forwardslash.chevron.right")
                                .foregroundStyle(ShiyunPalette.blue)
                        }
                    }
                } header: {
                    Text(L10n.t("支持与关于", "Support & About"))
                } footer: {
                    Text("Shiyun 拾云 v\(appVersion) · AGPL-3.0")
                }

                Section {
                    Button {
                        showLogSheet = true
                    } label: {
                        Label(L10n.t("导出诊断日志", "Export Diagnostics"), systemImage: "square.and.arrow.up")
                    }
                } header: {
                    Text(L10n.t("诊断", "Diagnostics"))
                } footer: {
                    Text(L10n.t(
                        "下载失败时可导出日志排查；日志只包含下载状态、保存路径和系统错误码，不含 Cookie 或登录令牌。",
                        "Export logs when a download fails. Logs include download states, save paths and system error codes only, never cookies or tokens."
                    ))
                }

                Section {
                    Text(L10n.t(
                        "解析与下载均在本机完成，不上传链接、文件名、Cookie 或账号信息；不含上游匿名统计、社区与版本策略服务。",
                        "Parsing and downloading happen on-device. Links, filenames, cookies and accounts are never uploaded. No upstream analytics, community or version-policy services are included."
                    ))
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    Text(L10n.t(
                        "下载核心：三端统一使用 TurboDL（MIT）原生引擎；本项目基于 YunGet 二次开发，遵循 AGPL-3.0。",
                        "Downloads use the shared TurboDL (MIT) engine on all platforms. Based on YunGet, licensed under AGPL-3.0."
                    ))
                    .font(.caption)
                    .foregroundColor(.secondary)
                } header: {
                    Text(L10n.t("隐私与开源", "Privacy & Open Source"))
                }
            }
            .navigationTitle(L10n.t("设置", "Settings"))
            .sheet(isPresented: $showLogSheet) {
                ShareSheet(activityItems: [ShiyunLog.exportURL()])
            }
        }
    }

    private func providerLabel(_ provider: Provider) -> some View {
        HStack(spacing: 11) {
            IconTile(systemName: "externaldrive.fill", colors: providerColors(for: provider.key), size: 36)
            Text(provider.displayName)
                .font(.system(size: 14.5, weight: .medium, design: .rounded))
                .lineLimit(2)
            Spacer(minLength: 6)
            if !model.cookie(for: provider.key).isEmpty {
                StatusPill(text: L10n.t("已登录", "On"), color: ShiyunPalette.green, icon: "checkmark")
            }
        }
    }
}

#endif
