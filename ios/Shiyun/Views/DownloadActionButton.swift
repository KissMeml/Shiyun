import SwiftUI

/// 下载任务卡片底部统一操作按钮：图标 + 文字始终同时显示，等宽排布，不再把操作收进菜单。
struct DownloadActionButton: View {
    enum Style {
        case primary
        case normal
        case destructive
    }

    let title: String
    let systemImage: String
    var style: Style = .normal
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.system(size: 14, weight: .semibold))
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .foregroundColor(foreground)
            .frame(maxWidth: .infinity)
            .frame(height: 42)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(background)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .stroke(border, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }

    private var foreground: Color {
        switch style {
        case .primary: return .white
        case .normal: return .primary
        case .destructive: return ShiyunPalette.red
        }
    }

    private var background: Color {
        switch style {
        case .primary: return ShiyunPalette.blue
        case .normal: return Color.primary.opacity(0.06)
        case .destructive: return ShiyunPalette.red.opacity(0.12)
        }
    }

    private var border: Color {
        switch style {
        case .primary: return .clear
        case .normal: return Color.primary.opacity(0.10)
        case .destructive: return ShiyunPalette.red.opacity(0.22)
        }
    }
}
