import Foundation

extension MaquetteManifest {

    /// Reads the manifest in an export folder.
    ///
    /// - Returns: The manifest, or `nil` when the folder has none.
    public static func read(from directory: URL) throws -> MaquetteManifest? {
        let url = directory.appending(path: fileName, directoryHint: .notDirectory)
        guard FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) else { return nil }
        return try JSONDecoder().decode(MaquetteManifest.self, from: Data(contentsOf: url))
    }

    /// Writes the manifest to an export folder, replacing the one that is there.
    /// The folder is created when it doesn't exist.
    public func write(to directory: URL) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try encoder.encode(self).write(
            to: directory.appending(path: Self.fileName, directoryHint: .notDirectory),
            options: .atomic
        )
    }

    /// Adds a sequence, replacing the one that shows the same thing.
    ///
    /// The unit tests and the UI tests of an app are different processes that write
    /// to the same folder, so each of them only replaces its own part of the manifest.
    public mutating func replace(_ sequence: FrameSequence) {
        sequences.removeAll { $0.matches(sequence) }
        sequences.append(sequence)
    }
}
