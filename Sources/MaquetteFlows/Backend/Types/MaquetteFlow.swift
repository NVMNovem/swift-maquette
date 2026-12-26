import Foundation
import ImageIO
import Maquette
import XCTest

/// Records a scripted flow from a UI test: the screen of the running app, captured
/// between the taps and swipes of the test.
///
/// ```swift
/// @MainActor func testLogin() throws {
///     let app = XCUIApplication()
///     let flow = try MaquetteFlow("Login", device: .iPhone17Pro)
///     flow.launch(app)
///
///     try flow.capture("Start")
///     app.buttons["Log in"].tap()
///     try flow.record(for: .seconds(1))
///     app.swipeUp()
///     try flow.capture("Scrolled")
///
///     try flow.finish()
/// }
/// ```
///
/// The frames are screenshots of the simulator or device that the test runs on, so
/// run the test on the device that the flow is for. They land in the same export
/// folder as the frames of `MaquetteExporter`, and ``finish()`` adds the flow to its
/// `manifest.json` as a frame sequence.
///
/// A screenshot takes about a tenth of a second, so ``record(for:)`` gives around ten
/// frames per second and not a smooth video. An action such as `tap()` only returns
/// once the app is idle again, so the transition that it starts is over by then:
/// a flow shows the screens between the steps, not the transitions.
@MainActor
public final class MaquetteFlow {

    /// The name of the flow. The exported files are grouped by this name.
    public let name: String

    /// The device that the test runs on.
    public let device: Device

    /// The variant that the app is shown in. ``launch(_:)`` applies it.
    public let variant: MaquetteVariant

    /// The folder that the flow is exported to.
    public let directory: URL

    private let screen: any XCUIScreenshotProviding
    private let clock = ContinuousClock()
    private var start: ContinuousClock.Instant?
    private var frames: [MaquetteManifest.TimedFrame] = []
    private var pixelSize: (width: Int, height: Int)?

    /// - Parameters:
    ///   - name: The name of the flow.
    ///   - device: The device that the test runs on. A screenshot of another size is
    ///     refused.
    ///   - variant: The variant to show the app in.
    ///   - screen: What to take the screenshots of. The default is the main screen,
    ///     which is the whole screen of an iOS device. On macOS pass a window of the
    ///     app, such as `app.windows.firstMatch`.
    ///   - directory: The folder to export to, or `nil` for
    ///     `MaquetteExporter.defaultDirectory`.
    public init(
        _ name: String,
        device: Device,
        variant: MaquetteVariant = MaquetteVariant(),
        screen: (any XCUIScreenshotProviding)? = nil,
        directory: URL? = nil
    ) throws {
        self.name = name
        self.device = device
        self.variant = variant
        self.screen = screen ?? XCUIScreen.main
        self.directory = directory ?? MaquetteExporter.defaultDirectory

        // Frames of an earlier recording of this flow would otherwise stay behind.
        let folder = self.directory.appending(path: sequencePath, directoryHint: .isDirectory)
        if FileManager.default.fileExists(atPath: folder.path(percentEncoded: false)) {
            try FileManager.default.removeItem(at: folder)
        }
    }

    /// Launches the app in the variant of the flow: its appearance, Dynamic Type size
    /// and locale.
    ///
    /// The appearance is a setting of the device and stays after the test. The
    /// language only changes when the app is localized in it.
    public func launch(_ app: XCUIApplication) {
        app.launchArguments += variant.launchArguments
        #if os(iOS)
        XCUIDevice.shared.appearance = variant.colorScheme == .dark ? .dark : .light
        #endif
        app.launch()
    }

    /// Captures the screen as the next frame of the flow.
    ///
    /// - Parameter label: The name of the step that the frame shows, such as
    ///   "Logged in".
    public func capture(_ label: String? = nil) throws {
        let now = clock.now
        let start = start ?? now
        self.start = start

        let data = screen.screenshot().pngRepresentation
        let size = try Self.pixelSize(of: data)
        let expected = device.pixelSize
        guard size.width == Int(expected.width), size.height == Int(expected.height) else {
            throw MaquetteFlowError.deviceMismatch(
                expected: expected,
                actual: CGSize(width: size.width, height: size.height)
            )
        }
        pixelSize = size

        var file = String(format: "%04d", frames.count + 1)
        if let label {
            file += "-" + MaquetteExporter.fileName(for: label)
        }
        let path = "\(sequencePath)/\(file).png"
        let url = directory.appending(path: path, directoryHint: .notDirectory)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: .atomic)

        let elapsed = now - start
        frames.append(MaquetteManifest.TimedFrame(path: path, time: elapsed / .seconds(1), label: label))
    }

    /// Captures the screen again and again for a while, as fast as screenshots can be
    /// taken. Use it for something that keeps moving by itself, such as a loading
    /// animation. A transition that a tap starts is over before `tap()` returns.
    public func record(for duration: Duration) throws {
        let end = clock.now + duration
        repeat {
            try capture()
        } while clock.now < end
    }

    /// Adds the flow to the manifest in the export folder. Call it once, at the end
    /// of the test.
    ///
    /// - Returns: The sequence that was added to the manifest.
    @discardableResult
    public func finish() throws -> MaquetteManifest.FrameSequence {
        guard let pixelSize, !frames.isEmpty else {
            throw MaquetteFlowError.empty
        }
        let sequence = MaquetteManifest.FrameSequence(
            name: name,
            kind: .flow,
            device: device,
            colorScheme: variant.colorSchemeName,
            dynamicTypeSize: variant.dynamicTypeSizeName,
            locale: variant.localeIdentifier,
            width: pixelSize.width,
            height: pixelSize.height,
            framesPerSecond: nil,
            frames: frames
        )
        var manifest = try MaquetteManifest.read(from: directory) ?? MaquetteManifest(frames: [])
        manifest.replace(sequence)
        try manifest.write(to: directory)
        return sequence
    }
}

extension MaquetteFlow {

    /// The folder of the frames, relative to the export folder.
    private var sequencePath: String {
        MaquetteExporter.sequencePath(name: name, kind: .flow, device: device, variant: variant)
    }

    private static func pixelSize(of png: Data) throws -> (width: Int, height: Int) {
        guard let source = CGImageSourceCreateWithData(png as CFData, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int,
              let height = properties[kCGImagePropertyPixelHeight] as? Int
        else {
            throw MaquetteFlowError.screenshotUnreadable
        }
        return (width, height)
    }
}
