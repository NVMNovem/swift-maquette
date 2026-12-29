import SwiftUI

/// Keeps track of whether a hosted view is ready to be captured.
///
/// A screen source creates one manager for every view it hosts and passes it down
/// through the environment. `maquetteReady(_:)` reports to it, and the screen source
/// waits for it before it captures. The manager also holds the environment of the
/// hosted view, for the conditions of a ``MaquetteReadiness``.
@MainActor
final class ReadinessManager {

    private var states: [UUID: Bool] = [:]

    /// The environment that the hosted view is placed in, or `nil` for as long as the
    /// view didn't render.
    private(set) var environment: EnvironmentValues?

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

    /// Records the environment that the hosted view is placed in.
    func update(_ environment: EnvironmentValues) {
        self.environment = environment
    }

    /// Returns once ``isReady`` is true.
    ///
    /// - Throws: ``ScreenSourceError/notReady(timeout:)`` when that takes longer
    ///   than `timeout`.
    func waitUntilReady(timeout: Duration) async throws {
        try await wait(until: ContinuousClock.now + timeout, timeout: timeout) { isReady }
    }

    /// Returns once a condition holds. The condition is checked again and again.
    ///
    /// - Parameters:
    ///   - deadline: When to give up.
    ///   - timeout: The time that the error reports.
    /// - Throws: ``ScreenSourceError/notReady(timeout:)`` when the deadline passes.
    func wait(
        until deadline: ContinuousClock.Instant,
        timeout: Duration,
        for condition: @MainActor () -> Bool
    ) async throws {
        let clock = ContinuousClock()
        while !condition() {
            guard clock.now < deadline else {
                throw ScreenSourceError.notReady(timeout: timeout)
            }
            try await clock.sleep(for: Self.pollInterval)
        }
    }

    private static var pollInterval: Duration { .milliseconds(20) }
}
