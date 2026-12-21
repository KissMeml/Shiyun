import SwiftUI

/// 支持开发页：微信 / 支付宝赞赏码与 GitHub Star 入口。
struct SupportView: View {
    @State private var selected = 0

    private var hint: String {
        selected == 0
            ? L10n.t("截图保存后，可从微信「扫一扫」的相册中识别", "Save a screenshot and scan it from WeChat's album scanner")
            : L10n.t("截图保存后，可从支付宝「扫一扫」的相册中识别", "Save a screenshot and scan it from Alipay's album scanner")
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(L10n.t("拾云一直免费、开源且无广告", "Shiyun is free, open source and ad-free"))
                        .font(.headline)
                    Text(L10n.t(
                        "如果拾云帮到了你，可以扫码支持后续维护与更新。",
                        "If Shiyun helps you, you can scan a code to support ongoing maintenance and updates."
                    ))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Picker(L10n.t("赞赏方式", "Payment method"), selection: $selected) {
                    Text(L10n.t("微信", "WeChat")).tag(0)
                    Text(L10n.t("支付宝", "Alipay")).tag(1)
                }
                .pickerStyle(.segmented)

                Image(selected == 0 ? "SupportWeixin" : "SupportAlipay")
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity)
                    .frame(maxHeight: selected == 0 ? 360 : 440)
                    .padding(12)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .shadow(color: Color.black.opacity(0.08), radius: 6, y: 2)

                Text(hint)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                VStack(alignment: .leading, spacing: 10) {
                    Text(L10n.t("不方便赞赏也没关系，给开源仓库点一颗 Star 同样是对项目最大的鼓励。",
                                "No tip needed — a Star on the open-source repository also helps a lot."))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Link(destination: URL(string: "https://github.com/KissMeml/Shiyun")!) {
                        Label(L10n.t("GitHub 点亮 Star · KissMeml/Shiyun", "Star on GitHub · KissMeml/Shiyun"),
                              systemImage: "star.fill")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Color.accentColor.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(20)
        }
        .navigationTitle(L10n.t("支持开发", "Support"))
        .navigationBarTitleDisplayMode(.inline)
    }
}
