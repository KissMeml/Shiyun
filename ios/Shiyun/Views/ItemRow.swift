import SwiftUI

func formatBytes(_ bytes: Int64, signed: Bool = false) -> String {
    let value = ByteCountFormatter.string(fromByteCount: max(0, bytes), countStyle: .file)
    return signed && bytes < 0 ? "-" : value
}

struct ItemRow: View {
    let item: ResolvedItem
    let isPreparing: Bool
    let onDownload: () -> Void

    private var icon: String {
        if item.isFolder { return "folder.fill" }
        if item.isHls == true { return "play.rectangle.fill" }
        let ext = URL(fileURLWithPath: item.safeName).pathExtension.lowercased()
        if ["mp4", "mkv", "mov", "avi", "webm", "m4v", "ts", "flv"].contains(ext) { return "film.fill" }
        if ["mp3", "flac", "wav", "m4a", "aac", "ogg"].contains(ext) { return "music.note.fill" }
        if ["jpg", "jpeg", "png", "gif", "webp", "heic", "bmp"].contains(ext) { return "photo.fill" }
        if ["zip", "rar", "7z", "tar", "gz", "xz"].contains(ext) { return "shippingbox.fill" }
        if ["apk", "ipa", "exe", "dmg", "msi"].contains(ext) { return "shippingbox.fill" }
        if ext == "pdf" { return "doc.richtext.fill" }
        if ["txt", "md", "json", "log", "xml", "csv"].contains(ext) { return "doc.text.fill" }
        return "doc.fill"
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(item.isFolder ? Color.orange : Color.accentColor)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 3) {
                Text(item.safeName)
                    .font(.subheadline)
                    .lineLimit(2)
                HStack(spacing: 8) {
                    if !item.provider.isEmpty {
                        Text(Providers.name(for: item.provider))
                    }
                    if item.byteSize > 0 {
                        Text(formatBytes(item.byteSize))
                    }
                    if let quality = item.quality, !quality.isEmpty {
                        Text(quality)
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            if !item.isFolder {
                Button(action: onDownload) {
                    if isPreparing {
                        ProgressView()
                    } else {
                        Image(systemName: "arrow.down.circle.fill")
                            .font(.title2)
                    }
                }
                .buttonStyle(.borderless)
                .disabled(isPreparing)
                .accessibilityLabel(L10n.t("下载", "Download"))
            }
        }
        .padding(.vertical, 2)
    }
}
