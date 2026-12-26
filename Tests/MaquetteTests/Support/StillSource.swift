import CoreGraphics
import Testing
@testable import Maquette

/// A source that only knows how to render a still.
@MainActor
final class StillSource: ScreenSource {

    private(set) var renderCount = 0

    func makeFrame(for device: Device) async throws -> CGImage {
        renderCount += 1
        let context = try #require(CGContext(
            data: nil,
            width: 2,
            height: 2,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        return try #require(context.makeImage())
    }
}
