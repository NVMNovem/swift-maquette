import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Renders maquettes and writes them to a folder as PNG files, with a manifest.
///
/// Run the export from a test, so that `xcodebuild test` produces the files:
///
/// ```swift
/// @Test @MainActor func exportMaquettes() async throws {
///     try await MaquetteExporter().export()
/// }
/// ```
///
/// On iOS the test has to be hosted in an app: a view can only be captured in a
/// process that has a window scene. The test target of an app is hosted by default;
/// the tests of a Swift package are not.
///
/// The folder looks like this:
///
/// ```text
/// manifest.json
/// Login/iphone-17-pro_light_large_en_US.png
/// Login/iphone-17-pro_dark_large_en_US.png
/// ```
///
/// A maquette is only rendered on the platform of its device. Maquettes for another
/// platform are left out of the export, because rendering them here would give the
/// wrong look.
@MainActor
public struct MaquetteExporter {

    /// The environment variable that sets the folder to export to.
    ///
    /// `xcodebuild` passes a variable on to the tests when its name starts with
    /// `TEST_RUNNER_`, so set `TEST_RUNNER_MAQUETTE_OUTPUT_DIRECTORY` on the command
    /// line.
    public static let outputDirectoryVariable = "MAQUETTE_OUTPUT_DIRECTORY"

    private let definitions: [MaquetteDefinition]

    /// - Parameter definitions: The maquettes to export, or `nil` to export every
    ///   maquette that was registered with `#Maquette`.
    public init(definitions: [MaquetteDefinition]? = nil) {
        self.definitions = definitions ?? MaquetteRegistry.definitions
    }

    /// The folder that ``export(to:)`` writes to when it isn't given one: the folder
    /// in ``outputDirectoryVariable``, or else a `Maquette` folder in the temporary
    /// directory.
    public static var defaultDirectory: URL {
        if let path = ProcessInfo.processInfo.environment[outputDirectoryVariable], !path.isEmpty {
            return URL(filePath: path, directoryHint: .isDirectory)
        }
        return FileManager.default.temporaryDirectory.appending(path: "Maquette", directoryHint: .isDirectory)
    }

    /// Renders every variant of every maquette and writes the frames to `directory`.
    ///
    /// Existing files with the same name are replaced. Other files in the folder are
    /// left alone.
    ///
    /// - Parameter directory: The folder to write to, or `nil` for
    ///   ``defaultDirectory``. It is created when it doesn't exist.
    /// - Returns: The manifest that was written.
    @discardableResult
    public func export(to directory: URL? = nil) async throws -> MaquetteManifest {
        let directory = directory ?? Self.defaultDirectory

        // Find clashing file names before rendering anything.
        var jobs: [(definition: MaquetteDefinition, variant: MaquetteVariant, path: String)] = []
        var paths = Set<String>()
        for definition in definitions where definition.device.platform == Device.Platform.current {
            for variant in definition.variants {
                let path = Self.path(for: definition, in: variant)
                guard paths.insert(path).inserted else {
                    throw MaquetteExportError.duplicateFrame(path: path)
                }
                jobs.append((definition, variant, path))
            }
        }

        var frames: [MaquetteManifest.Frame] = []
        for job in jobs {
            let image = try await job.definition.makeFrame(for: job.variant)
            let url = directory.appending(path: job.path, directoryHint: .notDirectory)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Self.writePNG(image, to: url)
            frames.append(
                MaquetteManifest.Frame(
                    name: job.definition.name,
                    device: job.definition.device,
                    colorScheme: job.variant.colorSchemeName,
                    dynamicTypeSize: job.variant.dynamicTypeSizeName,
                    locale: job.variant.localeIdentifier,
                    width: image.width,
                    height: image.height,
                    path: job.path
                )
            )
        }

        let manifest = MaquetteManifest(frames: frames)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try encoder.encode(manifest).write(
            to: directory.appending(path: MaquetteManifest.fileName, directoryHint: .notDirectory),
            options: .atomic
        )
        return manifest
    }
}

extension MaquetteExporter {

    /// The path of the file for one frame, relative to the export folder.
    static func path(for definition: MaquetteDefinition, in variant: MaquetteVariant) -> String {
        let file = [
            fileName(for: definition.device.name).lowercased(),
            variant.colorSchemeName,
            variant.dynamicTypeSizeName,
            fileName(for: variant.localeIdentifier),
        ].joined(separator: "_")
        return "\(fileName(for: definition.name))/\(file).png"
    }

    /// Makes a name safe to use as a file name: every run of characters other than
    /// letters, digits, `-` and `_` becomes a single `-`.
    static func fileName(for name: String) -> String {
        var result = ""
        for character in name {
            if character.isLetter || character.isNumber || character == "-" || character == "_" {
                result.append(character)
            } else if result.last != "-" {
                result.append("-")
            }
        }
        let trimmed = result.trimmingCharacters(in: CharacterSet(charactersIn: "-"))
        return trimmed.isEmpty ? "untitled" : trimmed
    }

    private static func writePNG(_ image: CGImage, to url: URL) throws {
        guard let destination = CGImageDestinationCreateWithURL(
            url as CFURL, UTType.png.identifier as CFString, 1, nil
        ) else {
            throw MaquetteExportError.writeFailed(url)
        }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else {
            throw MaquetteExportError.writeFailed(url)
        }
    }
}
