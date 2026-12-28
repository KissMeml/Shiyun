import Foundation
import SwiftUI

final class AppModel: ObservableObject {
    @Published var linkText = ""
    @Published var password = ""
    @Published var isResolving = false
    @Published var parsed: ParsedLink?
    @Published var items: [ResolvedItem] = []
    @Published var note = ""
    @Published var errorMessage: String?
    @Published var availableUpdate: ShiyunUpdate?
    @Published var baiduLimitPrompt: BaiduLimitPrompt?
    @Published var isCheckingUpdate = false
    @Published var preparingItemIDs: Set<String> = []
    @Published var toastMessage: String?
    @Published var accounts: [String: String] = [:]
    @Published var showOnboarding = false
    @Published var language: AppLanguage {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: "app_language")
            L10n.override = language
        }
    }

    let downloads = DownloadManager()
    private let core: CoreClient? = CoreClient()
    private let keychain = KeychainStore()
    private let onboardingKey = "ios_onboarding_done"

    init() {
        let saved = UserDefaults.standard.string(forKey: "app_language") ?? AppLanguage.system.rawValue
        let lang = AppLanguage(rawValue: saved) ?? .system
        language = lang
        L10n.override = lang
        accounts = keychain.load()
        downloads.linkResolver = { [weak self] item in
            guard let self else { throw CoreError.unavailable }
            return try await self.resolveLinkForDownload(item)
        }
    }

    private func resolveLinkForDownload(_ item: ResolvedItem) async throws -> LinkPayload {
        guard let client = core else { throw CoreError.unavailable }
        let cookies = accounts
        return try await Task.detached(priority: .userInitiated) {
            try client.resolveDownloadLink(item: item, cookies: cookies)
        }.value
    }

    func showOnboardingIfNeeded() {
        if !UserDefaults.standard.bool(forKey: onboardingKey) {
            showOnboarding = true
        }
    }

    func finishOnboarding() {
        UserDefaults.standard.set(true, forKey: onboardingKey)
        showOnboarding = false
    }

    func replayOnboarding() {
        showOnboarding = true
    }

    func cookie(for platform: String) -> String {
        accounts[platform] ?? ""
    }

    func saveAccount(platform: String, value: String) {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            accounts.removeValue(forKey: platform)
        } else {
            accounts[platform] = trimmed
        }
        keychain.save(accounts)
    }

    func clearError() {
        errorMessage = nil
    }

    private var toastToken = 0

    /// 轻量全局 Toast（下载入队/操作结果反馈）；避免依赖系统弹窗打断操作。
    func showToast(_ message: String) {
        toastMessage = message
        toastToken += 1
        let token = toastToken
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) { [weak self] in
            guard let self, self.toastToken == token else { return }
            self.toastMessage = nil
        }
    }

    /// 更新包的 iOS 处理：只把未签名 IPA 加入下载列表，不尝试自动安装（iOS 无法安装未签名 IPA）。
    @MainActor
    func downloadUpdate(_ update: ShiyunUpdate) {
        let url = update.mirrorIPAURL ?? update.ipaURL
        guard let url else {
            showToast(L10n.t("未找到 iOS 更新包地址，请稍后重试", "No iOS update package URL found. Please try again later."))
            availableUpdate = nil
            return
        }
        let baseName = "Shiyun-\(update.version)-iOS-unsigned.ipa"
        if downloads.records.contains(where: { $0.name.hasPrefix("Shiyun-\(update.version)-iOS-unsigned") && $0.state != .failed }) {
            showToast(L10n.t("该版本的更新 IPA 已在下载列表中", "This update IPA is already in Downloads"))
            availableUpdate = nil
            return
        }
        if downloads.enqueue(name: baseName, platform: "github", directURL: url.absoluteString, headers: nil) != nil {
            showToast(L10n.t("已开始应用内下载更新 IPA，完成后在「下载」中分享并用个人证书签名安装", "Downloading the update IPA in-app — share it from Downloads and sign with your own certificate"))
        } else {
            showToast(L10n.t("无法创建更新下载任务，请稍后重试", "Could not create the update download task. Please try again later."))
        }
        availableUpdate = nil
    }

    private var lastUpdateCheckAt: Date = .distantPast
    private var promptedUpdateVersion: String?

    func checkForUpdateIfNeeded() {
        let now = Date()
        guard now.timeIntervalSince(lastUpdateCheckAt) > 120 else { return }
        lastUpdateCheckAt = now
        performUpdateCheck(manual: false)
    }

    /// 设置页「检测更新」手动入口：绕过节流，并给出已是最新 / 检查失败反馈。
    func checkForUpdateManually() {
        lastUpdateCheckAt = Date()
        performUpdateCheck(manual: true)
    }

    private func performUpdateCheck(manual: Bool) {
        guard !isCheckingUpdate else { return }
        isCheckingUpdate = true
        Task.detached(priority: .utility) {
            let result = await ShiyunUpdateChecker.checkDetailed()
            await MainActor.run {
                self.isCheckingUpdate = false
                switch result {
                case .update(let update):
                    if manual || self.promptedUpdateVersion != update.version {
                        self.promptedUpdateVersion = update.version
                        self.availableUpdate = update
                    }
                case .upToDate:
                    if manual {
                        self.showToast(L10n.t("当前已是最新版本", "You're on the latest version"))
                    }
                case .failed:
                    if manual {
                        self.showToast(L10n.t("检查更新失败，请检查网络后重试", "Update check failed. Check your network and try again."))
                    }
                }
            }
        }
    }

    func resolve() {
        let text = linkText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            errorMessage = L10n.t("请先粘贴分享链接或口令", "Paste a share link or code first")
            return
        }
        let pwd = password
        let cookies = accounts
        guard let client = core else {
            errorMessage = CoreError.unavailable.localizedDescription
            return
        }
        isResolving = true
        errorMessage = nil
        note = ""
        ShiyunLog.info("resolve", "start text=\(text.prefix(120)) cookies=\(cookies.keys.sorted().joined(separator: ","))")
        Task.detached(priority: .userInitiated) {
            do {
                let payload = try client.resolve(text: text, manualPwd: pwd, cookies: cookies)
                await MainActor.run {
                    self.parsed = payload.parsed
                    self.items = payload.items
                    self.note = payload.note
                    self.password = ""
                    self.isResolving = false
                    ShiyunLog.info("resolve", "ok platform=\(payload.parsed.platform) items=\(payload.items.count) note=\(payload.note)")
                }
            } catch {
                await MainActor.run {
                    self.errorMessage = error.localizedDescription
                    self.isResolving = false
                    ShiyunLog.error("resolve", "failed error=\(ShiyunLog.describe(error))")
                }
            }
        }
    }

    func clearResult() {
        parsed = nil
        items = []
        note = ""
        errorMessage = nil
    }

    func children(of folder: ResolvedItem) async throws -> [ResolvedItem] {
        let cookies = accounts
        guard let client = core else { throw CoreError.unavailable }
        return try await Task.detached(priority: .userInitiated) {
            try client.listShareDir(item: folder, cookies: cookies)
        }.value
    }

    func listDriveDir(platform: String, cookie: String, parentID: String, keyword: String) async throws -> [ResolvedItem] {
        guard let client = core else { throw CoreError.unavailable }
        return try await Task.detached(priority: .userInitiated) {
            try client.listDriveDir(platform: platform, cookie: cookie, parentID: parentID, keyword: keyword)
        }.value
    }

    func verifyCookie(platform: String, value: String) async throws -> VerifyPayload {
        guard let client = core else { throw CoreError.unavailable }
        return try await Task.detached(priority: .userInitiated) {
            try client.verifyCookie(platform: platform, cookie: value)
        }.value
    }

    func loginWithPassword(platform: String, username: String, password: String) async throws -> LoginPayload {
        guard let client = core else { throw CoreError.unavailable }
        return try await Task.detached(priority: .userInitiated) {
            try client.loginWithPassword(platform: platform, username: username, password: password)
        }.value
    }

    func loginXunleiPassword(username: String, password: String) async throws -> XunleiLoginPayload {
        guard let client = core else { throw CoreError.unavailable }
        return try await Task.detached(priority: .userInitiated) {
            try client.loginXunleiPassword(username: username, password: password)
        }.value
    }

    func sendSmsCode(platform: String, phone: String) async throws -> SmsSendPayload {
        guard let client = core else { throw CoreError.unavailable }
        return try await Task.detached(priority: .userInitiated) {
            try client.sendSmsCode(platform: platform, phone: phone)
        }.value
    }

    func loginWithSms(platform: String, code: String) async throws -> LoginPayload {
        guard let client = core else { throw CoreError.unavailable }
        return try await Task.detached(priority: .userInitiated) {
            try client.loginWithSms(platform: platform, code: code)
        }.value
    }

    func saveShareToDrive(item: ResolvedItem, platform: String, targetDirID: String) async throws {
        guard let client = core else { throw CoreError.unavailable }
        let cookies = accounts
        try await Task.detached(priority: .userInitiated) {
            try client.saveShareToDrive(item: item, platform: platform, cookies: cookies, targetDirID: targetDirID)
        }.value
    }

    private static let baiduLargeFileLimitBytes: Int64 = 300 * 1024 * 1024

    /// 下载入口：百度网盘 >300MB 文件先弹限速提示，确认后再继续（与 Android/Windows 对齐）。
    func download(_ item: ResolvedItem) {
        if shouldConfirmBaiduLargeFile(item) {
            baiduLimitPrompt = BaiduLimitPrompt(item: item)
            return
        }
        performDownload(item)
    }

    func confirmBaiduLargeDownload(_ prompt: BaiduLimitPrompt) {
        baiduLimitPrompt = nil
        performDownload(prompt.item)
    }

    func dismissBaiduLimitPrompt() {
        baiduLimitPrompt = nil
    }

    private func shouldConfirmBaiduLargeFile(_ item: ResolvedItem) -> Bool {
        guard !DownloadSettings.baiduLimitHintDismissed else { return false }
        guard !item.isFolder, item.byteSize > Self.baiduLargeFileLimitBytes else { return false }
        let platform = item.provider.isEmpty ? (parsed?.platform ?? "") : item.provider
        return ProviderConcurrencyPolicy.sourceKey(platform: platform, url: item.url ?? "") == "baidu"
    }

    private func performDownload(_ item: ResolvedItem) {
        guard !preparingItemIDs.contains(item.id) else { return }
        preparingItemIDs = preparingItemIDs.union([item.id])
        errorMessage = nil
        if item.provider.lowercased() == "magnet" || (item.url ?? "").lowercased().hasPrefix("magnet:") {
            let downloads = downloads
            let magnet = item.url ?? ""
            if downloads.enqueue(
                name: item.safeName,
                platform: "magnet",
                directURL: magnet,
                headers: nil,
                expectedSize: 0,
                isHls: false,
                sourceItem: item
            ) == nil {
                errorMessage = L10n.t("磁力链接无效", "The magnet link is invalid")
                showToast(errorMessage ?? "")
            } else {
                showToast(L10n.t("已添加到下载：\(item.safeName)", "Added to downloads: \(item.safeName)"))
            }
            preparingItemIDs = preparingItemIDs.subtracting([item.id])
            return
        }
        let cookies = accounts
        guard let client = core else {
            errorMessage = CoreError.unavailable.localizedDescription
            showToast(L10n.t("下载失败：\(errorMessage ?? "")", "Download failed: \(errorMessage ?? "")"))
            preparingItemIDs = preparingItemIDs.subtracting([item.id])
            return
        }
        let downloads = downloads
        ShiyunLog.info("download", "prepare item=\(item.safeName) platform=\(item.provider) size=\(item.byteSize) host=\(URL(string: item.url ?? "")?.host ?? "-")")
        Task.detached(priority: .userInitiated) {
            do {
                let link = try client.resolveDownloadLink(item: item, cookies: cookies)
                ShiyunLog.info("download", "link ok item=\(item.safeName) host=\(URL(string: link.url)?.host ?? "-") headers=\(link.headers?.keys.sorted().joined(separator: ",") ?? "-")")
                await MainActor.run {
                    if downloads.enqueue(
                        name: item.safeName,
                        platform: item.provider,
                        directURL: link.url,
                        headers: link.headers,
                        expectedSize: item.byteSize,
                        isHls: item.isHls == true,
                        sourceItem: item
                    ) == nil {
                        self.errorMessage = L10n.t("下载链接无效", "The download link is invalid")
                        self.showToast(self.errorMessage ?? "")
                    } else {
                        self.showToast(L10n.t("已添加到下载：\(item.safeName)", "Added to downloads: \(item.safeName)"))
                    }
                    self.preparingItemIDs = self.preparingItemIDs.subtracting([item.id])
                }
            } catch {
                ShiyunLog.error("download", "link failed item=\(item.safeName) error=\(ShiyunLog.describe(error))")
                await MainActor.run {
                    self.errorMessage = error.localizedDescription
                    self.showToast(L10n.t("下载失败：\(error.localizedDescription)", "Download failed: \(error.localizedDescription)"))
                    self.preparingItemIDs = self.preparingItemIDs.subtracting([item.id])
                }
            }
        }
    }
}
