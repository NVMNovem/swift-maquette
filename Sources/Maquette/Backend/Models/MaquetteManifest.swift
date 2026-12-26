import Foundation

/// The list of frames and frame sequences in an export folder, written as
/// `manifest.json`.
///
/// A tool that reads an export, such as Previews Builder, decodes this file and
/// doesn't have to take the file names apart.
///
/// Frame sequences were added without raising ``currentVersion``: a reader that only
/// knows ``frames`` still reads the file and simply doesn't see them.
public struct MaquetteManifest: Codable, Hashable, Sendable {

    /// The name of the manifest file in an export folder.
    public static let fileName = "manifest.json"

    /// The version of the format that this version of Maquette writes.
    public static let currentVersion = 1

    /// The version of the format of this manifest.
    public var version: Int

    /// The exported still frames, in the order they were rendered.
    public var frames: [Frame]

    /// The exported animations and flows: each a series of PNG files.
    public var sequences: [FrameSequence]

    public init(
        version: Int = MaquetteManifest.currentVersion,
        frames: [Frame],
        sequences: [FrameSequence] = []
    ) {
        self.version = version
        self.frames = frames
        self.sequences = sequences
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        version = try container.decode(Int.self, forKey: .version)
        frames = try container.decode([Frame].self, forKey: .frames)
        // Manifests written before frame sequences existed don't have the key.
        sequences = try container.decodeIfPresent([FrameSequence].self, forKey: .sequences) ?? []
    }
}

extension MaquetteManifest {

    /// One exported PNG file and what it shows.
    public struct Frame: Codable, Hashable, Sendable {

        /// The name of the maquette.
        public var name: String

        /// The device that the frame was rendered for.
        public var device: Device

        /// The appearance: `light` or `dark`.
        public var colorScheme: String

        /// The Dynamic Type size, such as `large` or `accessibility1`.
        public var dynamicTypeSize: String

        /// The identifier of the locale, such as `nl` or `en_US`.
        public var locale: String

        /// The width of the image in pixels.
        public var width: Int

        /// The height of the image in pixels.
        public var height: Int

        /// The path of the PNG file, relative to the manifest.
        public var path: String

        public init(
            name: String,
            device: Device,
            colorScheme: String,
            dynamicTypeSize: String,
            locale: String,
            width: Int,
            height: Int,
            path: String
        ) {
            self.name = name
            self.device = device
            self.colorScheme = colorScheme
            self.dynamicTypeSize = dynamicTypeSize
            self.locale = locale
            self.width = width
            self.height = height
            self.path = path
        }
    }
}

extension MaquetteManifest {

    /// A series of PNG files that together show a screen over time.
    public struct FrameSequence: Codable, Hashable, Sendable {

        /// The name of the maquette or of the flow.
        public var name: String

        /// What produced the sequence.
        public var kind: Kind

        /// The device that the frames were rendered for.
        public var device: Device

        /// The appearance: `light` or `dark`.
        public var colorScheme: String

        /// The Dynamic Type size, such as `large` or `accessibility1`.
        public var dynamicTypeSize: String

        /// The identifier of the locale, such as `nl` or `en_US`.
        public var locale: String

        /// The width of every image in pixels.
        public var width: Int

        /// The height of every image in pixels.
        public var height: Int

        /// The number of frames per second to play the sequence at, or `nil` when
        /// the frames are not evenly spaced. Use ``TimedFrame/time`` in that case.
        public var framesPerSecond: Double?

        /// The frames, in the order they are shown.
        public var frames: [TimedFrame]

        public init(
            name: String,
            kind: Kind,
            device: Device,
            colorScheme: String,
            dynamicTypeSize: String,
            locale: String,
            width: Int,
            height: Int,
            framesPerSecond: Double?,
            frames: [TimedFrame]
        ) {
            self.name = name
            self.kind = kind
            self.device = device
            self.colorScheme = colorScheme
            self.dynamicTypeSize = dynamicTypeSize
            self.locale = locale
            self.width = width
            self.height = height
            self.framesPerSecond = framesPerSecond
            self.frames = frames
        }

        /// Whether `other` shows the same thing: the same name, kind, device and
        /// variant. A new export of a sequence replaces the one it matches.
        public func matches(_ other: FrameSequence) -> Bool {
            name == other.name
                && kind == other.kind
                && device.name == other.device.name
                && colorScheme == other.colorScheme
                && dynamicTypeSize == other.dynamicTypeSize
                && locale == other.locale
        }
    }

    /// One PNG file in a ``FrameSequence``.
    public struct TimedFrame: Codable, Hashable, Sendable {

        /// The path of the PNG file, relative to the manifest.
        public var path: String

        /// The moment the frame is shown, in seconds from the start of the sequence.
        public var time: Double

        /// The name of the step that the frame shows, for a frame that a flow
        /// captured by name.
        public var label: String?

        public init(path: String, time: Double, label: String? = nil) {
            self.path = path
            self.time = time
            self.label = label
        }
    }
}

extension MaquetteManifest.FrameSequence {

    /// What produced a frame sequence.
    public enum Kind: String, Codable, Hashable, Sendable {

        /// A maquette with an animation, rendered by `MaquetteExporter`.
        case animation

        /// A scripted flow, recorded from a UI test.
        case flow
    }
}
