import SwiftUI

struct AccountEditor: View {
    @EnvironmentObject private var model: AppModel
    let provider: Provider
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
    private var isLoggedIn: Bool { !model.cookie(for: provider.key).isEmpty }

    var body: some View {
        Form {
            Section {
                HStack(spacing: 12) {
                    ProviderLogoTile(platform: provider.key, size: 40, fallbackSystemName: isLoggedIn ? "checkmark.seal.fill" : "person.crop.circle")
                    VStack(alignment: .leading, spacing: 3) {
                        Text(provider.displayName)
                            .font(.headline)
                        Text(isLoggedIn ? L10n.t("已登录", "Signed in") : L10n.t("未登录", "Not signed in"))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    if isLoggedIn {
                        StatusPill(text: L10n.t("已登录", "Signed in"), color: ShiyunPalette.green, icon: "checkmark")
                    }
                }
                if isLoggedIn {
                    Button(role: .destructive) {
                        let site = webSite
                        model.saveAccount(platform: provider.key, value: "")
                        loginResult = nil
                        smsMessage = nil
                        xunleiNeedSms = false
                        if let site {
                            Task { await WebSessionCleaner.clear(for: site) }
                        }
                    } label: {
                        Label(L10n.t("退出登录", "Sign out"), systemImage: "rectangle.portrait.and.arrow.right")
                    }
                }
            } header: {
                Text(L10n.t("当前账号", "Account"))
            }

            if let site = webSite {
                Section {
                    NavigationLink(destination: WebLoginView(
                        provider: provider,
                        site: site,
                        onSaved: { _ in }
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

            if webSite == nil && !supportsPassword {
                Section {
                    Text(unavailableMessage)
                        .font(.footnote)
                        .foregroundColor(.secondary)
                } header: {
                    Text(L10n.t("登录方式", "Sign-in"))
                }
            }
        }
        .hideScrollContentBackground()
        .navigationTitle(provider.displayName)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var unavailableMessage: String {
        switch provider.kind {
        case .video:
            return L10n.t(
                "多数视频链接无需登录即可解析公开内容；当前版本仅支持小红书、哔哩哔哩通过网页登录获取高清。",
                "Most video links resolve publicly without signing in; this version supports web login for Xiaohongshu and Bilibili HD."
            )
        case .github:
            return L10n.t(
                "GitHub 无需登录即可解析公开仓库与 Release；当前版本已移除手动填写 Token。",
                "Public GitHub repositories and releases resolve without signing in; manual Token input has been removed."
            )
        case .drive:
            return L10n.t(
                "该平台暂未提供应用内登录。",
                "In-app sign-in is not available for this platform yet."
            )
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
                        finishLogin(platform: platform, secret: payload.security ?? "", nickname: payload.nickname ?? "")
                    }
                } else {
                    let payload = try await model.loginWithPassword(platform: platform, username: user, password: pass)
                    finishLogin(platform: platform, secret: payload.security, nickname: payload.nickname)
                }
            } catch {
                loginResultOK = false
                loginResult = error.localizedDescription
            }
            loggingIn = false
        }
    }

    private func finishLogin(platform: String, secret: String, nickname: String) {
        let trimmed = secret.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            loginResultOK = false
            loginResult = L10n.t("登录成功但未返回凭证", "Sign-in succeeded but returned no credential")
            return
        }
        model.saveAccount(platform: platform, value: trimmed)
        loginResultOK = true
        loginResult = nickname.isEmpty
            ? L10n.t("登录状态有效", "Login is valid")
            : "\(L10n.t("已登录", "Signed in")): \(nickname)"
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
                finishLogin(platform: "xunlei", secret: payload.security, nickname: payload.nickname)
            } catch {
                loginResultOK = false
                loginResult = error.localizedDescription
            }
            loggingIn = false
        }
    }
}
