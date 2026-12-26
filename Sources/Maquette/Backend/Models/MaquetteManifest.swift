import Foundation

/// The list of frames in an export folder, written as `manifest.json`.
///
/// A tool that reads an export, such as Previews Builder, decodes this file and
/// doesn't have to take the file names apart.
public struct MaquetteManifest: Codable, Hashable, Sendable {

    /// The name of the manifest file in an export folder.
    public static let fileName = "manifest.json"

    /// The version of the format that this version of Maquette writes.
    public static let currentVersion = 1

    /// The version of the format of this manifest.
    public var version: Int

    /// The exported frames, in the order they were rendered.
    public var frames: [Frame]

    public init(version: Int = MaquetteManifest.currentVersion, frames: [Frame]) {
        self.version = version
        self.frames = frames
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
