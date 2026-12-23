import SwiftUI
import AVKit
import UIKit

/// 下载完成后在应用内预览：视频用 AVPlayer，图片用原生 Image，其他类型回退 QuickLook。
enum MediaPreviewKind {
    case video
    case image
    case other

    static func kind(for url: URL) -> MediaPreviewKind {
        switch url.pathExtension.lowercased() {
        case "mp4", "mov", "m4v", "3gp":
            return .video
        case "jpg", "jpeg", "png", "gif", "heic", "heif", "bmp", "tiff", "tif", "webp":
            return .image
        default:
            return .other
        }
    }
}

/// 统一入口：支持的类型走应用内预览，其余交给系统 QuickLook。
struct FilePreviewSheet: View {
    let url: URL

    var body: some View {
        switch MediaPreviewKind.kind(for: url) {
        case .video, .image:
            MediaPreviewView(url: url)
        case .other:
            QuickLookSheet(url: url)
        }
    }
}

struct MediaPreviewView: View {
    let url: URL
    @Environment(\.dismiss) private var dismiss

    private var kind: MediaPreviewKind {
        MediaPreviewKind.kind(for: url)
    }

    var body: some View {
        NavigationView {
            Group {
                switch kind {
                case .video:
                    VideoPlayerRepresentable(url: url)
                        .ignoresSafeArea(edges: .bottom)
                case .image:
                    if let image = UIImage(contentsOfFile: url.path) {
                        ScrollView([.horizontal, .vertical]) {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFit()
                        }
                    } else {
                        unavailable
                    }
                case .other:
                    unavailable
                }
            }
            .navigationTitle(url.lastPathComponent)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.t("关闭", "Close")) {
                        dismiss()
                    }
                }
            }
        }
        .navigationViewStyle(.stack)
    }

    private var unavailable: some View {
        VStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 36))
                .foregroundColor(.secondary)
            Text(L10n.t(
                "无法在应用内预览该文件，已尝试用系统预览打开。",
                "This file cannot be previewed in-app; try the system preview."
            ))
            .font(.footnote)
            .foregroundColor(.secondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 24)
        }
    }
}

private struct VideoPlayerRepresentable: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        let player = AVPlayer(url: url)
        controller.player = player
        controller.showsPlaybackControls = true
        player.play()
        return controller
    }

    func updateUIViewController(_ uiViewController: AVPlayerViewController, context: Context) {}
}
