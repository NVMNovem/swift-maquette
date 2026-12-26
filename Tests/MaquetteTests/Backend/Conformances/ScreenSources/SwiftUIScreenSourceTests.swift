#if canImport(UIKit)
import CoreGraphics
import Foundation
import ImageIO
import SwiftUI
import Testing
import UIKit
import UniformTypeIdentifiers
@testable import Maquette

/// A screen with UIKit-backed views, which `ImageRenderer` doesn't draw correctly.
private struct SampleScreen: View {
    var body: some View {
        NavigationStack {
            List {
                Section("Account") {
                    Label("Profile", systemImage: "person.crop.circle")
                    Label("Notifications", systemImage: "bell")
                    Label("Privacy", systemImage: "hand.raised")
                }
                Section("About") {
                    LabeledContent("Version", value: "1.0")
                }
            }
            .navigationTitle("Settings")
        }
    }
}

/// Whether the test process is an app with a window scene.
///
/// `drawHierarchy` needs the render server, which only serves views in a window
/// scene. A package test bundle runs in the bare `xctest` process without one, so
/// the capture only works when the tests are hosted in an app.
@MainActor
private var hasWindowScene: Bool {
    UIApplication.shared.connectedScenes.contains { $0 is UIWindowScene }
}

@MainActor
@Suite struct SwiftUIScreenSourceTests {

    @Test(
        .enabled("Needs a host app: drawHierarchy fails without a window scene") { await hasWindowScene },
        arguments: [ColorScheme.light, .dark]
    )
    func capturesNavigationStackAndList(colorScheme: ColorScheme) async throws {
        let device = Device.iPhone17Pro
        let source = SwiftUIScreenSource(colorScheme: colorScheme) { SampleScreen() }

        let frame = try await source.makeFrame(for: device)

        #expect(frame.width == 1206)
        #expect(frame.height == 2622)

        let url = try Self.writePNG(frame, name: "maquette-capture-\(colorScheme)")
        print("Maquette capture written to \(url.path)")

        // A capture that silently failed is a single flat colour.
        #expect(Self.distinctColors(in: frame) > 8)
    }

    /// Documents the limitation instead of hiding it: without a window scene the
    /// capture has to fail with an error, not return an empty image.
    @Test(.enabled("Only applies without a host app") { await !hasWindowScene })
    func captureThrowsWithoutWindowScene() async {
        let source = SwiftUIScreenSource { SampleScreen() }
        await #expect(throws: ScreenSourceError.self) {
            try await source.makeFrame(for: .iPhone17Pro)
        }
    }

    private static func writePNG(_ image: CGImage, name: String) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(name).png")
        let destination = try #require(
            CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)
        )
        CGImageDestinationAddImage(destination, image, nil)
        try #require(CGImageDestinationFinalize(destination))
        return url
    }

    /// The number of distinct colours on a coarse grid of sample points.
    private static func distinctColors(in image: CGImage) -> Int {
        let width = image.width
        let height = image.height
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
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
        guard drawn else { return 0 }

        var colors = Set<UInt32>()
        for y in stride(from: 0, to: height, by: 6) {
            for x in stride(from: 0, to: width, by: 6) {
                let i = (y * width + x) * 4
                colors.insert(UInt32(pixels[i]) << 16 | UInt32(pixels[i + 1]) << 8 | UInt32(pixels[i + 2]))
            }
        }
        return colors.count
    }
}
#endif
