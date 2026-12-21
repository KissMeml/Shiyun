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
        ZStack {
            ShiyunBackground()
            ScrollView {
                VStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 11) {
                            IconTile(systemName: "heart.fill", colors: [ShiyunPalette.pink, ShiyunPalette.violet], size: 42)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L10n.t("支持拾云继续更新", "Support Shiyun"))
                                    .font(.system(size: 20, weight: .bold, design: .rounded))
                                Text(L10n.t("一直免费、开源且无广告", "Free, open source and ad-free"))
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        Text(L10n.t(
                            "如果拾云帮到了你，可以扫码支持后续维护与更新。",
                            "If Shiyun helps you, you can scan a code to support ongoing maintenance and updates."
                        ))
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .glassCard(padding: 17, radius: 24)

                    Picker(L10n.t("赞赏方式", "Payment method"), selection: $selected) {
                        Text(L10n.t("微信", "WeChat")).tag(0)
                        Text(L10n.t("支付宝", "Alipay")).tag(1)
                    }
                    .pickerStyle(.segmented)

                    VStack(spacing: 12) {
                        Image(selected == 0 ? "SupportWeixin" : "SupportAlipay")
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: .infinity)
                            .frame(maxHeight: selected == 0 ? 340 : 420)
                            .padding(12)
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                            .shadow(color: Color.black.opacity(0.10), radius: 14, x: 0, y: 7)
                        Text(hint)
                            .font(.footnote)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .glassCard(padding: 14, radius: 26)

                    VStack(alignment: .leading, spacing: 11) {
                        Text(L10n.t(
                            "不方便赞赏也没关系，给开源仓库点一颗 Star 同样是对项目最大的鼓励。",
                            "No tip needed — a Star on the open-source repository also helps a lot."
                        ))
                        .font(.footnote)
                        .foregroundColor(.secondary)
                        Link(destination: URL(string: "https://github.com/KissMeml/Shiyun")!) {
                            HStack(spacing: 8) {
                                Image(systemName: "star.fill")
                                Text(L10n.t("GitHub 点亮 Star · KissMeml/Shiyun", "Star on GitHub · KissMeml/Shiyun"))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(ShiyunPrimaryButtonStyle())
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .glassCard(padding: 16, radius: 22)
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 28)
            }
        }
        .navigationTitle(L10n.t("支持开发", "Support"))
        .navigationBarTitleDisplayMode(.inline)
    }
}
