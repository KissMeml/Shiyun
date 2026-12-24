import SwiftUI

/// iPad（及跨版本）通用液态玻璃辅助：iOS 26+ 使用系统 Liquid Glass，旧系统回退为材质卡片与描边按钮。
extension View {
    @ViewBuilder
    func padButtonStyle(prominent: Bool = false) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            if prominent {
                self.buttonStyle(.glassProminent)
            } else {
                self.buttonStyle(.glass)
            }
        } else if prominent {
            self.buttonStyle(.borderedProminent)
        } else {
            self.buttonStyle(.bordered)
        }
        #else
        if prominent {
            self.buttonStyle(.borderedProminent)
        } else {
            self.buttonStyle(.bordered)
        }
        #endif
    }

    @ViewBuilder
    func padGlassSurface(_ radius: CGFloat = 16) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
        } else {
            self
                .background(
                    .ultraThinMaterial,
                    in: RoundedRectangle(cornerRadius: radius, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .stroke(Color.primary.opacity(0.07), lineWidth: 1)
                )
        }
        #else
        self
            .background(
                .ultraThinMaterial,
                in: RoundedRectangle(cornerRadius: radius, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(Color.primary.opacity(0.07), lineWidth: 1)
            )
        #endif
    }

    /// 让列表透出 iPad 根视图的渐变玻璃背景。
    func padTransparentList() -> some View {
        self
            .hideScrollContentBackground()
            .background(Color.clear)
    }
}

/// iPad 全页统一背景：左右两栏共用同一张浅色渐变底，避免一侧材质一侧纯白的割裂感。
struct PadBackdrop: View {
    var body: some View {
        ZStack {
            Color(UIColor.systemGroupedBackground)
            LinearGradient(
                colors: [
                    ShiyunPalette.blue.opacity(0.16),
                    ShiyunPalette.mint.opacity(0.10),
                    Color.clear,
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        .ignoresSafeArea()
    }
}
