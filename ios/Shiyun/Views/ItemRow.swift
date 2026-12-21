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

    private var tileColors: [Color] {
        if item.isFolder { return [ShiyunPalette.amber, Color(red: 1.0, green: 0.79, blue: 0.30)] }
        if item.isHls == true { return [ShiyunPalette.pink, ShiyunPalette.violet] }
        let ext = URL(fileURLWithPath: item.safeName).pathExtension.lowercased()
        if ["mp4", "mkv", "mov", "avi", "webm", "m4v", "ts", "flv"].contains(ext) {
            return [ShiyunPalette.violet, ShiyunPalette.pink]
        }
        if ["mp3", "flac", "wav", "m4a", "aac", "ogg"].contains(ext) {
            return [ShiyunPalette.pink, ShiyunPalette.amber]
        }
        if ["zip", "rar", "7z", "tar", "gz", "xz", "apk", "ipa", "exe", "dmg", "msi"].contains(ext) {
            return [ShiyunPalette.mint, ShiyunPalette.sky]
        }
        return [ShiyunPalette.blue, ShiyunPalette.sky]
    }

    var body: some View {
        HStack(spacing: 12) {
            IconTile(systemName: icon, colors: tileColors, size: 42)
            VStack(alignment: .leading, spacing: 4) {
                Text(item.safeName)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(.primary)
                    .lineLimit(2)
                HStack(spacing: 7) {
                    if !item.provider.isEmpty {
                        Text(Providers.name(for: item.provider))
                    }
                    if item.byteSize > 0 {
                        if !item.provider.isEmpty { Text("·") }
                        Text(formatBytes(item.byteSize))
                    }
                    if let quality = item.quality, !quality.isEmpty {
                        if !item.provider.isEmpty || item.byteSize > 0 { Text("·") }
                        Text(quality)
                    }
                }
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(1)
            }
            Spacer(minLength: 8)
            if !item.isFolder {
                Button(action: onDownload) {
                    Group {
                        if isPreparing {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Image(systemName: "arrow.down")
                                .font(.system(size: 14, weight: .bold))
                        }
                    }
                    .foregroundColor(.white)
                    .frame(width: 38, height: 38)
                    .background(ShiyunPalette.primaryGradient)
                    .clipShape(Circle())
                    .shadow(color: ShiyunPalette.blue.opacity(0.26), radius: 7, x: 0, y: 3)
                }
                .buttonStyle(.plain)
                .disabled(isPreparing)
                .accessibilityLabel(L10n.t("下载", "Download"))
            }
        }
        .padding(.vertical, 9)
        .padding(.horizontal, 4)
    }
}
