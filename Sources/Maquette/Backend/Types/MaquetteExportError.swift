import Foundation

/// An error thrown while exporting maquettes.
public enum MaquetteExportError: Error, Hashable, Sendable {

    /// Two frames would be written to the same file. Give the maquettes different
    /// names, or remove the variant that is listed twice.
    case duplicateFrame(path: String)

    /// The image could not be written as a PNG file.
    case writeFailed(URL)

    /// The app didn't get a window scene in time. On iOS a view can only be captured
    /// in a window that belongs to a scene.
    case noWindowScene
}
