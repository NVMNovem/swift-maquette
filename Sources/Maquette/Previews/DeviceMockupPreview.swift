#if DEBUG && canImport(UIKit)
import SwiftUI

/// A static screen with UIKit-backed views (`NavigationStack`, `List`), to check that
/// the capture draws them correctly.
private struct SampleScreen: View {
    var body: some View {
        NavigationStack {
            List {
                Section("Account") {
                    Label("Profile", systemImage: "person.crop.circle")
                    Label("Notifications", systemImage: "bell")
                    Label("Privacy", systemImage: "hand.raised")
                }
                Section("About") {
                    LabeledContent("Version", value: "1.0")
                }
            }
            .navigationTitle("Settings")
        }
    }
}

#Preview("iPhone 17 Pro") {
    DeviceMockup(.iPhone17Pro) {
        SampleScreen()
    }
}

#Preview("iPhone 17 Pro, dark") {
    DeviceMockup(.iPhone17Pro) {
        SampleScreen()
    }
    .preferredColorScheme(.dark)
}

#Preview("Flat capture") {
    // The same screen without the 3D model, to compare against.
    SampleScreen()
}
#endif
