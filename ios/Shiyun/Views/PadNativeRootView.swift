import SwiftUI
import UIKit

/// iPadOS 18+ 原生侧栏界面：使用系统 TabView(.sidebarAdaptable) 的原生 Liquid Glass 侧栏，
/// 侧栏头部显示品牌，底部常驻实时下载速度；各页面内部继续使用双栏大屏布局。
@available(iOS 18.0, *)
struct PadNativeRootView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.scenePhase) private var scenePhase
    @State private var section: PadSection = .resolve

    var body: some View {
        TabView(selection: $section) {
            Tab(PadSection.resolve.title, systemImage: PadSection.resolve.icon, value: PadSection.resolve) {
                PadResolveView()
            }
            Tab(PadSection.drive.title, systemImage: PadSection.drive.icon, value: PadSection.drive) {
                PadDriveView()
            }
            Tab(PadSection.downloads.title, systemImage: PadSection.downloads.icon, value: PadSection.downloads) {
                PadDownloadsView()
            }
            Tab(PadSection.settings.title, systemImage: PadSection.settings.icon, value: PadSection.settings) {
                PadSettingsView()
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        .tint(ShiyunPalette.blue)
        .tabViewSidebarHeader {
            HStack(spacing: 9) {
                Image("app_icon_splash")
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 34, height: 34)
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                VStack(alignment: .leading, spacing: 0) {
                    Text("拾云").font(.system(size: 16, weight: .bold, design: .rounded))
                    Text("Shiyun").font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundColor(.secondary)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
        }
        .tabViewSidebarFooter {
            PadNativeSpeedFooter(downloads: model.downloads)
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

private struct PadNativeSpeedFooter: View {
    @ObservedObject var downloads: DownloadManager

    private var runningTasks: [DownloadRecord] {
        downloads.records.filter { $0.state == .running }
    }
    private var pausedCount: Int {
        downloads.records.filter { $0.state == .paused || $0.state == .queued }.count
    }
    private var completedCount: Int {
        downloads.records.filter { $0.state == .completed }.count
    }
    private var speed: Double {
        runningTasks.reduce(0) { $0 + ($1.speedBytesPerSecond ?? 0) }
    }
    private var summary: String {
        if !runningTasks.isEmpty {
            if pausedCount > 0 {
                return L10n.t("\(runningTasks.count) 个进行中 · \(pausedCount) 个等待", "\(runningTasks.count) active · \(pausedCount) waiting")
            }
            return L10n.t("\(runningTasks.count) 个任务进行中", "\(runningTasks.count) active")
        }
        if pausedCount > 0 { return L10n.t("\(pausedCount) 个任务已暂停", "\(pausedCount) paused") }
        if completedCount > 0 { return L10n.t("空闲 · 已完成 \(completedCount) 个", "Idle · \(completedCount) done") }
        return L10n.t("空闲 · 暂无下载", "Idle · no downloads")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                Image(systemName: "speedometer")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(ShiyunPalette.blue)
                Text(L10n.t("实时下载速度", "Live Speed"))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.secondary)
                Spacer(minLength: 0)
                Circle()
                    .fill(runningTasks.isEmpty ? Color.secondary.opacity(0.35) : ShiyunPalette.green)
                    .frame(width: 7, height: 7)
            }
            Text(formatSpeed(runningTasks.isEmpty ? 0 : speed))
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(summary)
                .font(.system(size: 10))
                .foregroundColor(.secondary)
                .lineLimit(1)

            if let current = runningTasks.first {
                VStack(alignment: .leading, spacing: 3) {
                    Text(current.name)
                        .font(.system(size: 10, weight: .medium))
                        .lineLimit(1)
                    PadMiniProgress(progress: current.progress, active: true)
                    HStack {
                        Text("\(Int(current.progress * 100))%")
                        Spacer(minLength: 0)
                        if current.totalBytes > 0 {
                            Text(formatBytes(current.receivedBytes))
                        }
                    }
                    .font(.system(size: 9))
                    .foregroundColor(.secondary)
                }
                .padding(.top, 2)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
    }
}
