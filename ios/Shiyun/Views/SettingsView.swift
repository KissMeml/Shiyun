#if compiler(>=6.2)

import SwiftUI

@available(iOS 26.0, *)
struct SettingsView: View {
    var body: some View {
        NavigationStack {
            SettingsFormContent()
        }
    }
}

#endif
