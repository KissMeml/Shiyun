import SwiftUI
import UIKit

/// Presents `UIActivityViewController` from SwiftUI on iOS 15+ (replacement for `ShareLink`).
struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

extension View {
    /// `scrollContentBackground(.hidden)` only exists on iOS 16+; use it there and
    /// keep the system default on iOS 15.
    @ViewBuilder
    func hideScrollContentBackground() -> some View {
        if #available(iOS 16.0, *) {
            self.scrollContentBackground(.hidden)
        } else {
            self
        }
    }
}
