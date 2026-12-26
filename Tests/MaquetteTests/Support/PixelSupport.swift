import CoreGraphics

/// The pixels of an image as RGBA bytes, with the top row first.
struct Pixels {

    let width: Int
    let height: Int
    private let bytes: [UInt8]

    init?(_ image: CGImage) {
        let width = image.width
        let height = image.height
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        let drawn = bytes.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: width * 4,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard drawn else { return nil }
        self.width = width
        self.height = height
        self.bytes = bytes
    }

    /// The colour at a pixel as `0xRRGGBB`.
    func color(x: Int, y: Int) -> UInt32 {
        let i = (y * width + x) * 4
        return UInt32(bytes[i]) << 16 | UInt32(bytes[i + 1]) << 8 | UInt32(bytes[i + 2])
    }

    /// The number of distinct colours on a coarse grid of sample points.
    var distinctColorCount: Int {
        var colors = Set<UInt32>()
        for y in stride(from: 0, to: height, by: 6) {
            for x in stride(from: 0, to: width, by: 6) {
                colors.insert(color(x: x, y: y))
            }
        }
        return colors.count
    }

    /// The x position of the first clearly red pixel in a row, or `nil` when the row
    /// has none.
    func firstRedPixel(inRow y: Int) -> Int? {
        (0..<width).first { x in
            let color = color(x: x, y: y)
            return (color >> 16) & 0xFF > 200 && (color >> 8) & 0xFF < 90 && color & 0xFF < 90
        }
    }
}
