import CoreGraphics
import Foundation

/// Renders maquettes and writes them to a folder as PNG files, with a manifest.
///
/// An app that is launched with ``exportOnLaunchVariable`` set exports by itself, so
/// most apps never call this. To export from a test instead, so that
/// `xcodebuild test` produces the files:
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

    /// The environment variable that makes an app export its maquettes by itself.
    ///
    /// Launch the app with this variable set to `1`, and Maquette exports every
    /// registered maquette to ``defaultDirectory`` once the app has finished
    /// launching, and then ends the app. For an app in a simulator, `simctl` passes a
    /// variable on when its name starts with `SIMCTL_CHILD_`.
    public static let exportOnLaunchVariable = "MAQUETTE_EXPORT_ON_LAUNCH"

    /// The environment variable that limits an export on launch to one language.
    ///
    /// The language of an app is fixed when it starts: what the app writes with
    /// `String(localized:)` or loads from a server doesn't follow the locale of a
    /// variant. To get every language right, launch the app once per language, with
    /// this variable set to that language and the app started in it, such as with
    /// the launch argument `-AppleLanguages "(nl)"`. See ``init(definitions:locale:)``.
    public static let exportLocaleVariable = "MAQUETTE_EXPORT_LOCALE"

    private let definitions: [MaquetteDefinition]
    private let locale: Locale?

    /// - Parameters:
    ///   - definitions: The maquettes to export, or `nil` to export every maquette
    ///     that was registered with `#Maquette`.
    ///   - locale: The language that the process runs in, to export only the
    ///     variants in that language, or `nil` to export every variant. A variant
    ///     without a locale follows the process and is always exported. With a
    ///     locale, the export is added to the manifest that is already in the
    ///     folder, so that an export per language ends up as one.
    public init(definitions: [MaquetteDefinition]? = nil, locale: Locale? = nil) {
        self.definitions = definitions ?? MaquetteRegistry.definitions
        self.locale = locale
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
    /// A maquette with an animation is written as a folder of numbered frames, and
    /// its last frame also as a still.
    ///
    /// Existing files with the same name are replaced, and so are the frames of an
    /// animation that is exported again. Other files in the folder are left alone.
    /// The flows that UI tests recorded into the folder stay in the manifest.
    /// An exporter with a locale also keeps the frames of earlier exports there.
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
            for variant in definition.variants where exports(variant) {
                let path = Self.path(for: definition, in: variant)
                guard paths.insert(path).inserted else {
                    throw MaquetteExportError.duplicateFrame(path: path)
                }
                jobs.append((definition, variant, path))
            }
        }

        var frames: [MaquetteManifest.Frame] = []
        var sequences: [MaquetteManifest.FrameSequence] = []
        for job in jobs {
            let url = directory.appending(path: job.path, directoryHint: .notDirectory)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)

            let image: CGImage
            if let animation = job.definition.animation {
                let sequence = try await Self.exportSequence(
                    of: job.definition, in: job.variant, animation: animation, to: directory
                )
                sequences.append(sequence.manifest)
                image = sequence.lastFrame
            } else {
                image = try await job.definition.makeFrame(for: job.variant)
            }
            try await Self.write(image, to: url)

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

        let existing = try? MaquetteManifest.read(from: directory)
        // The UI tests are another process that writes its flows to the same folder.
        let flows = existing?.sequences.filter { $0.kind == .flow } ?? []
        var manifest = MaquetteManifest(frames: frames, sequences: sequences + flows)
        if locale != nil, let existing {
            // An export of one language is added to the exports of the others.
            let earlierFrames = existing.frames.filter { !paths.contains($0.path) }
            let earlierSequences = existing.sequences.filter { earlier in
                earlier.kind != .flow && !sequences.contains { $0.matches(earlier) }
            }
            manifest = MaquetteManifest(
                frames: earlierFrames + frames,
                sequences: earlierSequences + sequences + flows
            )
        }
        try manifest.write(to: directory)
        return manifest
    }

    /// Whether a variant is part of this export: every variant, or with a locale
    /// only the variants in its language and the ones that follow the process.
    private func exports(_ variant: MaquetteVariant) -> Bool {
        guard let locale, let variantLocale = variant.locale else { return true }
        return variantLocale.language.languageCode == locale.language.languageCode
    }
}

extension MaquetteExporter {

    /// Records the animation of a maquette in one variant and writes its frames.
    private static func exportSequence(
        of definition: MaquetteDefinition,
        in variant: MaquetteVariant,
        animation: MaquetteAnimation,
        to directory: URL
    ) async throws -> (manifest: MaquetteManifest.FrameSequence, lastFrame: CGImage) {
        let folderPath = sequencePath(name: definition.name, kind: .animation, device: definition.device, variant: variant)
        let folder = directory.appending(path: folderPath, directoryHint: .isDirectory)
        // Frames of an earlier, longer export would otherwise stay behind.
        if FileManager.default.fileExists(atPath: folder.path(percentEncoded: false)) {
            try FileManager.default.removeItem(at: folder)
        }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

        // The files are written while the recording goes on, a few at a time: waiting
        // for every file would hold up a recording at the real pace, and keeping every
        // frame in memory would take too much of it.
        var lastFrame: CGImage?
        var writes: [Task<Void, any Error>] = []
        do {
            try await definition.makeFrames(for: variant, animation: animation) { image, index in
                if index == 0 {
                    // The recording started again: don't write the same files twice at once.
                    for write in writes { try await write.value }
                    writes.removeAll()
                }
                if writes.count >= maximumPendingWrites {
                    try await writes.removeFirst().value
                }
                let url = directory.appending(path: framePath(index: index, in: folderPath), directoryHint: .notDirectory)
                writes.append(Task.detached { try image.writePNG(to: url) })
                lastFrame = image
            }
        } catch {
            for write in writes { _ = try? await write.value }
            throw error
        }
        for write in writes { try await write.value }
        guard let lastFrame else {
            throw ScreenSourceError.captureFailed
        }

        let sequence = MaquetteManifest.FrameSequence(
            name: definition.name,
            kind: .animation,
            device: definition.device,
            colorScheme: variant.colorSchemeName,
            dynamicTypeSize: variant.dynamicTypeSizeName,
            locale: variant.localeIdentifier,
            width: lastFrame.width,
            height: lastFrame.height,
            framesPerSecond: Double(animation.framesPerSecond),
            frames: (0..<animation.frameCount).map { index in
                MaquetteManifest.TimedFrame(path: framePath(index: index, in: folderPath), time: animation.time(ofFrame: index))
            }
        )
        return (sequence, lastFrame)
    }

    /// The number of frames of an animation that may be waiting to be written.
    private static var maximumPendingWrites: Int { 8 }

    /// Writes a PNG file away from the main actor.
    private static func write(_ image: CGImage, to url: URL) async throws {
        try await Task.detached {
            try image.writePNG(to: url)
        }.value
    }

    /// The path of the file for one still frame, relative to the export folder.
    static func path(for definition: MaquetteDefinition, in variant: MaquetteVariant) -> String {
        "\(fileName(for: definition.name))/\(variantFileName(device: definition.device, variant: variant)).png"
    }

    /// The path of the folder for the frames of a sequence, relative to the export
    /// folder. A flow gets its own folder, so that it can share its name with a
    /// maquette.
    package static func sequencePath(
        name: String,
        kind: MaquetteManifest.FrameSequence.Kind,
        device: Device,
        variant: MaquetteVariant
    ) -> String {
        let folder = variantFileName(device: device, variant: variant)
        switch kind {
        case .animation: return "\(fileName(for: name))/\(folder)"
        case .flow: return "\(fileName(for: name))/flow_\(folder)"
        }
    }

    /// The path of one frame of a sequence, relative to the export folder.
    static func framePath(index: Int, in sequencePath: String) -> String {
        "\(sequencePath)/\(String(format: "%04d", index + 1)).png"
    }

    /// The part of a file name that says which device and variant a frame shows.
    private static func variantFileName(device: Device, variant: MaquetteVariant) -> String {
        [
            fileName(for: device.name).lowercased(),
            variant.colorSchemeName,
            variant.dynamicTypeSizeName,
            fileName(for: variant.localeIdentifier),
        ].joined(separator: "_")
    }

    /// Makes a name safe to use as a file name: every run of characters other than
    /// letters, digits, `-` and `_` becomes a single `-`.
    package static func fileName(for name: String) -> String {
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
}
