import SwiftUI
import UIKit

/// 应用内完整日志查看器：自动刷新、复制、导出分享与清空。
struct LogViewerView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var showShare = false
    @State private var autoRefresh = true

    var body: some View {
        if #available(iOS 16.0, *) {
            NavigationStack { content }
        } else {
            NavigationView { content }
                .navigationViewStyle(.stack)
        }
    }

    private var content: some View {
        LogTextView(text: text)
            .ignoresSafeArea(edges: .bottom)
            .navigationTitle(L10n.t("全部日志", "All Logs"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(L10n.t("关闭", "Close")) { dismiss() }
                }
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button {
                        autoRefresh.toggle()
                    } label: {
                        Image(systemName: autoRefresh ? "pause.circle" : "play.circle")
                    }
                    .accessibilityLabel(autoRefresh ? L10n.t("暂停自动刷新", "Pause auto refresh") : L10n.t("恢复自动刷新", "Resume auto refresh"))
                    Button {
                        UIPasteboard.general.string = text
                    } label: {
                        Image(systemName: "doc.on.doc")
                    }
                    .accessibilityLabel(L10n.t("复制全部日志", "Copy all logs"))
                    Button {
                        showShare = true
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .accessibilityLabel(L10n.t("导出并分享全部日志", "Export and share all logs"))
                    Button(role: .destructive) {
                        ShiyunLog.clear()
                        text = ""
                    } label: {
                        Image(systemName: "trash")
                    }
                    .accessibilityLabel(L10n.t("清空日志", "Clear logs"))
                }
            }
            .task {
                reload()
                while !Task.isCancelled {
                    try? await Task.sleep(nanoseconds: 1_500_000_000)
                    if Task.isCancelled { break }
                    if autoRefresh { reload() }
                }
            }
            .sheet(isPresented: $showShare) {
                ShareSheet(activityItems: [ShiyunLog.exportURL()])
            }
    }

    private func reload() {
        let latest = ShiyunLog.readAll()
        if latest != text { text = latest }
    }
}

private struct LogTextView: UIViewRepresentable {
    let text: String

    func makeUIView(context: Context) -> UITextView {
        let view = UITextView()
        view.isEditable = false
        view.isSelectable = true
        view.alwaysBounceVertical = true
        view.backgroundColor = UIColor.secondarySystemBackground
        view.font = UIFont.monospacedSystemFont(ofSize: 11, weight: .regular)
        view.textColor = UIColor.label
        view.textContainerInset = UIEdgeInsets(top: 12, left: 10, bottom: 24, right: 10)
        view.text = text
        return view
    }

    func updateUIView(_ uiView: UITextView, context: Context) {
        guard uiView.text != text else { return }
        let atBottom = uiView.contentOffset.y + uiView.bounds.height >= uiView.contentSize.height - 40
        uiView.text = text
        if atBottom, !text.isEmpty {
            let end = NSRange(location: (text as NSString).length, length: 0)
            uiView.scrollRangeToVisible(end)
        }
    }
}
