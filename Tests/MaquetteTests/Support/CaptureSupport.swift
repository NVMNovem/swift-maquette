import CoreGraphics
#if canImport(UIKit)
import UIKit
#endif
@testable import Maquette

/// Whether the test process can capture a view.
///
/// On iOS `drawHierarchy` needs the render server, which only serves views in a
/// window scene. A package test bundle runs in the bare `xctest` process without
/// one, so the capture only works when the tests are hosted in an app. On macOS the
/// capture draws in-process and needs no host app.
///
/// The getter goes to the main actor itself. As a `@MainActor` property it was read
/// on a background thread by the condition of a `@Test` in a `@MainActor` suite,
/// which crashed the hosted test run as soon as there was a scene to look at.
var canCapture: Bool {
    get async {
        #if canImport(UIKit)
        await MainActor.run {
            UIApplication.shared.connectedScenes.contains { $0 is UIWindowScene }
        }
        #else
        true
        #endif
    }
}

extension Device {

    /// A small device of the platform that the tests run on, so that a capture is
    /// allowed everywhere.
    static var currentPlatformSample: Device {
        Device(
            name: "Sample Device",
            platform: Platform.current ?? .iOS,
            screenSize: CGSize(width: 200, height: 300),
            scale: 2,
            screenCornerRadius: 0,
            safeAreaInsets: SafeAreaInsets(),
            bodySize: BodySize(width: 0.07, height: 0.10, depth: 0.008),
            bezelWidth: 0.002
        )
    }

    /// The same device on the platform that the tests don't run on.
    static var otherPlatformSample: Device {
        var device = currentPlatformSample
        device.platform = device.platform == .iOS ? .macOS : .iOS
        return device
    }
}
