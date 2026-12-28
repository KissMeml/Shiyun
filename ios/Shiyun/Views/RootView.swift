import SwiftUI
import UIKit

private enum MainTab: Int, CaseIterable, Hashable {
    case resolve
    case drive
    case downloads
    case settings

    var title: String {
        switch self {
        case .resolve: return L10n.t("解析", "Resolve")
        case .drive: return L10n.t("网盘", "Drives")
        case .downloads: return L10n.t("下载", "Downloads")
        case .settings: return L10n.t("设置", "Settings")
        }
    }

    var icon: String {
        switch self {
        case .resolve: return "link"
        case .drive: return "externaldrive.fill"
        case .downloads: return "arrow.down.circle.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var showSplash = true

    private var usesPadLayout: Bool {
        UIDevice.current.userInterfaceIdiom == .pad && horizontalSizeClass == .regular
    }

    var body: some View {
        ZStack {
            Group {
                if usesPadLayout {
                    #if compiler(>=6.2)
                    if #available(iOS 18.0, *) {
                        PadNativeRootView()
                    } else {
                        PadRootView()
                    }
                    #else
                    PadRootView()
                    #endif
                } else {
                    #if compiler(>=6.2)
                    if #available(iOS 26.0, *) {
                        ModernRootView()
                    } else {
                        LegacyRootView()
                    }
                    #else
                    LegacyRootView()
                    #endif
                }
            }
            .overlay(alignment: .bottom) {
                if let message = model.toastMessage {
                    toast(message)
                        .padding(.horizontal, 28)
                        .padding(.bottom, 78)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                }
            }
            .animation(.easeOut(duration: 0.2), value: model.toastMessage)

            if showSplash {
                ShiyunSplashView {
                    withAnimation(.easeOut(duration: 0.28)) {
                        showSplash = false
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) {
                        model.showOnboardingIfNeeded()
                    }
                }
                .transition(.opacity)
                .zIndex(20)
            }
        }
        .fullScreenCover(isPresented: $model.showOnboarding) {
            OnboardingView {
                model.finishOnboarding()
            }
        }
        .baiduLimitPromptAlert(model: model)
    }

    @ViewBuilder
    private func toast(_ message: String) -> some View {
        let label = Text(message)
            .font(.system(size: 14, weight: .semibold, design: .rounded))
            .foregroundColor(.primary)
            .lineLimit(2)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .padding(.vertical, 11)

        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            label.glassEffect(.regular, in: Capsule())
        } else {
            label
                .background(Capsule().fill(Color(UIColor.secondarySystemGroupedBackground).opacity(0.98)))
                .overlay(Capsule().stroke(Color.primary.opacity(0.08), lineWidth: 1))
                .shadow(color: Color.black.opacity(0.12), radius: 8, x: 0, y: 3)
        }
        #else
        label
            .background(Capsule().fill(Color(UIColor.secondarySystemGroupedBackground).opacity(0.98)))
            .overlay(Capsule().stroke(Color.primary.opacity(0.08), lineWidth: 1))
            .shadow(color: Color.black.opacity(0.12), radius: 8, x: 0, y: 3)
        #endif
    }
}

/// iOS 26+ 现代 UI：全部使用系统原生 Liquid Glass 组件。
/// 系统 TabView 自动呈现 Liquid Glass Tab 栏；各 Tab 内部使用 NavigationStack + List + 原生工具栏。
@available(iOS 26.0, *)
private struct ModernRootView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.scenePhase) private var scenePhase
    @State private var selectedTab: MainTab = .resolve

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab(MainTab.resolve.title, systemImage: MainTab.resolve.icon, value: MainTab.resolve) {
                ResolveView()
            }
            Tab(MainTab.drive.title, systemImage: MainTab.drive.icon, value: MainTab.drive) {
                DriveView()
            }
            Tab(MainTab.downloads.title, systemImage: MainTab.downloads.icon, value: MainTab.downloads) {
                DownloadsView()
            }
            Tab(MainTab.settings.title, systemImage: MainTab.settings.icon, value: MainTab.settings) {
                SettingsView()
            }
        }
        .tint(ShiyunPalette.blue)
        .task {
            model.checkForUpdateIfNeeded()
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                model.checkForUpdateIfNeeded()
            }
        }
        .alert(item: $model.availableUpdate) { update in
            Alert(
                title: Text(L10n.t("发现新版本 v\(update.version)", "Update v\(update.version) available")),
                message: Text((update.notes.isEmpty
                              ? L10n.t("检测到新的拾云版本。", "A newer Shiyun release is available.")
                              : update.notes + "\n\n")
                    + L10n.t("将下载未签名 IPA 到「下载」，不会自动安装；请下载后用个人证书签名安装。",
                             "The unsigned IPA will be added to Downloads and will not install automatically; sign it with your own certificate.")),
                primaryButton: .default(Text(L10n.t("下载更新", "Download Update"))) {
                    model.downloadUpdate(update)
                },
                secondaryButton: .cancel(Text(L10n.t("稍后", "Later"))) {
                    model.availableUpdate = nil
                }
            )
        }
    }
}
