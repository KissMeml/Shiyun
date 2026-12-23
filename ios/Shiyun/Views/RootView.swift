import SwiftUI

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

    var body: some View {
        Group {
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
        .overlay(alignment: .bottom) {
            if let message = model.toastMessage {
                toast(message)
                    .padding(.horizontal, 28)
                    .padding(.bottom, 78)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .animation(.easeOut(duration: 0.2), value: model.toastMessage)
        .onAppear {
            model.showOnboardingIfNeeded()
        }
        .fullScreenCover(isPresented: $model.showOnboarding) {
            OnboardingView {
                model.finishOnboarding()
            }
        }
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
                message: Text(update.notes.isEmpty
                              ? L10n.t("检测到新的拾云版本，前往 GitHub Release 下载更新。",
                                       "A newer Shiyun release is available on GitHub.")
                              : update.notes),
                primaryButton: .default(Text(L10n.t("前往更新", "Update"))) {
                    ShiyunUpdateChecker.openPreferred(update)
                    model.availableUpdate = nil
                },
                secondaryButton: .cancel(Text(L10n.t("稍后", "Later"))) {
                    model.availableUpdate = nil
                }
            )
        }
    }
}
