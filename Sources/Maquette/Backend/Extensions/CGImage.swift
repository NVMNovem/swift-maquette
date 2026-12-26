import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

extension CGImage {

    /// Writes the image as a PNG file, replacing the file that is there.
    package func writePNG(to url: URL) throws {
        guard let destination = CGImageDestinationCreateWithURL(
            url as CFURL, UTType.png.identifier as CFString, 1, nil
        ) else {
            throw MaquetteExportError.writeFailed(url)
        }
        CGImageDestinationAddImage(destination, self, nil)
        guard CGImageDestinationFinalize(destination) else {
            throw MaquetteExportError.writeFailed(url)
        }
    }
}
