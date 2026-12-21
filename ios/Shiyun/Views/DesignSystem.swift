import SwiftUI
import UIKit

/// 拾云 iOS 现代设计系统：柔和渐变背景、圆角卡片、胶囊按钮与玻璃悬浮导航。
enum ShiyunPalette {
    static let blue = Color(red: 0.25, green: 0.50, blue: 1.0)
    static let sky = Color(red: 0.31, green: 0.75, blue: 0.99)
    static let mint = Color(red: 0.17, green: 0.78, blue: 0.66)
    static let violet = Color(red: 0.54, green: 0.40, blue: 0.97)
    static let pink = Color(red: 1.0, green: 0.43, blue: 0.62)
    static let amber = Color(red: 1.0, green: 0.64, blue: 0.25)
    static let green = Color(red: 0.16, green: 0.73, blue: 0.45)
    static let red = Color(red: 0.94, green: 0.27, blue: 0.34)

    static let primaryGradient = LinearGradient(
        colors: [Color(red: 0.22, green: 0.50, blue: 1.0), Color(red: 0.36, green: 0.74, blue: 0.99)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    static let mintGradient = LinearGradient(
        colors: [mint, sky],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    static let warmGradient = LinearGradient(
        colors: [pink, violet],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

struct ShiyunBackground: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        // 只用一层静态渐变模拟环境光：不再对大圆做实时高斯模糊，滚动和切换页面时 GPU 开销明显更低。
        ZStack {
            Color(UIColor.systemGroupedBackground)
            LinearGradient(
                colors: [
                    ShiyunPalette.blue.opacity(colorScheme == .dark ? 0.18 : 0.10),
                    Color.clear,
                    ShiyunPalette.mint.opacity(colorScheme == .dark ? 0.13 : 0.08),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        .ignoresSafeArea()
    }
}

private struct ShiyunCardModifier: ViewModifier {
    let padding: CGFloat
    let radius: CGFloat
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(Color(UIColor.secondarySystemGroupedBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(Color.primary.opacity(colorScheme == .dark ? 0.10 : 0.055), lineWidth: 1)
            )
            .shadow(
                color: Color.black.opacity(colorScheme == .dark ? 0.16 : 0.045),
                radius: 7,
                x: 0,
                y: 3
            )
    }
}

extension View {
    func glassCard(padding: CGFloat = 18, radius: CGFloat = 24) -> some View {
        modifier(ShiyunCardModifier(padding: padding, radius: radius))
    }
}

struct IconTile: View {
    let systemName: String
    var colors: [Color] = [ShiyunPalette.blue, ShiyunPalette.sky]
    var size: CGFloat = 44

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.31, style: .continuous)
                .fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: size, height: size)
                .overlay(
                    RoundedRectangle(cornerRadius: size * 0.31, style: .continuous)
                        .stroke(Color.white.opacity(0.16), lineWidth: 1)
                )
            Image(systemName: systemName)
                .font(.system(size: size * 0.43, weight: .semibold))
                .foregroundColor(.white)
        }
    }
}

struct ShiyunPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        StyleBody(configuration: configuration)
    }

    private struct StyleBody: View {
        let configuration: Configuration
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .frame(minHeight: 46)
                .background(ShiyunPalette.primaryGradient)
                .clipShape(Capsule())
                .shadow(color: ShiyunPalette.blue.opacity(isEnabled ? 0.22 : 0), radius: 5, x: 0, y: 2)
                .opacity(isEnabled ? (configuration.isPressed ? 0.86 : 1) : 0.42)
                .scaleEffect(configuration.isPressed ? 0.97 : 1)
                .animation(.easeOut(duration: 0.16), value: configuration.isPressed)
        }
    }
}

struct ShiyunSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        StyleBody(configuration: configuration)
    }

    private struct StyleBody: View {
        let configuration: Configuration
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundColor(.primary)
                .padding(.horizontal, 14)
                .frame(minHeight: 44)
                .background(Color(UIColor.tertiarySystemFill))
                .clipShape(Capsule())
                .overlay(Capsule().stroke(Color.primary.opacity(0.06), lineWidth: 1))
                .opacity(isEnabled ? (configuration.isPressed ? 0.82 : 1) : 0.42)
                .scaleEffect(configuration.isPressed ? 0.97 : 1)
                .animation(.easeOut(duration: 0.16), value: configuration.isPressed)
        }
    }
}

struct ShiyunSectionHeader: View {
    let title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 20, weight: .bold, design: .rounded))
            if let subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct StatusPill: View {
    let text: String
    var color: Color = ShiyunPalette.green
    var icon: String? = nil

    var body: some View {
        HStack(spacing: 4) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .bold))
            }
            Text(text)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
        }
        .foregroundColor(color)
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(color.opacity(0.14))
        .clipShape(Capsule())
    }
}

struct EmptyStateCard: View {
    let icon: String
    let title: String
    let message: String
    var colors: [Color] = [ShiyunPalette.blue, ShiyunPalette.sky]

    var body: some View {
        VStack(spacing: 14) {
            IconTile(systemName: icon, colors: colors, size: 64)
            Text(title)
                .font(.system(size: 18, weight: .bold, design: .rounded))
            Text(message)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
        }
        .frame(maxWidth: .infinity)
        .glassCard(padding: 26, radius: 28)
    }
}


func providerColors(for key: String) -> [Color] {
    switch key.lowercased() {
    case "quark": return [ShiyunPalette.blue, ShiyunPalette.sky]
    case "uc": return [ShiyunPalette.amber, ShiyunPalette.pink]
    case "xunlei": return [ShiyunPalette.sky, ShiyunPalette.blue]
    case "baidu": return [ShiyunPalette.blue, ShiyunPalette.violet]
    case "pan123": return [ShiyunPalette.blue, ShiyunPalette.mint]
    case "c139": return [ShiyunPalette.mint, ShiyunPalette.sky]
    case "pan115": return [ShiyunPalette.sky, ShiyunPalette.violet]
    case "aliyun": return [ShiyunPalette.violet, ShiyunPalette.blue]
    case "tianyi": return [ShiyunPalette.mint, ShiyunPalette.blue]
    case "weiyun": return [ShiyunPalette.blue, ShiyunPalette.mint]
    case "wopan": return [ShiyunPalette.red, ShiyunPalette.amber]
    case "ctfile": return [ShiyunPalette.amber, ShiyunPalette.red]
    case "guangya": return [ShiyunPalette.sky, ShiyunPalette.mint]
    case "pikpak": return [ShiyunPalette.violet, ShiyunPalette.pink]
    case "lanzou", "ilanzou": return [ShiyunPalette.blue, ShiyunPalette.sky]
    case "feijipan": return [ShiyunPalette.mint, ShiyunPalette.sky]
    default: return [ShiyunPalette.blue, ShiyunPalette.violet]
    }
}
