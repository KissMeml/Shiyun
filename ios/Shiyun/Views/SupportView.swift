import SwiftUI

/// 支持开发页：微信 / 支付宝赞赏码与 GitHub Star 入口。
/// iOS 26+ 使用原生玻璃按钮，旧系统使用系统胶囊按钮。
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
                VStack(alignment: .leading, spacing: 10) {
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
                        .background(Color.white, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    Text(hint)
                        .font(.footnote)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)

                VStack(alignment: .leading, spacing: 11) {
                    Text(L10n.t(
                        "不方便赞赏也没关系，给开源仓库点一颗 Star 同样是对项目最大的鼓励。",
                        "No tip needed — a Star on the open-source repository also helps a lot."
                    ))
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    websiteButton
                    githubStarButton
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 18)
            .padding(.top, 12)
            .padding(.bottom, 28)
        }
        .navigationTitle(L10n.t("支持开发", "Support"))
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private var websiteButton: some View {
        Link(destination: ShiyunLinks.website) {
            Label(L10n.t("访问拾云官网", "Visit official website"), systemImage: "globe")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .tint(ShiyunPalette.blue)
    }

    @ViewBuilder
    private var githubStarButton: some View {
        let label = HStack(spacing: 8) {
            Image(systemName: "star.fill")
            Text(L10n.t("GitHub 点亮 Star · KissMeml/Shiyun", "Star on GitHub · KissMeml/Shiyun"))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)

        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            Link(destination: URL(string: "https://github.com/KissMeml/Shiyun")!) {
                label
            }
            .buttonStyle(.glassProminent)
            .tint(ShiyunPalette.blue)
        } else {
            Link(destination: URL(string: "https://github.com/KissMeml/Shiyun")!) {
                label
            }
            .buttonStyle(.borderedProminent)
            .tint(ShiyunPalette.blue)
        }
        #else
        Link(destination: URL(string: "https://github.com/KissMeml/Shiyun")!) {
            label
        }
        .buttonStyle(.borderedProminent)
        .tint(ShiyunPalette.blue)
        #endif
    }
}
