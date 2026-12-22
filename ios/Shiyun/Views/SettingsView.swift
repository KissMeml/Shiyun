import SwiftUI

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
        NavigationView {
            ZStack {
                ShiyunBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        hero
                        languageCard
                        downloadCard
                        providerCard(
                            title: L10n.t("视频与社交平台", "Video & Social"),
                            footer: L10n.t("多数视频链接无需登录即可解析，填写 Cookie 可解锁更高清晰度。",
                                           "Most video links resolve without login; cookies unlock higher quality."),
                            icon: "play.rectangle.fill",
                            colors: [ShiyunPalette.violet, ShiyunPalette.pink],
                            providers: videoProviders
                        )
                        providerCard(
                            title: "GitHub",
                            footer: L10n.t("可选令牌用于提升 GitHub API 限额。", "Optional token raises the GitHub API rate limit."),
                            icon: "chevron.left.forwardslash.chevron.right",
                            colors: [ShiyunPalette.amber, ShiyunPalette.pink],
                            providers: githubProviders
                        )
                        supportCard
                        aboutCard
                        diagnosticsCard
                        privacyCard
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 10)
                    .padding(.bottom, 28)
                }
            }
            .navigationBarHidden(true)
        }
        .navigationViewStyle(.stack)
        .sheet(isPresented: $showLogSheet) {
            ShareSheet(activityItems: [ShiyunLog.exportURL()])
        }
    }

    private var diagnosticsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "doc.text.magnifyingglass")
                    .foregroundColor(ShiyunPalette.blue)
                Text(L10n.t("诊断日志", "Diagnostics"))
                    .font(.system(size: 14, weight: .bold, design: .rounded))
            }
            Text(L10n.t(
                "下载失败时可导出日志排查；日志只包含下载状态、保存路径和系统错误码，不含 Cookie 或登录令牌。",
                "Export logs when a download fails. Logs include download states, save paths and system error codes only, never cookies or tokens."
            ))
            .font(.caption)
            .foregroundColor(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            Button {
                showLogSheet = true
            } label: {
                Label(L10n.t("导出诊断日志", "Export Diagnostics"), systemImage: "square.and.arrow.up")
            }
            .buttonStyle(ShiyunSecondaryButtonStyle())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(padding: 16, radius: 22)
    }

    private var hero: some View {
        HStack(spacing: 12) {
            IconTile(systemName: "gearshape.fill", colors: [ShiyunPalette.blue, ShiyunPalette.violet], size: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.t("设置", "Settings"))
                    .font(.system(size: 27, weight: .bold, design: .rounded))
                Text(L10n.t("账号、支持与关于拾云", "Accounts, support and about Shiyun"))
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
            Spacer()
        }
        .padding(.top, 4)
    }

    private var downloadCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.t("下载线程数", "Download threads"))
                .font(.system(size: 14, weight: .semibold, design: .rounded))
            Picker(L10n.t("下载线程数", "Download threads"), selection: $downloadThreads) {
                Text(L10n.t("自动", "Auto")).tag(0)
                Text("4").tag(4)
                Text("8").tag(8)
                Text("16").tag(16)
            }
            .pickerStyle(.segmented)
            Text(L10n.t(
                "自动模式最多 16 个分片连接；改小可降低网盘限流风险。修改只影响之后新添加的任务。",
                "Auto uses up to 16 segment connections; lower it if a provider rate-limits you. Applies to new downloads only."
            ))
            .font(.caption)
            .foregroundColor(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(padding: 16, radius: 22)
    }

    private var languageCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.t("界面语言", "Language"))
                .font(.system(size: 14, weight: .semibold, design: .rounded))
            Picker(L10n.t("界面语言", "Language"), selection: $model.language) {
                ForEach(AppLanguage.allCases) { lang in
                    Text(lang.label).tag(lang)
                }
            }
            .pickerStyle(.segmented)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(padding: 16, radius: 22)
    }

    private func providerCard(
        title: String,
        footer: String,
        icon: String,
        colors: [Color],
        providers: [Provider]
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                IconTile(systemName: icon, colors: colors, size: 38)
                Text(title)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                Spacer()
            }
            .padding(.horizontal, 4)

            VStack(spacing: 0) {
                ForEach(Array(providers.enumerated()), id: \.offset) { index, provider in
                    NavigationLink(destination: AccountEditor(provider: provider)) {
                        HStack(spacing: 11) {
                            IconTile(systemName: "externaldrive.fill", colors: providerColors(for: provider.key), size: 36)
                            Text(provider.displayName)
                                .font(.system(size: 14.5, weight: .medium, design: .rounded))
                                .foregroundColor(.primary)
                                .lineLimit(2)
                            Spacer(minLength: 6)
                            if !model.cookie(for: provider.key).isEmpty {
                                StatusPill(text: L10n.t("已登录", "On"), color: ShiyunPalette.green, icon: "checkmark")
                            }
                            Image(systemName: "chevron.right")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(.secondary.opacity(0.5))
                        }
                        .padding(.vertical, 8)
                        .padding(.horizontal, 4)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    if index < providers.count - 1 {
                        Divider().padding(.leading, 48)
                    }
                }
            }
            .glassCard(padding: 8, radius: 22)

            Text(footer)
                .font(.caption2)
                .foregroundColor(.secondary)
                .padding(.horizontal, 6)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var supportCard: some View {
        NavigationLink(destination: SupportView()) {
            HStack(spacing: 12) {
                IconTile(systemName: "heart.fill", colors: [ShiyunPalette.pink, ShiyunPalette.violet], size: 42)
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.t("支持开发与求星标", "Support development & star"))
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundColor(.primary)
                    Text(L10n.t("微信 / 支付宝赞赏码与 GitHub Star", "WeChat / Alipay QR & GitHub star"))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer(minLength: 6)
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.secondary.opacity(0.5))
            }
            .glassCard(padding: 14, radius: 22)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var aboutCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                IconTile(systemName: "cloud.fill", colors: [ShiyunPalette.blue, ShiyunPalette.sky], size: 46)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Shiyun 拾云")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                    Text("v\(appVersion) · AGPL-3.0")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
            }
            Divider()
            Link(destination: URL(string: "https://github.com/KissMeml/Shiyun")!) {
                HStack(spacing: 10) {
                    Image(systemName: "chevron.left.forwardslash.chevron.right")
                        .foregroundColor(ShiyunPalette.blue)
                    Text(L10n.t("项目仓库", "Repository"))
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                    Spacer()
                    Text("KissMeml/Shiyun")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.secondary)
                }
            }
            .foregroundColor(.primary)
        }
        .glassCard(padding: 16, radius: 22)
    }

    private var privacyCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "lock.shield.fill")
                    .foregroundColor(ShiyunPalette.green)
                Text(L10n.t("隐私与开源", "Privacy & Open Source"))
                    .font(.system(size: 14, weight: .bold, design: .rounded))
            }
            Text(L10n.t(
                "解析与下载均在本机完成，不上传链接、文件名、Cookie 或账号信息；不含上游匿名统计、社区与版本策略服务。",
                "Parsing and downloading happen on-device. Links, filenames, cookies and accounts are never uploaded. No upstream analytics, community or version-policy services are included."
            ))
            .font(.caption)
            .foregroundColor(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            Text(L10n.t(
                "下载核心：iOS 端使用系统 URLSession；Windows/Android 使用 TurboDL（MIT）。本项目基于 YunGet 二次开发，遵循 AGPL-3.0。",
                "Downloads use URLSession on iOS and TurboDL (MIT) on Windows/Android. Based on YunGet, licensed under AGPL-3.0."
            ))
            .font(.caption2)
            .foregroundColor(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(padding: 16, radius: 22)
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
    @State private var username = ""
    @State private var loginPassword = ""
    @State private var loggingIn = false
    @State private var loginResult: String?
    @State private var loginResultOK = false
    @State private var xunleiNeedSms = false
    @State private var smsCode = ""
    @State private var smsMessage: String?
    @State private var smsSending = false

    private var webSite: WebLoginSite? { LoginConfig.webSite(for: provider.key) }
    private var supportsPassword: Bool { LoginConfig.supportsPassword(provider.key) }

    var body: some View {
        Form {
            if let site = webSite {
                Section {
                    NavigationLink(destination: WebLoginView(
                        provider: provider,
                        site: site,
                        onSaved: { credential in
                            value = credential
                            saved = true
                            resultOK = true
                            result = L10n.t("登录状态有效", "Login is valid")
                        }
                    )) {
                        Label(L10n.t("网页登录（推荐）", "Web Login (recommended)"), systemImage: "globe")
                    }
                } header: {
                    Text(L10n.t("快捷登录", "Quick Sign-in"))
                } footer: {
                    Text(L10n.t("在官方网页完成登录后会自动提取并验证凭证；如未自动识别，可点右上角「提取并保存」。",
                                "Complete sign-in on the official page to auto-detect and verify the session; if not detected, tap “Extract & Save”."))
                }
            }

            if supportsPassword {
                Section {
                    if xunleiNeedSms {
                        smsSection
                    } else {
                        passwordFields
                    }
                    if let loginResult {
                        Label(loginResult, systemImage: loginResultOK ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                            .foregroundStyle(loginResultOK ? .green : .orange)
                            .font(.footnote)
                    }
                } header: {
                    Text(L10n.t("账号密码登录", "Password Sign-in"))
                } footer: {
                    Text(L10n.t("支持账号密码直登的平台：小飞机网盘、蓝奏云优享版、蓝奏云、光鸭网盘、123 云盘、迅雷云盘（迅雷可能需要短信验证）。",
                                "Password sign-in is supported for FeijiPan, Lanzou Premium, Lanzou, GuangYa Drive, 123 Cloud and Xunlei (may require SMS verification)."))
                }
            }

            Section {
                TextEditor(text: $value)
                    .frame(minHeight: 130)
                    .font(.system(.footnote, design: .monospaced))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .hideScrollContentBackground()
            } header: {
                Text(L10n.t("手动粘贴 Cookie / Token", "Paste Cookie / Token"))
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

    @ViewBuilder
    private var passwordFields: some View {
        TextField(L10n.t("账号 / 手机号", "Account / Phone"), text: $username)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
        SecureField(L10n.t("密码", "Password"), text: $loginPassword)
        Button {
            passwordLogin()
        } label: {
            if loggingIn {
                ProgressView()
            } else {
                Label(L10n.t("登录并保存", "Sign In & Save"), systemImage: "person.crop.circle")
            }
        }
        .disabled(loggingIn || username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || loginPassword.isEmpty)
    }

    @ViewBuilder
    private var smsSection: some View {
        Text(L10n.t("已触发安全验证，请输入短信验证码完成登录。", "Security verification required. Enter the SMS code to finish signing in."))
            .font(.footnote)
            .foregroundColor(.secondary)
        TextField(L10n.t("短信验证码", "SMS code"), text: $smsCode)
            .keyboardType(.numberPad)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
        Button {
            sendXunleiSms()
        } label: {
            if smsSending {
                ProgressView()
            } else {
                Label(L10n.t("发送验证码", "Send Code"), systemImage: "message")
            }
        }
        .disabled(smsSending || loggingIn || username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        Button {
            verifyXunleiSms()
        } label: {
            if loggingIn {
                ProgressView()
            } else {
                Label(L10n.t("验证并登录", "Verify & Sign In"), systemImage: "checkmark.shield")
            }
        }
        .disabled(loggingIn || smsSending || smsCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        if let smsMessage {
            Text(smsMessage)
                .font(.footnote)
                .foregroundColor(.secondary)
        }
        Button(L10n.t("返回重新输入账号密码", "Back to account & password")) {
            xunleiNeedSms = false
            smsMessage = nil
            loginResult = nil
        }
        .font(.footnote)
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

    private func passwordLogin() {
        let user = username.trimmingCharacters(in: .whitespacesAndNewlines)
        let pass = loginPassword
        guard !user.isEmpty, !pass.isEmpty else { return }
        loggingIn = true
        loginResult = nil
        smsMessage = nil
        let platform = provider.key
        Task {
            do {
                if platform == "xunlei" {
                    let payload = try await model.loginXunleiPassword(username: user, password: pass)
                    if payload.needSms == true {
                        xunleiNeedSms = true
                        loginResultOK = false
                        loginResult = (payload.message?.isEmpty == false)
                            ? payload.message
                            : L10n.t("已触发安全验证，请使用短信验证码登录", "Security verification required. Use SMS sign-in.")
                        loginPassword = ""
                    } else {
                        finishLogin(secret: payload.security ?? "", nickname: payload.nickname ?? "")
                    }
                } else {
                    let payload = try await model.loginWithPassword(platform: platform, username: user, password: pass)
                    finishLogin(secret: payload.security, nickname: payload.nickname)
                }
            } catch {
                loginResultOK = false
                loginResult = error.localizedDescription
            }
            loggingIn = false
        }
    }

    private func finishLogin(secret: String, nickname: String) {
        let trimmed = secret.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            loginResultOK = false
            loginResult = L10n.t("登录成功但未返回凭证", "Sign-in succeeded but returned no credential")
            return
        }
        model.saveAccount(platform: provider.key, value: trimmed)
        value = trimmed
        saved = true
        resultOK = true
        result = nickname.isEmpty
            ? L10n.t("登录状态有效", "Login is valid")
            : "\(L10n.t("已登录", "Signed in")): \(nickname)"
        loginResultOK = true
        loginResult = L10n.t("登录成功", "Signed in")
        loginPassword = ""
        xunleiNeedSms = false
        smsCode = ""
        smsMessage = nil
    }

    private func sendXunleiSms() {
        let phone = username.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !phone.isEmpty else { return }
        smsSending = true
        smsMessage = nil
        Task {
            do {
                let payload = try await model.sendSmsCode(platform: "xunlei", phone: phone)
                smsMessage = (payload.message?.isEmpty == false)
                    ? payload.message
                    : L10n.t("验证码已发送", "Code sent")
            } catch {
                smsMessage = error.localizedDescription
            }
            smsSending = false
        }
    }

    private func verifyXunleiSms() {
        let code = smsCode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !code.isEmpty else { return }
        loggingIn = true
        loginResult = nil
        Task {
            do {
                let payload = try await model.loginWithSms(platform: "xunlei", code: code)
                finishLogin(secret: payload.security, nickname: payload.nickname)
            } catch {
                loginResultOK = false
                loginResult = error.localizedDescription
            }
            loggingIn = false
        }
    }
}



