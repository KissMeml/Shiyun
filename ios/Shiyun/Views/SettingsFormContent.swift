import SwiftUI

// MARK: - 设置页通用小组件

/// 设置行首图标：统一 28pt 圆角渐变方块，接近系统设置的视觉层级。
struct SettingsGlyph: View {
    let systemName: String
    var colors: [Color] = [ShiyunPalette.blue, ShiyunPalette.sky]
    var size: CGFloat = 28

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.27, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: colors,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            Image(systemName: systemName)
                .font(.system(size: size * 0.46, weight: .semibold))
                .foregroundColor(.white)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Picker / Toggle 行首的图标 + 标题。
struct SettingsInlineLabel: View {
    let systemName: String
    let colors: [Color]
    let title: String

    var body: some View {
        HStack(spacing: 12) {
            SettingsGlyph(systemName: systemName, colors: colors)
            Text(title)
                .font(.body)
                .foregroundColor(.primary)
        }
    }
}

/// 带副标题、尾部状态或角标的设置行，用于按钮、链接与可跳转项。
struct SettingsRowLabel: View {
    let systemName: String
    let colors: [Color]
    let title: String
    var subtitle: String? = nil
    var trailingText: String? = nil
    var trailingSystemImage: String? = nil
    var badge: String? = nil
    var showsProgress: Bool = false

    var body: some View {
        HStack(spacing: 12) {
            SettingsGlyph(systemName: systemName, colors: colors)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.body)
                    .foregroundColor(.primary)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 8)
            if showsProgress {
                ProgressView()
            } else if let badge, !badge.isEmpty {
                Text(badge)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(ShiyunPalette.red))
            } else if let trailingText, !trailingText.isEmpty {
                Text(trailingText)
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            } else if let trailingSystemImage {
                Image(systemName: trailingSystemImage)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
    }
}

/// 隐私、开源等说明型设置行。
struct SettingsInfoRow: View {
    let systemName: String
    let colors: [Color]
    let title: String
    let description: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            SettingsGlyph(systemName: systemName, colors: colors, size: 26)
                .padding(.top, 1)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.primary)
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 2)
    }
}

// MARK: - 设置值格式化

enum SettingsValueFormat {
    static func speedLimit(_ value: Int) -> String {
        if value <= 0 { return L10n.t("不限速", "Unlimited") }
        if value >= 1024 && value % 1024 == 0 {
            return "\(value / 1024) MB/s"
        }
        return "\(value) KB/s"
    }

    static func taskCount(_ value: Int) -> String {
        L10n.t("\(value) 个任务", value == 1 ? "1 task" : "\(value) tasks")
    }

    static func retryCount(_ value: Int) -> String {
        if value <= 0 { return L10n.t("不重试", "Never") }
        return L10n.t("\(value) 次", value == 1 ? "1 time" : "\(value) times")
    }
}

// MARK: - 设置页内容（iOS 26 现代 UI 与 iOS 15+ 经典 UI 共用）

/// 共用的 Form 内容，只使用 iOS 15 起可用的 SwiftUI API；
/// 现代界面只负责套 NavigationStack，经典界面套 NavigationView，避免两套设置项分叉。
struct SettingsFormContent: View {
    @EnvironmentObject private var model: AppModel
    @ObservedObject private var announcements = AnnouncementStore.shared

    @AppStorage(ProviderConcurrencySettings.globalThreadsKey) private var downloadThreads = 0
    @AppStorage(ProviderConcurrencySettings.safeCapKey) private var safeCapEnabled = true
    @AppStorage(DownloadSettings.maxActiveTasksKey) private var maxActiveTasks = 1
    @AppStorage(DownloadSettings.speedLimitKBpsKey) private var speedLimitKBps = 0
    @AppStorage(DownloadSettings.retryCountKey) private var retryCount = 5
    @AppStorage(DownloadSettings.slowStartKey) private var slowStart = false
    @AppStorage(DownloadSettings.baiduLimitHintDismissedKey) private var baiduLimitHintDismissed = false

    @State private var showLogSheet = false
    @State private var showLogViewer = false
    @State private var showSpeedProbe = false
    @State private var showAnnouncements = false

    private var videoProviders: [Provider] { Providers.all.filter { $0.kind == .video } }
    private var githubProviders: [Provider] { Providers.all.filter { $0.kind == .github } }
    private var totalProviderCount: Int { videoProviders.count + githubProviders.count }

    private var signedInProviderCount: Int {
        (videoProviders + githubProviders).filter { !model.cookie(for: $0.key).isEmpty }.count
    }

    private var unreadAnnouncementBadge: String? {
        let count = announcements.unreadImportantCount
        guard count > 0 else { return nil }
        return count > 99 ? "99+" : "\(count)"
    }

    private var concurrencySubtitle: String {
        if downloadThreads == 0 {
            return L10n.t("按各网盘推荐上限自动分配", "Auto: per-drive recommended caps")
        }
        if safeCapEnabled {
            return L10n.t("全局 \(downloadThreads) 线程 · 已启用安全兜底", "Global \(downloadThreads) threads · safe caps on")
        }
        return L10n.t("全局 \(downloadThreads) 线程 · 已关闭安全兜底", "Global \(downloadThreads) threads · safe caps off")
    }

    private var concurrencyValue: String {
        downloadThreads == 0 ? L10n.t("自动", "Auto") : "\(downloadThreads)"
    }

    private var signedInProviderSummary: String {
        L10n.t("\(signedInProviderCount)/\(totalProviderCount) 已登录", "\(signedInProviderCount)/\(totalProviderCount) signed in")
    }

    private var appVersion: String {
        let short = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""
        return build.isEmpty || build == short ? short : "\(short) (\(build))"
    }

    var body: some View {
        Form {
            Section {
                HStack(spacing: 14) {
                    Image("app_icon_splash")
                        .resizable()
                        .interpolation(.high)
                        .scaledToFit()
                        .frame(width: 56, height: 56)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(Color.primary.opacity(0.08), lineWidth: 0.5)
                        )
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("拾云 Shiyun")
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                        Text(L10n.t("本机解析与下载 · 隐私优先", "On-device resolve & download · privacy first"))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 6)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 0, leading: 4, bottom: 0, trailing: 4))
            }

            Section {
                Picker(L10n.t("界面语言", "Language"), selection: $model.language) {
                    ForEach(AppLanguage.allCases) { lang in
                        Text(lang.label).tag(lang)
                    }
                }
                .pickerStyle(.segmented)
            } header: {
                Text(L10n.t("通用", "General"))
            }

            Section {
                Picker(selection: $downloadThreads) {
                    Text(L10n.t("自动", "Auto")).tag(0)
                    Text("16").tag(16)
                    Text("32").tag(32)
                    Text("64").tag(64)
                    Text("128").tag(128)
                    Text("256").tag(256)
                    Text("512").tag(512)
                } label: {
                    SettingsInlineLabel(
                        systemName: "cpu",
                        colors: [ShiyunPalette.blue, ShiyunPalette.mint],
                        title: L10n.t("下载线程数", "Download threads")
                    )
                }

                NavigationLink(destination: ProviderConcurrencyView()) {
                    SettingsRowLabel(
                        systemName: "slider.horizontal.3",
                        colors: [ShiyunPalette.violet, ShiyunPalette.blue],
                        title: L10n.t("分网盘并发", "Per-drive concurrency"),
                        subtitle: concurrencySubtitle,
                        trailingText: concurrencyValue
                    )
                }
            } header: {
                Text(L10n.t("下载", "Downloads"))
            } footer: {
                Text(L10n.t(
                    "自动按网盘安全上限分配；手动可选 16–512 线程，并可在「分网盘并发」按网盘覆盖或关闭安全兜底（HLS/DASH 媒体最多 16 路）。修改只影响之后新添加的任务。",
                    "Auto uses per-drive safe caps; manual offers 16–512 threads, with per-drive overrides or safe caps off under Per-drive concurrency (HLS/DASH media max 16). Applies to new downloads only."
                ))
            }

            Section {
                Picker(selection: $maxActiveTasks) {
                    ForEach(DownloadSettings.maxActiveTasksOptions, id: \.self) { value in
                        Text(SettingsValueFormat.taskCount(value)).tag(value)
                    }
                } label: {
                    SettingsInlineLabel(
                        systemName: "rectangle.stack.fill",
                        colors: [ShiyunPalette.blue, ShiyunPalette.sky],
                        title: L10n.t("最大同时下载任务数", "Max concurrent downloads")
                    )
                }

                Picker(selection: $speedLimitKBps) {
                    Text(SettingsValueFormat.speedLimit(0)).tag(0)
                    ForEach(DownloadSettings.speedLimitKBpsOptions.filter { $0 > 0 }, id: \.self) { value in
                        Text(SettingsValueFormat.speedLimit(value)).tag(value)
                    }
                } label: {
                    SettingsInlineLabel(
                        systemName: "speedometer",
                        colors: [ShiyunPalette.amber, ShiyunPalette.pink],
                        title: L10n.t("下载速度限制", "Speed limit")
                    )
                }

                Picker(selection: $retryCount) {
                    ForEach(DownloadSettings.retryCountOptions, id: \.self) { value in
                        Text(SettingsValueFormat.retryCount(value)).tag(value)
                    }
                } label: {
                    SettingsInlineLabel(
                        systemName: "arrow.clockwise",
                        colors: [ShiyunPalette.mint, ShiyunPalette.sky],
                        title: L10n.t("失败自动重试", "Auto-retry on failure")
                    )
                }

                Toggle(isOn: $slowStart) {
                    HStack(spacing: 12) {
                        SettingsGlyph(
                            systemName: "tortoise.fill",
                            colors: [ShiyunPalette.amber, ShiyunPalette.pink]
                        )
                        VStack(alignment: .leading, spacing: 2) {
                            Text(L10n.t("慢启动", "Slow start"))
                                .font(.body)
                                .foregroundColor(.primary)
                            Text(L10n.t("先少量连接，再逐步提升并发", "Start with fewer connections, then ramp up"))
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.vertical, 2)
                }

                Toggle(isOn: Binding(
                    get: { !baiduLimitHintDismissed },
                    set: { baiduLimitHintDismissed = !$0 }
                )) {
                    HStack(spacing: 12) {
                        SettingsGlyph(
                            systemName: "exclamationmark.triangle.fill",
                            colors: [ShiyunPalette.amber, ShiyunPalette.red]
                        )
                        VStack(alignment: .leading, spacing: 2) {
                            Text(L10n.t("百度大文件限速提示", "Baidu large-file notice"))
                                .font(.body)
                                .foregroundColor(.primary)
                            Text(L10n.t(
                                "下载超过 300MB 的百度网盘文件前提醒可能限速",
                                "Warn before downloading Baidu files over 300 MB"
                            ))
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.vertical, 2)
                }
            } header: {
                Text(L10n.t("传输", "Transfer"))
            } footer: {
                Text(L10n.t(
                    "同时任务数、全局限速与重试次数在提交任务时生效；慢启动仅影响 HTTP 直链任务。",
                    "Concurrent tasks, speed limit and retries apply when tasks are submitted; slow start affects HTTP direct-link tasks only."
                ))
            }

            Section {
                NavigationLink(destination: PlatformAccountsView()) {
                    SettingsRowLabel(
                        systemName: "person.2.fill",
                        colors: [ShiyunPalette.violet, ShiyunPalette.blue],
                        title: L10n.t("账号与平台", "Accounts & Platforms"),
                        subtitle: L10n.t("视频平台与 GitHub 登录状态", "Video platforms and GitHub sign-in"),
                        trailingText: signedInProviderSummary
                    )
                }
            } header: {
                Text(L10n.t("账号", "Accounts"))
            } footer: {
                Text(L10n.t(
                    "多数视频链接无需登录即可解析；小红书、哔哩哔哩支持网页登录获取高清，GitHub 公开仓库无需登录。",
                    "Most video links resolve without login; Xiaohongshu and Bilibili support web login for HD. Public GitHub repositories need no login."
                ))
            }

            Section {
                Button {
                    model.checkForUpdateManually()
                } label: {
                    SettingsRowLabel(
                        systemName: "arrow.triangle.2.circlepath",
                        colors: [ShiyunPalette.blue, ShiyunPalette.sky],
                        title: model.isCheckingUpdate
                            ? L10n.t("正在检测更新…", "Checking for updates…")
                            : L10n.t("检测更新", "Check for updates"),
                        subtitle: L10n.t("检查是否有新版本可用", "Check whether a newer version is available"),
                        showsProgress: model.isCheckingUpdate
                    )
                }
                .disabled(model.isCheckingUpdate)

                Button {
                    showAnnouncements = true
                } label: {
                    SettingsRowLabel(
                        systemName: "megaphone.fill",
                        colors: [ShiyunPalette.amber, ShiyunPalette.pink],
                        title: L10n.t("官方公告", "Announcements"),
                        subtitle: L10n.t("查看维护通知、更新说明与已知问题", "Maintenance notices, release notes and known issues"),
                        badge: unreadAnnouncementBadge
                    )
                }

                Button {
                    model.replayOnboarding()
                } label: {
                    SettingsRowLabel(
                        systemName: "book.fill",
                        colors: [ShiyunPalette.violet, ShiyunPalette.pink],
                        title: L10n.t("重新查看新手引导", "Replay onboarding")
                    )
                }

                NavigationLink(destination: SupportView()) {
                    SettingsRowLabel(
                        systemName: "heart.fill",
                        colors: [ShiyunPalette.pink, ShiyunPalette.violet],
                        title: L10n.t("支持开发与求星标", "Support development & star"),
                        subtitle: L10n.t("微信 / 支付宝赞赏码与 GitHub Star", "WeChat / Alipay QR & GitHub star")
                    )
                }

                Link(destination: ShiyunLinks.website) {
                    SettingsRowLabel(
                        systemName: "globe",
                        colors: [ShiyunPalette.blue, ShiyunPalette.sky],
                        title: L10n.t("拾云官网", "Official website"),
                        subtitle: "kissmeml.github.io/Shiyun",
                        trailingSystemImage: "arrow.up.right.square"
                    )
                }

                Link(destination: ShiyunLinks.repository) {
                    SettingsRowLabel(
                        systemName: "chevron.left.forwardslash.chevron.right",
                        colors: [ShiyunPalette.violet, ShiyunPalette.blue],
                        title: L10n.t("项目仓库", "Repository"),
                        subtitle: "KissMeml/Shiyun · AGPL-3.0",
                        trailingSystemImage: "arrow.up.right.square"
                    )
                }

                HStack(spacing: 12) {
                    SettingsGlyph(
                        systemName: "info.circle.fill",
                        colors: [Color.gray, Color.gray.opacity(0.78)]
                    )
                    Text(L10n.t("版本", "Version"))
                        .font(.body)
                        .foregroundColor(.primary)
                    Spacer(minLength: 8)
                    Text(appVersion)
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 2)
                .contentShape(Rectangle())
                // 隐藏入口：长按版本行 1.2 秒打开连接数诊断。
                .onLongPressGesture(minimumDuration: 1.2) {
                    showSpeedProbe = true
                }
            } header: {
                Text(L10n.t("支持与关于", "Support & About"))
            } footer: {
                Text("Shiyun 拾云 · AGPL-3.0")
            }

            Section {
                Button {
                    showLogViewer = true
                } label: {
                    SettingsRowLabel(
                        systemName: "doc.text.magnifyingglass",
                        colors: [ShiyunPalette.green, ShiyunPalette.mint],
                        title: L10n.t("查看全部日志", "View All Logs"),
                        subtitle: L10n.t("实时查看解析、下载、登录与诊断记录", "Live resolve, download, sign-in and diagnostic logs")
                    )
                }

                Button {
                    showLogSheet = true
                } label: {
                    SettingsRowLabel(
                        systemName: "square.and.arrow.up",
                        colors: [ShiyunPalette.blue, ShiyunPalette.sky],
                        title: L10n.t("导出全部日志", "Export All Logs"),
                        subtitle: L10n.t("生成日志文件并通过系统分享", "Create a log file and share it")
                    )
                }
            } header: {
                Text(L10n.t("诊断与日志", "Diagnostics & Logs"))
            } footer: {
                Text(L10n.t(
                    "日志记录解析、下载、登录与诊断全过程；不包含 Cookie、令牌或密码，直链只记录主机名。",
                    "Logs cover resolve, downloads, sign-in and diagnostics. Cookies, tokens and passwords are never logged; direct links are reduced to host names."
                ))
            }

            Section {
                SettingsInfoRow(
                    systemName: "lock.shield.fill",
                    colors: [ShiyunPalette.green, ShiyunPalette.mint],
                    title: L10n.t("本机处理，不上传数据", "Processed on-device"),
                    description: L10n.t(
                        "解析与下载均在本机完成，不上传链接、文件名、Cookie 或账号信息；不含上游匿名统计、社区与版本策略服务。",
                        "Parsing and downloading happen on-device. Links, filenames, cookies and accounts are never uploaded. No upstream analytics, community or version-policy services are included."
                    )
                )

                SettingsInfoRow(
                    systemName: "chevron.left.forwardslash.chevron.right",
                    colors: [ShiyunPalette.violet, ShiyunPalette.blue],
                    title: L10n.t("开源与许可", "Open source & license"),
                    description: L10n.t(
                        "下载核心：三端统一使用 TurboDL（MIT）原生引擎；本项目基于 YunGet 二次开发，遵循 AGPL-3.0。",
                        "Downloads use the shared TurboDL (MIT) engine on all platforms. Based on YunGet, licensed under AGPL-3.0."
                    )
                )
            } header: {
                Text(L10n.t("隐私与开源", "Privacy & Open Source"))
            }
        }
        .tint(ShiyunPalette.blue)
        .navigationTitle(L10n.t("设置", "Settings"))
        .task {
            await AnnouncementStore.shared.loadIfNeeded()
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

// MARK: - 账号与平台二级页

struct PlatformAccountsView: View {
    @EnvironmentObject private var model: AppModel

    private var videoProviders: [Provider] { Providers.all.filter { $0.kind == .video } }
    private var githubProviders: [Provider] { Providers.all.filter { $0.kind == .github } }

    var body: some View {
        Form {
            Section {
                ForEach(videoProviders, id: \.key) { provider in
                    providerLink(provider)
                }
            } header: {
                Text(L10n.t("视频与社交平台", "Video & Social"))
            } footer: {
                Text(L10n.t(
                    "多数视频链接无需登录即可解析；小红书、哔哩哔哩支持网页登录获取高清。",
                    "Most video links resolve without login; Xiaohongshu and Bilibili support web login for HD."
                ))
            }

            Section {
                ForEach(githubProviders, id: \.key) { provider in
                    providerLink(provider)
                }
            } header: {
                Text("GitHub")
            } footer: {
                Text(L10n.t(
                    "公开仓库与 Release 无需登录即可解析。",
                    "Public repositories and releases resolve without signing in."
                ))
            }
        }
        .navigationTitle(L10n.t("账号与平台", "Accounts & Platforms"))
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func providerLink(_ provider: Provider) -> some View {
        let loggedIn = !model.cookie(for: provider.key).isEmpty
        NavigationLink(destination: AccountEditor(provider: provider).id(provider.key)) {
            HStack(spacing: 12) {
                ProviderLogoTile(
                    platform: provider.key,
                    size: 32,
                    fallbackSystemName: provider.kind == .github
                        ? "chevron.left.forwardslash.chevron.right"
                        : "person.crop.circle.fill"
                )
                Text(provider.displayName)
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundColor(.primary)
                    .lineLimit(2)
                Spacer(minLength: 8)
                if loggedIn {
                    StatusPill(text: L10n.t("已登录", "Signed in"), color: ShiyunPalette.green, icon: "checkmark")
                } else {
                    Text(L10n.t("未登录", "Not signed in"))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.vertical, 2)
        }
    }
}
