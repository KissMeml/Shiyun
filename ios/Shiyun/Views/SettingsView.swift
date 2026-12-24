#if compiler(>=6.2)

import SwiftUI

@available(iOS 26.0, *)
struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    @AppStorage("ios_download_threads") private var downloadThreads = 0
    @AppStorage(DownloadSettings.maxActiveTasksKey) private var maxActiveTasks = 3
    @AppStorage(DownloadSettings.speedLimitKBpsKey) private var speedLimitKBps = 0
    @AppStorage(DownloadSettings.retryCountKey) private var retryCount = 5
    @AppStorage(DownloadSettings.slowStartKey) private var slowStart = false
    @State private var showLogSheet = false
    @State private var showLogViewer = false
    @State private var showSpeedProbe = false
    @State private var showAnnouncements = false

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
                        Text("16").tag(16)
                        Text("32").tag(32)
                        Text("64").tag(64)
                        Text("128").tag(128)
                        Text("256").tag(256)
                        Text("512").tag(512)
                    }
                    NavigationLink(destination: ProviderConcurrencyView()) {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L10n.t("分网盘并发", "Per-drive concurrency"))
                                Text(L10n.t("按网盘单独调高/调低，或关闭安全兜底", "Tune each drive or disable safe caps"))
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        } icon: {
                            Image(systemName: "slider.horizontal.3")
                        }
                    }
                } header: {
                    Text(L10n.t("下载", "Downloads"))
                } footer: {
                    Text(L10n.t(
                        "自动模式按网盘安全上限：夸克/123/139 等 32，天翼/微云/沃盘 64，迅雷 8、百度 4；手动可选 16–512 线程，并可在「分网盘并发」里按单个网盘覆盖或关闭安全兜底（HLS/DASH 媒体仍最多 16 路）。修改只影响之后新添加的任务。",
                        "Auto follows per-provider safe caps: Quark/123/139 up to 32, Tianyi/Weiyun/WoPan 64, Xunlei 8, Baidu 4; manual choices 16–512 threads, with per-drive overrides or safe-cap toggle under Per-drive concurrency (HLS/DASH media still max 16). Applies to new downloads only."
                    ))
                }

                Section {
                    Picker(L10n.t("最大同时下载任务数", "Max concurrent downloads"), selection: $maxActiveTasks) {
                        ForEach(DownloadSettings.maxActiveTasksOptions, id: \.self) { value in
                            Text("\(value)").tag(value)
                        }
                    }
                    Picker(L10n.t("下载速度限制", "Speed limit"), selection: $speedLimitKBps) {
                        Text(L10n.t("不限速", "Unlimited")).tag(0)
                        ForEach(DownloadSettings.speedLimitKBpsOptions.filter { $0 > 0 }, id: \.self) { value in
                            Text("\(value) KB/s").tag(value)
                        }
                    }
                    Picker(L10n.t("失败自动重试", "Auto-retry on failure"), selection: $retryCount) {
                        ForEach(DownloadSettings.retryCountOptions, id: \.self) { value in
                            Text("\(value)").tag(value)
                        }
                    }
                    Toggle(L10n.t("慢启动（先少连接再并发）", "Slow start (fewer connections first)"), isOn: $slowStart)
                } header: {
                    Text(L10n.t("传输", "Transfer"))
                } footer: {
                    Text(L10n.t(
                        "同时任务数、全局限速与重试次数立即作用于新提交的任务；慢启动只影响 HTTP 直链任务。",
                        "Concurrency, speed limit and retries apply to newly submitted tasks; slow start affects HTTP direct-link tasks only."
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
                    ForEach(videoProviders, id: \.key) { provider in
                        NavigationLink(value: provider) {
                            providerLabel(provider)
                        }
                    }
                } header: {
                    Text(L10n.t("视频与社交平台", "Video & Social"))
                } footer: {
                    Text(L10n.t("多数视频链接无需登录即可解析；小红书、哔哩哔哩支持网页登录获取高清。",
                                "Most video links resolve without login; Xiaohongshu and Bilibili support web login for HD."))
                }

                Section {
                    ForEach(githubProviders, id: \.key) { provider in
                        NavigationLink(value: provider) {
                            providerLabel(provider)
                        }
                    }
                } header: {
                    Text("GitHub")
                } footer: {
                    Text(L10n.t("公开仓库与 Release 无需登录即可解析。", "Public repositories and releases resolve without signing in."))
                }

                Section {
                    Button {
                        model.checkForUpdateManually()
                    } label: {
                        Label(
                            model.isCheckingUpdate
                                ? L10n.t("正在检测更新…", "Checking for updates…")
                                : L10n.t("检测更新", "Check for updates"),
                            systemImage: "arrow.triangle.2.circlepath"
                        )
                    }
                    .disabled(model.isCheckingUpdate)
                    Button {
                        showAnnouncements = true
                    } label: {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L10n.t("官方公告", "Announcements"))
                                Text(L10n.t("查看维护通知、更新说明与已知问题", "Maintenance notices, release notes and known issues"))
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        } icon: {
                            Image(systemName: "megaphone.fill")
                                .foregroundStyle(ShiyunPalette.blue)
                        }
                    }
                    Button {
                        model.replayOnboarding()
                    } label: {
                        Label(L10n.t("重新查看新手引导", "Replay onboarding"), systemImage: "book")
                    }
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
                    Link(destination: ShiyunLinks.website) {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L10n.t("拾云官网", "Official website"))
                                Text("kissmeml.github.io/Shiyun")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        } icon: {
                            Image(systemName: "globe")
                                .foregroundStyle(ShiyunPalette.blue)
                        }
                    }
                    Link(destination: ShiyunLinks.repository) {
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
                    // 隐藏入口：长按版本号 1.2 秒打开连接数诊断。
                    Text("Shiyun 拾云 v\(appVersion) · AGPL-3.0")
                        .onLongPressGesture(minimumDuration: 1.2) { showSpeedProbe = true }
                }

                Section {
                    Button {
                        showLogViewer = true
                    } label: {
                        Label(L10n.t("查看全部日志", "View All Logs"), systemImage: "doc.text.magnifyingglass")
                    }
                    Button {
                        showLogSheet = true
                    } label: {
                        Label(L10n.t("导出全部日志", "Export All Logs"), systemImage: "square.and.arrow.up")
                    }
                } header: {
                    Text(L10n.t("诊断与日志", "Diagnostics & Logs"))
                } footer: {
                    Text(L10n.t(
                        "日志记录解析、下载、登录与诊断全过程；不包含 Cookie、令牌或密码，直链只记录主机名。可在日志页实时查看并一键分享导出。",
                        "Logs cover resolve, downloads, login and diagnostics. Cookies, tokens and passwords are never logged; direct links are reduced to host names. View live logs in-app and export with one tap."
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
            .navigationDestination(for: Provider.self) { provider in
                AccountEditor(provider: provider).id(provider.key)
            }
            .sheet(isPresented: $showAnnouncements) {
                AnnouncementsView()
            }
            .sheet(isPresented: $showLogSheet) {
                ShareSheet(activityItems: [ShiyunLog.exportURL()])
            }
            .sheet(isPresented: $showLogViewer) {
                LogViewerView()
            }
            .sheet(isPresented: $showSpeedProbe) {
                SpeedProbeView().environmentObject(model)
            }
        }
    }

    private func providerLabel(_ provider: Provider) -> some View {
        HStack(spacing: 11) {
            ProviderLogoTile(platform: provider.key, size: 36)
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
