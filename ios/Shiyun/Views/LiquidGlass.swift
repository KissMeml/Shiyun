import SwiftUI

/// 拾云双 UI 策略：
/// - 支持 Liquid Glass 的设备（iOS 26+，且以 Xcode 26+ SDK 编译）使用系统原生液态玻璃；
/// - 其余机型（iOS 15–25，iPhone / iPad 通用）保持经典不透明 UI，不做仿液态玻璃。

// MARK: - 卡片：原生液态玻璃 / 现有经典卡片

struct AdaptiveCardModifier: ViewModifier {
    let padding: CGFloat
    let radius: CGFloat

    @ViewBuilder
    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            content
                .padding(padding)
                .glassEffect(
                    .regular,
                    in: RoundedRectangle(cornerRadius: radius, style: .continuous)
                )
        } else {
            content.modifier(ClassicCardModifier(padding: padding, radius: radius))
        }
        #else
        content.modifier(ClassicCardModifier(padding: padding, radius: radius))
        #endif
    }
}

private struct ClassicCardModifier: ViewModifier {
    let padding: CGFloat
    let radius: CGFloat
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .padding(padding)
            .background(shape.fill(Color(UIColor.secondarySystemGroupedBackground)))
            .overlay(
                shape.stroke(Color.primary.opacity(colorScheme == .dark ? 0.10 : 0.055), lineWidth: 1)
            )
            .shadow(
                color: Color.black.opacity(colorScheme == .dark ? 0.16 : 0.045),
                radius: 7,
                x: 0,
                y: 3
            )
    }
}

// MARK: - 悬浮底部导航栏

struct AdaptiveFloatingBarModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme

    @ViewBuilder
    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: Capsule())
        } else {
            classic(content)
        }
        #else
        classic(content)
        #endif
    }

    private func classic(_ content: Content) -> some View {
        content
            .background(
                Capsule().fill(Color(UIColor.secondarySystemGroupedBackground).opacity(0.98))
            )
            .clipShape(Capsule())
            .overlay(
                Capsule().stroke(Color.primary.opacity(0.08), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.10), radius: 7, x: 0, y: 3)
    }
}

extension View {
    /// 拾云卡片容器：支持液态玻璃的机型走原生玻璃，其余走经典卡片。
    func glassCard(padding: CGFloat = 18, radius: CGFloat = 24) -> some View {
        modifier(AdaptiveCardModifier(padding: padding, radius: radius))
    }

    /// 悬浮底部栏：支持液态玻璃的机型走原生玻璃，其余走经典不透明胶囊。
    func floatingGlassBar() -> some View {
        modifier(AdaptiveFloatingBarModifier())
    }
}
