import SwiftUI
import UIKit
import WebKit

final class WebViewHandle: ObservableObject {
    weak var webView: WKWebView?
}

struct WebLoginView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.presentationMode) private var presentationMode
    let provider: Provider
    let site: WebLoginSite
    let onSaved: (String) -> Void

    @StateObject private var handle = WebViewHandle()
    @State private var isLoading = true
    @State private var checking = false
    @State private var saved = false
    @State private var message: String?
    @State private var lastFailedCredential = ""
    @State private var lastFailedAt = Date.distantPast
    @State private var sessionReady = false

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                if sessionReady {
                    LoginWebView(
                        url: site.loginURL,
                        userAgent: site.userAgent,
                        injectedScript: site.injectedScript,
                        handle: handle,
                        isLoading: $isLoading
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                if !sessionReady || isLoading {
                    ProgressView()
                }
            }
            if let message = message {
                Text(message)
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color(UIColor.secondarySystemBackground))
            }
        }
        .navigationTitle("\(provider.displayName) \(L10n.t("登录", "Login"))")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    manualSave()
                } label: {
                    if checking {
                        ProgressView()
                    } else {
                        Text(L10n.t("提取并保存", "Extract & Save"))
                    }
                }
                .disabled(checking || saved)
            }
        }
        .task {
            if !sessionReady {
                await WebSessionCleaner.clear(for: site)
                sessionReady = true
            }
            while !Task.isCancelled && !saved {
                try? await Task.sleep(nanoseconds: 1_500_000_000)
                if Task.isCancelled || saved { break }
                await autoDetectTick()
            }
        }
    }

    private func manualSave() {
        guard !checking else { return }
        Task { @MainActor in
            let credential = await extractCredential()
            if credential.isEmpty {
                message = L10n.t("未检测到登录态，请先在网页中完成登录", "No login session found yet. Complete sign-in on the page first.")
                return
            }
            await verifyAndStore(credential, manual: true)
        }
    }

    @MainActor
    private func autoDetectTick() async {
        guard !checking, !saved else { return }
        let platform = provider.key
        let credential = await extractCredential()
        guard LoginConfig.isPlausible(platform: platform, credential: credential) else { return }
        if credential == lastFailedCredential && Date().timeIntervalSince(lastFailedAt) < 10 { return }
        await verifyAndStore(credential, manual: false)
    }

    @MainActor
    private func verifyAndStore(_ credential: String, manual: Bool) async {
        guard !checking && !saved else { return }
        checking = true
        if manual { message = nil }
        defer { checking = false }
        let platform = provider.key
        do {
            let payload = try await model.verifyCookie(platform: platform, value: credential)
            if payload.ok {
                model.saveAccount(platform: platform, value: credential)
                saved = true
                onSaved(credential)
                presentationMode.wrappedValue.dismiss()
                return
            }
            lastFailedCredential = credential
            lastFailedAt = Date()
            if manual {
                message = L10n.t("未通过登录验证，请完成登录后再试", "Login check did not pass. Complete sign-in and try again.")
            }
        } catch {
            lastFailedCredential = credential
            lastFailedAt = Date()
            if manual {
                message = error.localizedDescription
            }
        }
    }

    @MainActor
    private func extractCredential() async -> String {
        if let script = site.tokenScript {
            let token = (await evaluateJavaScript(script)).trimmingCharacters(in: .whitespacesAndNewlines)
            if !token.isEmpty { return token }
            if site.tokenOnly { return "" }
        }
        let cookies: [HTTPCookie] = await withCheckedContinuation { (continuation: CheckedContinuation<[HTTPCookie], Never>) in
            WKWebsiteDataStore.default().httpCookieStore.getAllCookies { result in
                continuation.resume(returning: result)
            }
        }
        return LoginConfig.buildCookieHeader(cookies: cookies, hosts: site.cookieHosts, keepKeys: site.keepCookieKeys)
    }

    @MainActor
    private func evaluateJavaScript(_ script: String) async -> String {
        guard let webView = handle.webView else { return "" }
        return await withCheckedContinuation { (continuation: CheckedContinuation<String, Never>) in
            webView.evaluateJavaScript(script) { result, _ in
                if let text = result as? String {
                    continuation.resume(returning: text)
                } else if let number = result as? NSNumber {
                    continuation.resume(returning: number.stringValue)
                } else {
                    continuation.resume(returning: "")
                }
            }
        }
    }
}

struct LoginWebView: UIViewRepresentable {
    let url: URL
    let userAgent: String?
    let injectedScript: String?
    let handle: WebViewHandle
    @Binding var isLoading: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator(isLoading: $isLoading, injectedScript: injectedScript)
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()
        if let script = injectedScript, !script.isEmpty {
            configuration.userContentController.addUserScript(WKUserScript(
                source: script,
                injectionTime: .atDocumentEnd,
                forMainFrameOnly: false
            ))
        }
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.isMultipleTouchEnabled = true
        webView.scrollView.pinchGestureRecognizer?.isEnabled = true
        webView.scrollView.minimumZoomScale = 1
        webView.scrollView.maximumZoomScale = 5
        webView.scrollView.bouncesZoom = true
        if let userAgent = userAgent {
            webView.customUserAgent = userAgent
        }
        handle.webView = webView
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        handle.webView = uiView
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        private let isLoading: Binding<Bool>
        private let injectedScript: String?

        init(isLoading: Binding<Bool>, injectedScript: String?) {
            self.isLoading = isLoading
            self.injectedScript = injectedScript
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            isLoading.wrappedValue = true
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            isLoading.wrappedValue = false
            if let script = injectedScript, !script.isEmpty {
                webView.evaluateJavaScript(script, completionHandler: nil)
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            isLoading.wrappedValue = false
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            isLoading.wrappedValue = false
        }

        func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            if navigationAction.targetFrame == nil, let url = navigationAction.request.url {
                webView.load(URLRequest(url: url))
            }
            return nil
        }
    }
}
