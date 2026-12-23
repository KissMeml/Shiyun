import SwiftUI
import UIKit

/// 平台官方图标资源名（与 Android `PlatformLogos.kt` 的 `logo_*` 对齐）。
/// 没有官方素材的平台（阿里云盘、天翼、微云、沃盘、PikPak）返回 nil，界面回退通用图标。
func providerLogoAssetName(for platform: String) -> String? {
    switch platform.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
    case "quark": return "logo_quark"
    case "uc": return "logo_uc"
    case "xunlei": return "logo_xunlei"
    case "baidu": return "logo_baidu"
    case "c139": return "logo_c139"
    case "pan123", "123": return "logo_123pan"
    case "pan115", "115": return "logo_pan115"
    case "guangya": return "logo_guangya"
    case "ilanzou": return "logo_ilanzou"
    case "lanzou": return "logo_lanzou"
    case "feijipan": return "logo_feijipan"
    case "ctfile": return "logo_ctfile"
    case "github": return "logo_github"
    case "douyin": return "logo_douyin"
    case "xhs": return "logo_xhs"
    case "kuaishou": return "logo_kuaishou"
    case "weibo": return "logo_weibo"
    case "acfun": return "logo_acfun"
    case "bilibili": return "logo_bilibili"
    case "pixiv": return "logo_pixiv"
    default: return nil
    }
}

/// 平台图标：优先显示内置官方 Logo（按原图形状绘制，不裁圆、不加底色），否则回退彩色通用图标。
struct ProviderLogoTile: View {
    let platform: String
    let size: CGFloat
    var fallbackSystemName: String = "externaldrive.fill"

    var body: some View {
        if let assetName = providerLogoAssetName(for: platform), UIImage(named: assetName) != nil {
            Image(assetName)
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
                .accessibilityHidden(true)
        } else {
            IconTile(
                systemName: fallbackSystemName,
                colors: providerColors(for: platform),
                size: size
            )
        }
    }
}
