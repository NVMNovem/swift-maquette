import SwiftUI
import Testing
@testable import Maquette

/// A screen that is red when Maquette renders it and white otherwise.
private struct MaquetteAwareScreen: View {

    @Environment(\.isMaquette) private var isMaquette

    var body: some View {
        (isMaquette ? Color.red : Color.white)
            .ignoresSafeArea()
    }
}

/// The screen inside the containers that host their content in a view controller of
/// their own.
private struct ContainedMaquetteAwareScreen: View {

    var body: some View {
        TabView {
            NavigationStack { MaquetteAwareScreen() }.tabItem { Text("First") }
            Text("Second").tabItem { Text("Second") }
        }
    }
}

@MainActor
@Suite struct IsMaquetteEnvironmentTests {

    @Test func isFalseOutsideMaquette() {
        #expect(EnvironmentValues().isMaquette == false)
    }

    @Test(.enabled("Needs a host app on iOS: drawHierarchy fails without a window scene") { await canCapture })
    func isTrueInACapturedView() async throws {
        let source = SwiftUIScreenSource(colorScheme: .light) { MaquetteAwareScreen() }

        let frame = try await source.makeFrame(for: .currentPlatformSample)

        #expect(try #require(Pixels(frame)).firstRedPixel(inRow: 20) == 0)
    }

    @Test(.enabled("Needs a host app on iOS: drawHierarchy fails without a window scene") { await canCapture })
    func isTrueInsideAContainer() async throws {
        let source = SwiftUIScreenSource(colorScheme: .light) { ContainedMaquetteAwareScreen() }

        let frame = try await source.makeFrame(for: .currentPlatformSample)

        // The middle row, clear of the bars of the container.
        let pixels = try #require(Pixels(frame))
        #expect(pixels.firstRedPixel(inRow: pixels.height / 2) != nil)
    }

    @Test(.enabled("Needs a host app on iOS: drawHierarchy fails without a window scene") { await canCapture })
    func isTrueInARecordedView() async throws {
        let source = SwiftUIScreenSource(colorScheme: .light) { MaquetteAwareScreen() }
        let animation = MaquetteAnimation(duration: .milliseconds(200), framesPerSecond: 10)
        var firstFrameIsRed = false

        try await source.makeFrames(for: .currentPlatformSample, animation: animation) { frame, index in
            if index == 0 {
                firstFrameIsRed = try #require(Pixels(frame)).firstRedPixel(inRow: 20) == 0
            }
        }

        #expect(firstFrameIsRed)
    }

    @Test(.enabled("Needs a host app on iOS: drawHierarchy fails without a window scene") { await canCapture })
    func isTrueInADefinition() async throws {
        let definition = MaquetteDefinition("Aware", device: .currentPlatformSample) {
            MaquetteAwareScreen()
        }

        let frame = try await definition.makeFrame(for: try #require(definition.variants.first))

        #expect(try #require(Pixels(frame)).firstRedPixel(inRow: 20) == 0)
    }
}
