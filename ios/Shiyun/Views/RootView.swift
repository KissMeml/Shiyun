import SwiftUI

struct RootView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        TabView {
            ResolveView()
                .tabItem {
                    Label(L10n.t("解析", "Resolve"), systemImage: "link")
                }
            DriveView()
                .tabItem {
                    Label(L10n.t("网盘", "Drives"), systemImage: "externaldrive.fill")
                }
            DownloadsView()
                .tabItem {
                    Label(L10n.t("下载", "Downloads"), systemImage: "arrow.down.circle")
                }
            SettingsView()
                .tabItem {
                    Label(L10n.t("设置", "Settings"), systemImage: "gearshape")
                }
        }
    }
}
