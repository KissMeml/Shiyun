import SwiftUI

/// 百度网盘 >300MB 文件的下载前限速提示（与 Android/Windows 对齐）。
struct BaiduLimitPrompt: Identifiable {
    let id = UUID()
    let item: ResolvedItem
}

private struct BaiduLimitPromptPresenter: View {
    @ObservedObject var model: AppModel

    var body: some View {
        Color.clear
            .frame(width: 0, height: 0)
            .alert(item: $model.baiduLimitPrompt) { prompt in
                Alert(
                    title: Text(L10n.t("下载大文件提示", "Large File Notice")),
                    message: Text(L10n.t(
                        "百度网盘非会员超过300MB会被限速，下载速度可能较慢。是否继续下载？",
                        "Baidu Netdisk throttles non-VIP downloads over 300 MB, so speeds may be slow. Continue downloading?"
                    )),
                    primaryButton: .default(Text(L10n.t("继续下载", "Continue"))) {
                        model.confirmBaiduLargeDownload(prompt)
                    },
                    secondaryButton: .cancel(Text(L10n.t("取消", "Cancel"))) {
                        model.dismissBaiduLimitPrompt()
                    }
                )
            }
    }
}

extension View {
    /// 挂在根视图上一次即可覆盖所有 Tab / 解析页 / 网盘页的下载入口。
    func baiduLimitPromptAlert(model: AppModel) -> some View {
        background(BaiduLimitPromptPresenter(model: model))
    }
}
