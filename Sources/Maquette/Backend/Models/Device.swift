import CoreGraphics

/// A physical device that a view can be rendered on.
///
/// A `Device` carries two sets of measurements: the screen as iOS sees it (points,
/// scale, safe area) and the body as the 3D scene sees it (metres).
public struct Device: Hashable, Codable, Sendable {

    /// A human-readable name, such as "iPhone 17 Pro".
    public var name: String

    /// The platform that the device runs. A view only looks right when it is
    /// rendered on this platform.
    public var platform: Platform

    /// The size of the screen in points, in portrait.
    public var screenSize: CGSize

    /// The number of pixels per point.
    public var scale: CGFloat

    /// The corner radius of the display, in points.
    public var screenCornerRadius: CGFloat

    /// The safe area of the screen in portrait, in points.
    public var safeAreaInsets: SafeAreaInsets

    /// The outer size of the body in metres: width, height and depth.
    public var bodySize: BodySize

    /// The width of the bezel between the side of the body and the display, in metres.
    /// The display keeps the aspect ratio of ``screenSize`` and is centred on the body.
    public var bezelWidth: Double

    public init(
        name: String,
        platform: Platform,
        screenSize: CGSize,
        scale: CGFloat,
        screenCornerRadius: CGFloat,
        safeAreaInsets: SafeAreaInsets,
        bodySize: BodySize,
        bezelWidth: Double
    ) {
        self.name = name
        self.platform = platform
        self.screenSize = screenSize
        self.scale = scale
        self.screenCornerRadius = screenCornerRadius
        self.safeAreaInsets = safeAreaInsets
        self.bodySize = bodySize
        self.bezelWidth = bezelWidth
    }

    /// The size of the screen in pixels, in portrait.
    public var pixelSize: CGSize {
        CGSize(width: screenSize.width * scale, height: screenSize.height * scale)
    }

    /// The physical size of the display in metres, in portrait.
    public var physicalScreenSize: (width: Double, height: Double) {
        let width = bodySize.width - 2 * bezelWidth
        return (width, width * Double(screenSize.height / screenSize.width))
    }
}

extension Device {

    /// The platform that a device runs.
    public enum Platform: String, Hashable, Codable, Sendable {
        case iOS
        case macOS

        /// The platform that this code is running on, or `nil` on any other platform.
        public static var current: Platform? {
            #if os(iOS)
            .iOS
            #elseif os(macOS)
            .macOS
            #else
            nil
            #endif
        }
    }

    /// The safe area of a screen, in points.
    public struct SafeAreaInsets: Hashable, Codable, Sendable {
        public var top: CGFloat
        public var leading: CGFloat
        public var bottom: CGFloat
        public var trailing: CGFloat

        public init(top: CGFloat = 0, leading: CGFloat = 0, bottom: CGFloat = 0, trailing: CGFloat = 0) {
            self.top = top
            self.leading = leading
            self.bottom = bottom
            self.trailing = trailing
        }
    }

    /// The outer size of a device body, in metres.
    public struct BodySize: Hashable, Codable, Sendable {
        public var width: Double
        public var height: Double
        public var depth: Double

        public init(width: Double, height: Double, depth: Double) {
            self.width = width
            self.height = height
            self.depth = depth
        }
    }
}

extension Device {

    /// iPhone 17 Pro.
    ///
    /// The screen is 402 × 874 points at 3x (1206 × 2622 pixels). The body
    /// measurements, bezel, corner radius and safe area are approximations for the
    /// proof of concept and still have to be checked against a real device.
    public static let iPhone17Pro = Device(
        name: "iPhone 17 Pro",
        platform: .iOS,
        screenSize: CGSize(width: 402, height: 874),
        scale: 3,
        screenCornerRadius: 62,
        safeAreaInsets: SafeAreaInsets(top: 62, bottom: 34),
        bodySize: BodySize(width: 0.0719, height: 0.1500, depth: 0.00875),
        bezelWidth: 0.0025
    )
}
