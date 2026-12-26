#if canImport(UIKit)
import SwiftUI
import UIKit

/// Renders a SwiftUI view in real UIKit, at the exact size of a device screen.
///
/// The view is hosted in a `UIHostingController` inside its own window and captured
/// with `drawHierarchy(in:afterScreenUpdates:)`. `ImageRenderer` is deliberately not
/// used: it doesn't draw UIKit-backed views such as `List` and `NavigationStack`
/// correctly.
@MainActor
public struct SwiftUIScreenSource<Content: View>: ScreenSource {

    private let content: Content
    private let colorScheme: ColorScheme?

    /// - Parameters:
    ///   - colorScheme: The appearance to render in, or `nil` to follow the system.
    ///   - content: The view to show on the device screen.
    public init(colorScheme: ColorScheme? = nil, @ViewBuilder content: () -> Content) {
        self.content = content()
        self.colorScheme = colorScheme
    }

    public func makeFrame(for device: Device) async throws -> CGImage {
        let bounds = CGRect(origin: .zero, size: device.screenSize)

        let host = UIHostingController(rootView: content)
        host.view.backgroundColor = .systemBackground

        let window = Self.makeWindow()
        // Behind the app's own windows, so that the capture window is never seen.
        window.windowLevel = UIWindow.Level(rawValue: UIWindow.Level.normal.rawValue - 1)
        window.frame = bounds
        switch colorScheme {
        case .light: window.overrideUserInterfaceStyle = .light
        case .dark: window.overrideUserInterfaceStyle = .dark
        default: break
        }
        window.rootViewController = host
        window.isHidden = false
        defer {
            window.isHidden = true
            window.rootViewController = nil
        }
        window.layoutIfNeeded()

        // The window inherits the safe area of the screen it happens to be on.
        // Correct it to the safe area of the device being rendered.
        let actual = host.view.safeAreaInsets
        let isRightToLeft = host.view.effectiveUserInterfaceLayoutDirection == .rightToLeft
        let wanted = device.safeAreaInsets
        host.additionalSafeAreaInsets = UIEdgeInsets(
            top: wanted.top - actual.top,
            left: (isRightToLeft ? wanted.trailing : wanted.leading) - actual.left,
            bottom: wanted.bottom - actual.bottom,
            right: (isRightToLeft ? wanted.leading : wanted.trailing) - actual.right
        )
        host.view.setNeedsLayout()
        window.layoutIfNeeded()

        // Give SwiftUI one turn of the run loop to commit its first render.
        try await Task.sleep(for: .milliseconds(50))

        let format = UIGraphicsImageRendererFormat()
        format.scale = device.scale
        format.opaque = true
        format.preferredRange = .standard

        var didDraw = false
        let image = UIGraphicsImageRenderer(size: bounds.size, format: format).image { _ in
            didDraw = host.view.drawHierarchy(in: bounds, afterScreenUpdates: true)
        }

        guard didDraw, let frame = image.cgImage else {
            throw ScreenSourceError.captureFailed
        }
        return frame
    }

    /// A window in the active scene. `drawHierarchy` only draws views that are in a
    /// window that belongs to a scene.
    private static func makeWindow() -> UIWindow {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
        if let scene {
            return UIWindow(windowScene: scene)
        }
        return UIWindow(frame: .zero)
    }
}
#endif
