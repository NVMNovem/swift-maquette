import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// Renders a SwiftUI view with the platform's own UI framework, at the exact size of
/// a device screen.
///
/// On iOS the view is hosted in a `UIHostingController` inside its own window and
/// captured with `drawHierarchy(in:afterScreenUpdates:)`. On macOS it is hosted in an
/// `NSHostingView` and captured with `cacheDisplay(in:to:)`. `ImageRenderer` is
/// deliberately not used: it doesn't correctly draw the views that SwiftUI builds on
/// UIKit or AppKit internally, such as `List` and `NavigationStack`.
///
/// The frame looks like the platform that rendered it. Capture iOS screens in iOS and
/// Mac screens on macOS.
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
}

#if canImport(UIKit)
extension SwiftUIScreenSource {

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
#elseif canImport(AppKit)
extension SwiftUIScreenSource {

    public func makeFrame(for device: Device) async throws -> CGImage {
        let bounds = CGRect(origin: .zero, size: device.screenSize)

        let host = NSHostingView(rootView: content)
        host.frame = bounds
        switch colorScheme {
        case .light: host.appearance = NSAppearance(named: .aqua)
        case .dark: host.appearance = NSAppearance(named: .darkAqua)
        default: break
        }
        let insets = device.safeAreaInsets
        let isRightToLeft = host.userInterfaceLayoutDirection == .rightToLeft
        host.additionalSafeAreaInsets = NSEdgeInsets(
            top: insets.top,
            left: isRightToLeft ? insets.trailing : insets.leading,
            bottom: insets.bottom,
            right: isRightToLeft ? insets.leading : insets.trailing
        )

        // A view only gets its appearance and draws its AppKit-backed children once
        // it is in a window. The window is never ordered on screen.
        let window = NSWindow(contentRect: bounds, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = host
        defer { window.contentView = nil }
        host.layoutSubtreeIfNeeded()

        // Give SwiftUI one turn of the run loop to commit its first render.
        try await Task.sleep(for: .milliseconds(50))

        // A bitmap with the pixel size of the device and the point size of the view,
        // so that the capture has the scale of the device and not of this Mac's display.
        let pixels = device.pixelSize
        guard let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int(pixels.width),
            pixelsHigh: Int(pixels.height),
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else {
            throw ScreenSourceError.captureFailed
        }
        bitmap.size = bounds.size
        host.cacheDisplay(in: bounds, to: bitmap)

        guard let frame = bitmap.cgImage else {
            throw ScreenSourceError.captureFailed
        }
        return frame
    }
}
#endif
