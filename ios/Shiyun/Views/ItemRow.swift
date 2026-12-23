import SwiftUI

func formatBytes(_ bytes: Int64, signed: Bool = false) -> String {
    let value = ByteCountFormatter.string(fromByteCount: max(0, bytes), countStyle: .file)
    return signed && bytes < 0 ? "-" : value
}

func formatSpeed(_ bytesPerSecond: Double) -> String {
    guard bytesPerSecond.isFinite, bytesPerSecond > 0 else { return "0 B/s" }
    return "\(formatBytes(Int64(bytesPerSecond)))/s"
}

func formatETA(_ seconds: Double) -> String {
    guard seconds.isFinite, seconds > 0 else { return "" }
    let total = Int(seconds.rounded())
    if total < 60 { return L10n.t("\(total) 秒", "\(total)s") }
    let minutes = total / 60
    let secs = total % 60
    if minutes >= 60 {
        return L10n.t("\(minutes / 60) 小时 \(minutes % 60) 分", "\(minutes / 60)h \(minutes % 60)m")
    }
    return L10n.t("\(minutes) 分 \(secs) 秒", "\(minutes)m \(secs)s")
}

#if compiler(>=6.2)

@available(iOS 26.0, *)
struct ItemRow: View {
    let item: ResolvedItem
    let isPreparing: Bool
    let onDownload: () -> Void
    var onSave: (() -> Void)? = nil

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
                if let onSave {
                    Button(action: onSave) {
                        Image(systemName: "externaldrive.badge.plus")
                            .font(.system(size: 14, weight: .bold))
                            .frame(width: 38, height: 38)
                    }
                    .buttonStyle(.glass)
                    .disabled(isPreparing)
                    .accessibilityLabel(L10n.t("转存到网盘", "Save to Drive"))
                }
                Button(action: onDownload) {
                    Group {
                        if isPreparing {
                            ProgressView()
                        } else {
                            Image(systemName: "arrow.down")
                                .font(.system(size: 14, weight: .bold))
                        }
                    }
                    .frame(width: 38, height: 38)
                }
                .buttonStyle(.glass)
                .disabled(isPreparing)
                .accessibilityLabel(L10n.t("下载", "Download"))
            }
        }
        .padding(.vertical, 4)
    }
}

#endif
