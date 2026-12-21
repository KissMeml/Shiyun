import SwiftUI

private enum MainTab: Int, CaseIterable {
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
    @State private var selectedTab: MainTab = .resolve

    var body: some View {
        ZStack {
            ShiyunBackground()
            Group {
                switch selectedTab {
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
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            ShiyunTabBar(selection: $selectedTab)
        }
    }
}

private struct ShiyunTabBar: View {
    @Binding var selection: MainTab

    var body: some View {
        HStack(spacing: 4) {
            ForEach(MainTab.allCases, id: \.rawValue) { tab in
                let active = tab == selection
                Button {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                        selection = tab
                    }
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
        .background(.ultraThinMaterial)
        .clipShape(Capsule())
        .overlay(
            Capsule().stroke(Color.white.opacity(0.35), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.16), radius: 18, x: 0, y: 8)
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .padding(.bottom, 6)
    }
}
