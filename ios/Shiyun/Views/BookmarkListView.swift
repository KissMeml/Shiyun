import SwiftUI

/// 收藏链接列表：点击回填并重新解析，左滑删除。
/// 现代（iOS 26+）与经典 UI 共用；这里只使用 iOS 15 起可用的 SwiftUI API。
struct BookmarkListView: View {
    @ObservedObject var store: BookmarkStore
    let onSelect: (SavedBookmark) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            Group {
                if store.items.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "bookmark")
                            .font(.system(size: 40))
                            .foregroundColor(.secondary)
                        Text(L10n.t("还没有收藏的链接", "No saved links yet"))
                            .font(.headline)
                        Text(L10n.t(
                            "在解析页点书签按钮，即可收藏当前链接和提取码。",
                            "Tap the bookmark button on the Resolve page to save the current link and code."
                        ))
                        .font(.footnote)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 28)
                    }
                } else {
                    List {
                        ForEach(store.items) { bookmark in
                            Button {
                                onSelect(bookmark)
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(spacing: 6) {
                                        Text(bookmark.title.isEmpty ? bookmark.text : bookmark.title)
                                            .font(.subheadline.weight(.semibold))
                                            .lineLimit(1)
                                        if !bookmark.platform.isEmpty {
                                            Text(Providers.name(for: bookmark.platform))
                                                .font(.caption2)
                                                .foregroundColor(.secondary)
                                        }
                                    }
                                    Text(bookmark.text)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                        .lineLimit(2)
                                    if !bookmark.password.isEmpty {
                                        Text(L10n.t("提取码：\(bookmark.password)", "Code: \(bookmark.password)"))
                                            .font(.caption2)
                                            .foregroundColor(.secondary)
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                        .onDelete { indexSet in
                            let ids = indexSet.map { store.items[$0].id }
                            ids.forEach { store.remove(id: $0) }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle(L10n.t("收藏的链接", "Saved Links"))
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
}
