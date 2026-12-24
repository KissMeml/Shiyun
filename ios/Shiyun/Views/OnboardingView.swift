import SwiftUI

/// 首次启动引导（4 页）+ 设置/关于里的「重新查看新手引导」。
/// 仅使用 iOS 15 起可用的 SwiftUI API，现代（iOS 26+）与经典界面共用。
struct OnboardingView: View {
    let onFinish: () -> Void

    @State private var page = 0
    private let pageCount = 4

    private let welcomeLogos = [
        "quark", "uc", "xunlei", "baidu", "pan123", "c139", "pan115", "aliyun",
        "tianyi", "weiyun", "wopan", "guangya", "lanzou", "ilanzou", "feijipan", "pikpak",
    ]

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    ShiyunPalette.blue.opacity(0.18),
                    Color(UIColor.systemGroupedBackground),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Text("拾云 Shiyun")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(.secondary)
                    Spacer()
                    if page < pageCount - 1 {
                        Button(L10n.t("跳过", "Skip")) {
                            onFinish()
                        }
                        .font(.subheadline.weight(.medium))
                        .foregroundColor(.secondary)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 14)
                .padding(.bottom, 4)

                TabView(selection: $page) {
                    welcomePage.tag(0)
                    downloadPage.tag(1)
                    enginePage.tag(2)
                    privacyPage.tag(3)
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))

                HStack(spacing: 8) {
                    ForEach(0..<pageCount, id: \.self) { index in
                        Capsule()
                            .fill(index == page ? ShiyunPalette.blue : Color.secondary.opacity(0.25))
                            .frame(width: index == page ? 22 : 8, height: 8)
                    }
                }
                .padding(.vertical, 14)
                .animation(.easeInOut(duration: 0.2), value: page)

                HStack(spacing: 12) {
                    if page > 0 {
                        Button {
                            withAnimation { page -= 1 }
                        } label: {
                            Text(L10n.t("上一步", "Back"))
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .frame(height: 50)
                        }
                        .foregroundColor(.primary)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(Color(UIColor.secondarySystemGroupedBackground))
                        )
                    }
                    Button {
                        if page < pageCount - 1 {
                            withAnimation { page += 1 }
                        } else {
                            onFinish()
                        }
                    } label: {
                        Text(page == pageCount - 1
                             ? L10n.t("开始使用", "Get started")
                             : L10n.t("下一步", "Next"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                    }
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(ShiyunPalette.blue)
                    )
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 20)
            }
            .frame(maxWidth: 720)
        }
    }

    // MARK: - 第 1 页 · 欢迎

    private var welcomePage: some View {
        ScrollView {
            VStack(spacing: 16) {
                IconTile(systemName: "sparkles", colors: [ShiyunPalette.blue, ShiyunPalette.sky], size: 72)
                    .padding(.top, 12)
                Text(L10n.t("欢迎使用拾云", "Welcome to Shiyun"))
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
                Text(L10n.t("网盘分享解析与多协议高速下载", "Cloud share parsing & multi-protocol downloads"))
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 6), spacing: 12) {
                    ForEach(welcomeLogos, id: \.self) { key in
                        ProviderLogoTile(platform: key, size: 34)
                    }
                }
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color(UIColor.secondarySystemGroupedBackground))
                )

                VStack(alignment: .leading, spacing: 12) {
                    bullet("externaldrive.fill", ShiyunPalette.blue,
                           L10n.t("支持夸克、UC、百度、115、123、139、迅雷、阿里云、天翼等 17+ 网盘",
                                  "Supports 17+ drives including Quark, UC, Baidu, 115, 123, 139, Xunlei, Aliyun and Tianyi"))
                    bullet("play.rectangle.fill", ShiyunPalette.violet,
                           L10n.t("支持视频/社交平台链接与 GitHub 仓库、Release 解析",
                                  "Resolves video/social links plus GitHub repos & releases"))
                    bullet("lock.shield.fill", ShiyunPalette.green,
                           L10n.t("解析、登录与下载全部在本机完成",
                                  "Parsing, sign-in and downloads all run on this device"))
                    bullet("chevron.left.forwardslash.chevron.right", ShiyunPalette.amber,
                           L10n.t("AGPL-3.0 开源，欢迎审计与反馈",
                                  "Open source under AGPL-3.0 — audit and feedback welcome"))
                }
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color(UIColor.secondarySystemGroupedBackground))
                )

                Link(destination: URL(string: "https://github.com/KissMeml/Shiyun")!) {
                    Label(L10n.t("访问 GitHub 仓库", "Visit GitHub"), systemImage: "link")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                }
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(ShiyunPalette.blue.opacity(0.12))
                )
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 12)
        }
    }

    // MARK: - 第 2 页 · 解析与下载

    private var downloadPage: some View {
        ScrollView {
            VStack(spacing: 16) {
                IconTile(systemName: "arrow.down.circle.fill", colors: [ShiyunPalette.blue, ShiyunPalette.mint], size: 64)
                    .padding(.top, 12)
                Text(L10n.t("三步完成下载", "Download in three steps"))
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)

                stepCard(number: "1", title: L10n.t("粘贴分享链接或口令，提取码可选",
                                                   "Paste a share link or code — the passcode is optional"))
                stepCard(number: "2", title: L10n.t("解析后选择文件，或进入子文件夹；文件行右侧可「下载」或「转存到网盘」",
                                                   "Pick files after resolving, or open subfolders; use Download or Save to Drive on each file row"))
                stepCard(number: "3", title: L10n.t("在「下载」页查看进度，支持暂停/继续/重试、断点续传和完成预览",
                                                   "Track progress in Downloads with pause/resume/retry, resume support and in-app preview"))

                Text(L10n.t(
                    "「解析」「网盘」「下载」「设置」四个标签页，分别负责取链、账号与网盘浏览、任务管理、引擎与传输设置。",
                    "The four tabs — Resolve, Drives, Downloads and Settings — cover link parsing, accounts & drive browsing, task management, and engine/transfer settings."
                ))
                .font(.footnote)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color(UIColor.secondarySystemGroupedBackground))
                )
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 12)
        }
    }

    // MARK: - 第 3 页 · 引擎与速度

    private var enginePage: some View {
        ScrollView {
            VStack(spacing: 16) {
                IconTile(systemName: "bolt.fill", colors: [ShiyunPalette.violet, ShiyunPalette.pink], size: 64)
                    .padding(.top, 12)
                Text(L10n.t("TurboDL 原生引擎", "Powered by TurboDL"))
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)

                VStack(alignment: .leading, spacing: 12) {
                    bullet("bolt.fill", ShiyunPalette.violet,
                           L10n.t("三端统一内核：HTTP/1.1–3、FTP/SFTP、HLS/DASH、Metalink、磁力/BT",
                                  "One native core across platforms: HTTP/1.1–3, FTP/SFTP, HLS/DASH, Metalink, magnet/BT"))
                    bullet("slider.horizontal.3", ShiyunPalette.blue,
                           L10n.t("按网盘自动收敛并发：夸克/123/139 32、UC 128、115 16、迅雷 8、百度 4，可在「分网盘并发」里单独覆盖",
                                  "Per-drive safe concurrency: Quark/123/139 32, UC 128, 115 16, Xunlei 8, Baidu 4 — override any drive in Per-drive concurrency"))
                    bullet("gauge.with.dots.needle.67percent", ShiyunPalette.amber,
                           L10n.t("可调最大同时下载任务数、全局限速、失败重试次数与慢启动",
                                  "Tune max concurrent downloads, global speed limit, retries and slow start"))
                    bullet("waveform.path.ecg", ShiyunPalette.green,
                           L10n.t("小提示：设置页长按版本号，可打开隐藏的连接诊断",
                                  "Tip: long-press the version row in Settings to open hidden connection diagnostics"))
                }
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color(UIColor.secondarySystemGroupedBackground))
                )

                Text(L10n.t("修改并发与传输参数只影响之后新添加的任务。",
                            "Concurrency and transfer setting changes apply to newly added tasks only."))
                .font(.footnote)
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 12)
        }
    }

    // MARK: - 第 4 页 · 隐私与使用须知

    private var privacyPage: some View {
        ScrollView {
            VStack(spacing: 16) {
                IconTile(systemName: "lock.shield.fill", colors: [ShiyunPalette.green, ShiyunPalette.sky], size: 64)
                    .padding(.top, 12)
                Text(L10n.t("隐私与使用须知", "Privacy & notice"))
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)

                VStack(alignment: .leading, spacing: 12) {
                    bullet("key.fill", ShiyunPalette.green,
                           L10n.t("链接解析、下载与账号凭证均在本机处理；Cookie / Token 只保存在本机钥匙串或加密存储中",
                                  "Link parsing, downloads and account credentials stay on this device; cookies/tokens live only in the local Keychain or encrypted storage"))
                    bullet("folder.fill", ShiyunPalette.blue,
                           L10n.t("下载文件直接保存到本机目录（下载文件夹、文件 App 或系统下载目录），不经过拾云服务器",
                                  "Downloaded files go straight to a local folder (Downloads, Files app or system download directory) and never pass through a Shiyun server"))
                    bullet("doc.text.fill", ShiyunPalette.violet,
                           L10n.t("本项目遵循 AGPL-3.0；TurboDL 等第三方组件版权见「关于」与 NOTICE",
                                  "Licensed under AGPL-3.0; third-party notices such as TurboDL are listed in About and NOTICE"))
                    bullet("exclamationmark.shield.fill", ShiyunPalette.amber,
                           L10n.t("请仅下载你有权保存和分发的文件，并遵守各网盘服务条款及当地法律法规",
                                  "Only download files you have the right to save and share, and follow each drive's terms and local law"))
                }
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color(UIColor.secondarySystemGroupedBackground))
                )

                Text(L10n.t("以上须知在首次使用时确认；之后可在设置或关于页重新查看本引导。",
                            "This notice is acknowledged on first use; you can reopen this guide later from Settings or About."))
                .font(.footnote)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 12)
        }
    }

    // MARK: - 共用组件

    private func bullet(_ icon: String, _ color: Color, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(color)
                .frame(width: 24, height: 24)
                .background(color.opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            Text(text)
                .font(.subheadline)
                .foregroundColor(.primary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func stepCard(number: String, title: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(number)
                .font(.headline.weight(.bold))
                .foregroundColor(.white)
                .frame(width: 30, height: 30)
                .background(Circle().fill(ShiyunPalette.blue))
            Text(title)
                .font(.subheadline)
                .foregroundColor(.primary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(UIColor.secondarySystemGroupedBackground))
        )
    }
}
