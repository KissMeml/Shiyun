import SwiftUI
import UIKit

/// 拾云 iOS 配色与基础视觉组件。iOS 26 的玻璃、按钮、导航全部使用系统原生组件，
/// 这里只保留品牌色与少量列表用的小部件。
enum ShiyunPalette {
    static let blue = Color(red: 0.25, green: 0.50, blue: 1.0)
    static let sky = Color(red: 0.31, green: 0.75, blue: 0.99)
    static let mint = Color(red: 0.17, green: 0.78, blue: 0.66)
    static let violet = Color(red: 0.54, green: 0.40, blue: 0.97)
    static let pink = Color(red: 1.0, green: 0.43, blue: 0.62)
    static let amber = Color(red: 1.0, green: 0.64, blue: 0.25)
    static let green = Color(red: 0.16, green: 0.73, blue: 0.45)
    static let red = Color(red: 0.94, green: 0.27, blue: 0.34)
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
