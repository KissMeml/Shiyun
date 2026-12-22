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
                Text(message)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(.primary)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 11)
                    .background(
                        Capsule().fill(Color(UIColor.secondarySystemGroupedBackground).opacity(0.98))
                    )
                    .overlay(
                        Capsule().stroke(Color.primary.opacity(0.08), lineWidth: 1)
                    )
                    .shadow(color: Color.black.opacity(0.12), radius: 8, x: 0, y: 3)
                    .padding(.horizontal, 28)
                    .padding(.bottom, 78)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .animation(.easeOut(duration: 0.2), value: model.toastMessage)
    }
}

/// iOS 26+ 现代 UI（原生 Liquid Glass）；旧系统走 LegacyRootView 的轻量原生 TabView + List。
@available(iOS 16.0, *)
private struct ModernRootView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.scenePhase) private var scenePhase
    @State private var selectedTab: MainTab = .resolve
    @State private var visitedTabs: Set<MainTab> = [.resolve]

    var body: some View {
        ZStack {
            // 每个 Tab 自己带有轻量渐变背景，根节点只保留纯色，避免多层全屏渐变叠加。
            Color(UIColor.systemGroupedBackground)
                .ignoresSafeArea()
            ForEach(MainTab.allCases, id: \.self) { tab in
                if visitedTabs.contains(tab) {
                    tabContent(tab)
                        .opacity(selectedTab == tab ? 1 : 0)
                        .allowsHitTesting(selectedTab == tab)
                        .accessibilityHidden(selectedTab != tab)
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            ShiyunTabBar(selection: $selectedTab)
        }
        .onChange(of: selectedTab) { tab in
            visitedTabs.insert(tab)
        }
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
                    ShiyunUpdateChecker.open(update.pageURL)
                    model.availableUpdate = nil
                },
                secondaryButton: .cancel(Text(L10n.t("稍后", "Later"))) {
                    model.availableUpdate = nil
                }
            )
        }
    }

    @ViewBuilder
    private func tabContent(_ tab: MainTab) -> some View {
        switch tab {
        case .resolve:
            ResolveView()
        case .drive:
            DriveView()
        case .downloads:
            DownloadsView()
        case .settings:
            SettingsView()
        }
    }
}

private struct ShiyunTabBar: View {
    @Binding var selection: MainTab

    var body: some View {
        HStack(spacing: 4) {
            ForEach(MainTab.allCases, id: \.self) { tab in
                let active = tab == selection
                Button {
                    // 直接切换，不再用 spring 动画驱动整棵页面树（旧实现会在切换时重建并动画整页，造成掉帧）。
                    selection = tab
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 19, weight: .semibold))
                        Text(tab.title)
                            .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                            .lineLimit(1)
                    }
                    .foregroundColor(active ? .white : .secondary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(
                        Group {
                            if active {
                                Capsule().fill(ShiyunPalette.primaryGradient)
                            } else {
                                Color.clear
                            }
                        }
                    )
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tab.title)
                .accessibilityAddTraits(active ? .isSelected : [])
            }
        }
        .padding(5)
        // 双 UI：iOS 26+ 原生 Liquid Glass，其余机型使用经典不透明胶囊。
        .floatingGlassBar()
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .padding(.bottom, 6)
    }
}
