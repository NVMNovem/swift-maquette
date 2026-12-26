import Foundation

/// Keeps track of the views that said whether they are ready to be captured.
///
/// A screen source creates one manager for every view it hosts and passes it down
/// through the environment. `maquetteReady(_:)` reports to it, and the screen source
/// waits for it before it captures.
@MainActor
final class ReadinessManager {

    private var states: [UUID: Bool] = [:]

    /// Whether the view can be captured: no view said that it isn't ready. A view
    /// that doesn't use `maquetteReady(_:)` at all is ready from the start.
    var isReady: Bool {
        !states.values.contains(false)
    }

    /// Records what the view with an identifier said last.
    func update(_ isReady: Bool, for id: UUID) {
        states[id] = isReady
    }

    /// Forgets a view that disappeared, so that it can't hold up the capture.
    func remove(_ id: UUID) {
        states[id] = nil
    }

    /// Returns once ``isReady`` is true.
    ///
    /// - Throws: ``ScreenSourceError/notReady(timeout:)`` when that takes longer
    ///   than `timeout`.
    func waitUntilReady(timeout: Duration) async throws {
        let clock = ContinuousClock()
        let deadline = clock.now + timeout
        while !isReady {
            guard clock.now < deadline else {
                throw ScreenSourceError.notReady(timeout: timeout)
            }
            try await clock.sleep(for: Self.pollInterval)
        }
    }

    private static var pollInterval: Duration { .milliseconds(20) }
}
