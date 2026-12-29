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
/// The hosted view reads `true` from the `isMaquette` environment value.
///
/// The frame looks like the platform that rendered it. Capture iOS screens in iOS and
/// Mac screens on macOS.
///
/// An animation is recorded in slow motion, because a capture takes longer than a
/// frame lasts. See ``makeFrames(for:animation:receive:)`` for what that covers.
@MainActor
public struct SwiftUIScreenSource<Content: View>: ScreenSource {

    private let content: Content
    private let colorScheme: ColorScheme?
    private let readiness: MaquetteReadiness
    private let delay: Duration
    private let readinessTimeout: Duration

    /// - Parameters:
    ///   - colorScheme: The appearance to render in, or `nil` to follow the system.
    ///   - readiness: When the view shows what has to be captured.
    ///   - delay: How long to wait before the capture, counted from when the view has
    ///     appeared and is ready.
    ///   - content: The view to show on the device screen.
    public init(
        colorScheme: ColorScheme? = nil,
        ready readiness: MaquetteReadiness = .immediately,
        delay: Duration = .zero,
        @ViewBuilder content: () -> Content
    ) {
        self.init(
            colorScheme: colorScheme,
            ready: readiness,
            delay: delay,
            readinessTimeout: Self.defaultReadinessTimeout,
            content: content
        )
    }

    /// - Parameter readinessTimeout: How long a view may take to become ready.
    init(
        colorScheme: ColorScheme?,
        ready readiness: MaquetteReadiness = .immediately,
        delay: Duration,
        readinessTimeout: Duration,
        @ViewBuilder content: () -> Content
    ) {
        self.content = content()
        self.colorScheme = colorScheme
        self.readiness = readiness
        self.delay = max(.zero, delay)
        self.readinessTimeout = readinessTimeout
    }
}

extension SwiftUIScreenSource {

    public func makeFrame(for device: Device) async throws -> CGImage {
        let readinessManager = ReadinessManager()
        let session = try CaptureSession(
            content: content
                .modifier(ReadinessEnvironmentModifier(readinessManager: readinessManager))
                .environment(\.isMaquette, true),
            device: device,
            colorScheme: colorScheme
        )
        defer { session.close() }

        // Give SwiftUI one turn of the run loop to commit its first render.
        try await Task.sleep(for: Self.settleTime)
        try await waitForContent(readinessManager, in: session)
        return try session.capture(afterScreenUpdates: true)
    }

    /// Records the view from the moment it appears, or from the moment it is ready
    /// and the delay has passed.
    ///
    /// The animations of the view run slower by ``MaquetteAnimation/slowdown`` and
    /// the frames are captured that much further apart, so the sequence plays at the
    /// normal speed. This only slows down what SwiftUI animates through
    /// `withAnimation`. A navigation transition, an implicit `.animation(_:value:)`,
    /// a `TimelineView`, a timer and `Task.sleep` keep their own pace: record those
    /// with a slowdown of 1.
    ///
    /// When a capture comes too late for its frame, the recording starts again with a
    /// new view: twice as slow when the slowdown was left to Maquette, and at the same
    /// pace when it was asked for.
    public func makeFrames(
        for device: Device,
        animation: MaquetteAnimation,
        receive: @MainActor (CGImage, Int) async throws -> Void
    ) async throws {
        var slowdown = animation.initialSlowdown
        for attempt in 1...Self.recordingAttempts {
            if try await record(animation, on: device, slowdown: slowdown, receive: receive) {
                return
            }
            // A slowdown that was asked for is part of how the recording looks.
            if animation.slowdown == nil, attempt < Self.recordingAttempts {
                slowdown *= 2
            }
        }
        throw ScreenSourceError.recordingTooSlow(slowdown: slowdown)
    }

    /// Records the animation once.
    ///
    /// - Returns: Whether every frame was captured in time.
    private func record(
        _ animation: MaquetteAnimation,
        on device: Device,
        slowdown: Double,
        receive: @MainActor (CGImage, Int) async throws -> Void
    ) async throws -> Bool {
        let clock = ContinuousClock()
        let interval = animation.frameInterval * slowdown

        let readinessManager = ReadinessManager()
        let session = try CaptureSession(
            content: content
                .transaction { transaction in
                    transaction.animation = transaction.animation?.speed(1 / slowdown)
                }
                .modifier(ReadinessEnvironmentModifier(readinessManager: readinessManager))
                .environment(\.isMaquette, true),
            device: device,
            colorScheme: colorScheme
        )
        defer { session.close() }
        try await Task.sleep(for: Self.settleTime)
        try await waitForContent(readinessManager, in: session)

        // The frames are timed from here and not from before the view was hosted:
        // setting up the window takes longer than a frame, and that time would put
        // every frame behind, so that the last one misses the end of the animation.
        // The animation is already on its way for the settle time, which is about
        // how far a capture lags behind the screen.
        let start = clock.now
        for index in 0..<animation.frameCount {
            let due = start + interval * index
            // The first frame is always a little late: it waits for pending updates.
            if index > 0, clock.now > due + interval / 2 {
                return false
            }
            try await clock.sleep(until: due)
            // Only the first capture waits for pending updates: waiting disturbs an
            // animation that is running, and the capture shows it on its way anyway.
            try await receive(try session.capture(afterScreenUpdates: index == 0), index)
        }
        return true
    }

    /// Waits until the hosted view shows what has to be captured: until every
    /// `maquetteReady(_:)` in it says so and the readiness is met, and then for the
    /// delay.
    private func waitForContent(_ readinessManager: ReadinessManager, in session: CaptureSession) async throws {
        let deadline = ContinuousClock.now + readinessTimeout
        let timeout = readinessTimeout
        var didWait = false

        func waitForViews() async throws {
            guard !readinessManager.isReady else { return }
            try await readinessManager.wait(until: deadline, timeout: timeout) { readinessManager.isReady }
            didWait = true
        }

        try await waitForViews()
        for step in readiness.steps {
            switch step {
            case .condition(let condition):
                try await readinessManager.wait(until: deadline, timeout: timeout) {
                    readinessManager.environment.map(condition) ?? false
                }
                didWait = true
            case .work(let work):
                try await finish(work, before: deadline)
                didWait = true
            case .settled(let duration):
                try await waitUntilSettled(session, for: duration, until: deadline)
            }
            // What a step waited for can bring in a view that isn't ready yet.
            try await waitForViews()
        }

        if didWait {
            // One more turn of the run loop, to render what the view just loaded.
            try await Task.sleep(for: Self.settleTime)
        }
        if delay > .zero {
            try await Task.sleep(for: delay)
        }
    }

    /// Runs the work of a readiness, and cancels it when the deadline passes first.
    private func finish(
        _ work: @escaping @MainActor () async throws -> Void,
        before deadline: ContinuousClock.Instant
    ) async throws {
        let timeout = readinessTimeout
        try await withThrowingTaskGroup(of: Void.self) { group in
            group.addTask {
                try await work()
            }
            group.addTask {
                try await ContinuousClock().sleep(until: deadline)
                throw ScreenSourceError.notReady(timeout: timeout)
            }
            defer { group.cancelAll() }
            // Whichever ends first decides: the work, or the deadline with its error.
            try await group.next()
        }
    }

    /// Captures the hosted view until it stayed the same for a duration.
    private func waitUntilSettled(
        _ session: CaptureSession,
        for duration: Duration,
        until deadline: ContinuousClock.Instant
    ) async throws {
        let clock = ContinuousClock()
        var lastPixels = try session.capture(afterScreenUpdates: true).dataProvider?.data as Data?
        var unchangedSince = clock.now
        while clock.now - unchangedSince < duration {
            guard clock.now < deadline else {
                throw ScreenSourceError.notReady(timeout: readinessTimeout)
            }
            try await clock.sleep(for: min(Self.settlePollInterval, duration))
            // Without waiting for pending updates: that would disturb what is moving.
            let pixels = try session.capture(afterScreenUpdates: false).dataProvider?.data as Data?
            if pixels != lastPixels {
                lastPixels = pixels
                unchangedSince = clock.now
            }
        }
    }

    private static var settlePollInterval: Duration { .milliseconds(100) }

    private static var settleTime: Duration { .milliseconds(50) }

    private static var defaultReadinessTimeout: Duration { .seconds(30) }

    private static var recordingAttempts: Int { 3 }
}

#if canImport(UIKit)
/// A view that is hosted in its own window for as long as frames of it are captured.
@MainActor
private final class CaptureSession {

    private let window: UIWindow
    private let host: UIViewController
    private let bounds: CGRect
    private let format: UIGraphicsImageRendererFormat

    init(content: some View, device: Device, colorScheme: ColorScheme?) throws {
        bounds = CGRect(origin: .zero, size: device.screenSize)

        let host = UIHostingController(rootView: content)
        host.view.backgroundColor = .systemBackground
        self.host = host

        window = Self.makeWindow()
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

        format = UIGraphicsImageRendererFormat()
        format.scale = device.scale
        format.opaque = true
        format.preferredRange = .standard
    }

    func capture(afterScreenUpdates: Bool) throws -> CGImage {
        var didDraw = false
        let image = UIGraphicsImageRenderer(size: bounds.size, format: format).image { _ in
            didDraw = host.view.drawHierarchy(in: bounds, afterScreenUpdates: afterScreenUpdates)
        }
        guard didDraw, let frame = image.cgImage else {
            throw ScreenSourceError.captureFailed
        }
        return frame
    }

    func close() {
        window.isHidden = true
        window.rootViewController = nil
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
/// A view that is hosted in its own window for as long as frames of it are captured.
@MainActor
private final class CaptureSession {

    private let window: NSWindow
    private let host: NSView
    private let bounds: CGRect
    private let pixelSize: CGSize

    init(content: some View, device: Device, colorScheme: ColorScheme?) throws {
        bounds = CGRect(origin: .zero, size: device.screenSize)
        pixelSize = device.pixelSize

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
        self.host = host

        // A view only gets its appearance and draws its AppKit-backed children once
        // it is in a window. The window is never ordered on screen.
        window = NSWindow(contentRect: bounds, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = host
        host.layoutSubtreeIfNeeded()
    }

    /// - Parameter afterScreenUpdates: Not used on macOS, where a capture always
    ///   draws the view as it is now.
    func capture(afterScreenUpdates: Bool) throws -> CGImage {
        // A bitmap with the pixel size of the device and the point size of the view,
        // so that the capture has the scale of the device and not of this Mac's display.
        guard let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int(pixelSize.width),
            pixelsHigh: Int(pixelSize.height),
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

    func close() {
        window.contentView = nil
    }
}
#endif
