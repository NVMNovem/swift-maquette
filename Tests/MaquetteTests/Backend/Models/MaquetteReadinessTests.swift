import SwiftUI
import Testing
@testable import Maquette

/// What a screen loads, kept outside the view like the store of an app.
@MainActor
@Observable
private final class Store {

    var isLoaded = false
}

/// A screen that is white while its store loads and red once it has loaded. Nothing
/// in it tells Maquette to wait.
private struct StoreScreen: View {

    let store: Store

    /// How long loading takes, or `nil` to leave loading to someone else.
    var loadingTime: Duration?

    var body: some View {
        (store.isLoaded ? Color.red : Color.white)
            .ignoresSafeArea()
            .task {
                guard let loadingTime else { return }
                try? await Task.sleep(for: loadingTime)
                store.isLoaded = true
            }
    }
}

/// A screen with a red bar that keeps growing, so that no two captures are the same.
private struct RestlessScreen: View {

    @State private var width: CGFloat = 0

    var body: some View {
        HStack(spacing: 0) {
            Color.red.frame(width: width)
            Color.white
        }
        .ignoresSafeArea()
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(30))
                width += 1
            }
        }
    }
}

/// Holds what a condition saw.
@MainActor
private final class Seen<Value> {

    var value: Value?
}

@MainActor
@Suite struct MaquetteReadinessTests {

    @Test func waitsForNothingByDefault() {
        #expect(MaquetteReadiness.immediately.steps.isEmpty)
    }

    @Test func keepsTheOrderOfAnArray() {
        let readiness: MaquetteReadiness = [.when { true }, .settled, [.after {}, .settled(for: .seconds(1))]]

        #expect(readiness.steps.count == 4)
        guard case .condition = readiness.steps[0],
              case .settled(.milliseconds(500)) = readiness.steps[1],
              case .work = readiness.steps[2],
              case .settled(.seconds(1)) = readiness.steps[3]
        else {
            Issue.record("The steps are not in the order they were written in")
            return
        }
    }

    @Test func refusesANegativeSettleTime() {
        guard case .settled(.zero) = MaquetteReadiness.settled(for: .seconds(-1)).steps[0] else {
            Issue.record("A negative duration was kept")
            return
        }
    }

    @Test(.enabled("Needs a host app on iOS: drawHierarchy fails without a window scene") { await canCapture })
    func waitsForACondition() async throws {
        let store = Store()
        let source = SwiftUIScreenSource(colorScheme: .light, ready: .when { store.isLoaded }) {
            StoreScreen(store: store, loadingTime: .milliseconds(400))
        }

        let frame = try await source.makeFrame(for: .currentPlatformSample)

        #expect(try #require(Pixels(frame)).firstRedPixel(inRow: 20) == 0)
    }

    @Test(.enabled("Needs a host app on iOS: drawHierarchy fails without a window scene") { await canCapture })
    func givesAConditionTheEnvironmentOfTheScreen() async throws {
        let seen = Seen<ColorScheme>()
        let readiness = MaquetteReadiness.when { environment in
            seen.value = environment.colorScheme
            return true
        }
        let source = SwiftUIScreenSource(colorScheme: .dark, ready: readiness) {
            Color.white
        }

        _ = try await source.makeFrame(for: .currentPlatformSample)

        #expect(seen.value == .dark)
    }

    @Test(.enabled("Needs a host app on iOS: drawHierarchy fails without a window scene") { await canCapture })
    func waitsForWorkToFinish() async throws {
        let store = Store()
        let readiness = MaquetteReadiness.after {
            try await Task.sleep(for: .milliseconds(400))
            store.isLoaded = true
        }
        let source = SwiftUIScreenSource(colorScheme: .light, ready: readiness) {
            StoreScreen(store: store)
        }

        let frame = try await source.makeFrame(for: .currentPlatformSample)

        #expect(try #require(Pixels(frame)).firstRedPixel(inRow: 20) == 0)
    }

    @Test(.enabled("Needs a host app on iOS: drawHierarchy fails without a window scene") { await canCapture })
    func waitsUntilTheScreenStopsChanging() async throws {
        let store = Store()
        let source = SwiftUIScreenSource(colorScheme: .light, ready: .settled(for: .milliseconds(600))) {
            StoreScreen(store: store, loadingTime: .milliseconds(200))
        }

        let frame = try await source.makeFrame(for: .currentPlatformSample)

        #expect(try #require(Pixels(frame)).firstRedPixel(inRow: 20) == 0)
    }

    @Test(.enabled("Needs a host app on iOS: drawHierarchy fails without a window scene") { await canCapture })
    func startsARecordingOnceTheScreenIsReady() async throws {
        let store = Store()
        let source = SwiftUIScreenSource(colorScheme: .light, ready: .when { store.isLoaded }) {
            StoreScreen(store: store, loadingTime: .milliseconds(400))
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
    func failsWhenAConditionNeverHolds() async {
        let source = SwiftUIScreenSource(
            colorScheme: .light,
            ready: .when { false },
            delay: .zero,
            readinessTimeout: .milliseconds(300)
        ) {
            Color.white
        }

        await #expect(throws: ScreenSourceError.notReady(timeout: .milliseconds(300))) {
            try await source.makeFrame(for: .currentPlatformSample)
        }
    }

    @Test(.enabled("Needs a host app on iOS: drawHierarchy fails without a window scene") { await canCapture })
    func failsWhenWorkTakesTooLong() async {
        let source = SwiftUIScreenSource(
            colorScheme: .light,
            ready: .after { try await Task.sleep(for: .seconds(20)) },
            delay: .zero,
            readinessTimeout: .milliseconds(300)
        ) {
            Color.white
        }

        await #expect(throws: ScreenSourceError.notReady(timeout: .milliseconds(300))) {
            try await source.makeFrame(for: .currentPlatformSample)
        }
    }

    @Test(.enabled("Needs a host app on iOS: drawHierarchy fails without a window scene") { await canCapture })
    func failsWhenTheScreenNeverSettles() async {
        let source = SwiftUIScreenSource(
            colorScheme: .light,
            ready: .settled,
            delay: .zero,
            readinessTimeout: .seconds(2)
        ) {
            RestlessScreen()
        }

        await #expect(throws: ScreenSourceError.notReady(timeout: .seconds(2))) {
            try await source.makeFrame(for: .currentPlatformSample)
        }
    }
}
