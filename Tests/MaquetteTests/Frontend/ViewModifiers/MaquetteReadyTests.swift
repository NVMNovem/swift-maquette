import SwiftUI
import Testing
@testable import Maquette

/// A screen that is white while it loads and red once it has loaded.
private struct LoadingScreen: View {

    /// How long loading takes, or `nil` to never finish.
    let loadingTime: Duration?

    @State private var isLoaded = false

    var body: some View {
        (isLoaded ? Color.red : Color.white)
            .ignoresSafeArea()
            .task {
                guard let loadingTime else { return }
                try? await Task.sleep(for: loadingTime)
                isLoaded = true
            }
            .maquetteReady(isLoaded)
    }
}

@MainActor
@Suite struct MaquetteReadyTests {

    @Test(.enabled("Needs a host app on iOS: drawHierarchy fails without a window scene") { await canCapture })
    func capturesWhatLoadedAfterTheViewAppeared() async throws {
        let source = SwiftUIScreenSource(colorScheme: .light) {
            LoadingScreen(loadingTime: .milliseconds(400))
        }

        let frame = try await source.makeFrame(for: .currentPlatformSample)

        #expect(try #require(Pixels(frame)).firstRedPixel(inRow: 20) == 0)
    }

    @Test(.enabled("Needs a host app on iOS: drawHierarchy fails without a window scene") { await canCapture })
    func startsARecordingOnceTheViewIsReady() async throws {
        let source = SwiftUIScreenSource(colorScheme: .light) {
            LoadingScreen(loadingTime: .milliseconds(400))
        }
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
    func failsWhenTheViewNeverBecomesReady() async {
        let source = SwiftUIScreenSource(
            colorScheme: .light,
            delay: .zero,
            readinessTimeout: .milliseconds(300)
        ) {
            LoadingScreen(loadingTime: nil)
        }

        await #expect(throws: ScreenSourceError.notReady(timeout: .milliseconds(300))) {
            try await source.makeFrame(for: .currentPlatformSample)
        }
    }
}
