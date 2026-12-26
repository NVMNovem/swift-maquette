import CoreGraphics
import Foundation
import ImageIO
import SwiftUI
import Testing
import UniformTypeIdentifiers
#if canImport(UIKit)
import UIKit
#endif
@testable import Maquette

/// A screen with `NavigationStack` and `List`. SwiftUI builds those on UIKit or AppKit
/// internally, and `ImageRenderer` doesn't draw such views correctly.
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

/// A red square that slides 160 points to the right in one second, from the moment
/// the view appears.
private struct SlidingSquare: View {

    @State private var hasMoved = false

    var body: some View {
        Color.white
            .overlay(alignment: .topLeading) {
                Color.red
                    .frame(width: 20, height: 20)
                    .offset(x: hasMoved ? 160 : 0)
            }
            .ignoresSafeArea()
            .onAppear {
                withAnimation(.linear(duration: 1)) { hasMoved = true }
            }
    }
}

/// A screen that turns from white to red 300 ms after it appeared, without saying
/// that it is loading.
private struct LateScreen: View {

    @State private var isLate = false

    var body: some View {
        (isLate ? Color.red : Color.white)
            .ignoresSafeArea()
            .task {
                try? await Task.sleep(for: .milliseconds(300))
                isLate = true
            }
    }
}

@MainActor
@Suite struct SwiftUIScreenSourceTests {

    @Test(.enabled("Needs a host app on iOS: drawHierarchy fails without a window scene") { await canCapture })
    func capturesRightAwayWithoutADelay() async throws {
        let source = SwiftUIScreenSource(colorScheme: .light) { LateScreen() }

        let frame = try await source.makeFrame(for: .currentPlatformSample)

        #expect(try #require(Pixels(frame)).firstRedPixel(inRow: 20) == nil)
    }

    @Test(.enabled("Needs a host app on iOS: drawHierarchy fails without a window scene") { await canCapture })
    func waitsForTheDelayBeforeTheCapture() async throws {
        let source = SwiftUIScreenSource(colorScheme: .light, delay: .seconds(1)) { LateScreen() }

        let frame = try await source.makeFrame(for: .currentPlatformSample)

        #expect(try #require(Pixels(frame)).firstRedPixel(inRow: 20) == 0)
    }

    /// The frames have to show the animation on its way, at the pace of the
    /// recording and not of the clock: halfway the frames the square is halfway.
    ///
    /// At 20 frames per second a frame lasts less than the capture budget, so the
    /// recording really runs in slow motion. At the real pace the square lags a few
    /// hundredths of a second behind on macOS and stops short of the end.
    @Test(.enabled("Needs a host app on iOS: drawHierarchy fails without a window scene") { await canCapture })
    func recordsAnAnimationInSlowMotion() async throws {
        let device = Device.currentPlatformSample
        let animation = MaquetteAnimation(duration: .seconds(1), framesPerSecond: 20)
        let source = SwiftUIScreenSource(colorScheme: .light) { SlidingSquare() }
        var positions: [Int: Int] = [:]

        try await source.makeFrames(for: device, animation: animation) { frame, index in
            #expect(frame.width == 400)
            #expect(frame.height == 600)
            // Row 20 is 10 points from the top, inside the square. The scale is 2.
            positions[index] = try #require(Pixels(frame)).firstRedPixel(inRow: 20)
        }

        #expect(positions.count == 21)
        let start = try #require(positions[0])
        let middle = try #require(positions[10])
        let end = try #require(positions[20])
        print("Maquette animation positions: \(positions.sorted { $0.key < $1.key }.map(\.value))")
        #expect(start < 40)
        #expect((120...200).contains(middle))
        #expect(end > 300)
    }

    @Test(
        .enabled("Needs a host app on iOS: drawHierarchy fails without a window scene") { await canCapture },
        arguments: [ColorScheme.light, .dark]
    )
    func capturesNavigationStackAndList(colorScheme: ColorScheme) async throws {
        let device = Device.iPhone17Pro
        let source = SwiftUIScreenSource(colorScheme: colorScheme) { SampleScreen() }

        let frame = try await source.makeFrame(for: device)

        #expect(frame.width == 1206)
        #expect(frame.height == 2622)

        let url = try Self.writePNG(frame, name: "maquette-capture-\(Self.platform)-\(colorScheme)")
        print("Maquette capture written to \(url.path)")

        // A capture that silently failed is a single flat colour.
        #expect(try #require(Pixels(frame)).distinctColorCount > 8)
    }

    /// Documents the limitation instead of hiding it: without a window scene the
    /// capture has to fail with an error, not return an empty image.
    @Test(.enabled("Only applies on iOS without a host app") { await !canCapture })
    func captureThrowsWithoutWindowScene() async {
        let source = SwiftUIScreenSource { SampleScreen() }
        await #expect(throws: ScreenSourceError.self) {
            try await source.makeFrame(for: .iPhone17Pro)
        }
    }

    private static var platform: String {
        #if canImport(UIKit)
        "ios"
        #else
        "macos"
        #endif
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
}
