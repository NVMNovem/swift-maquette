import SwiftUI

/// Hands the environment of a hosted view to its ``ReadinessManager``, and the
/// manager to the views inside.
///
/// A screen source puts this around the content it hosts. The conditions of a
/// ``MaquetteReadiness`` read the environment from the manager, and
/// `maquetteReady(_:)` reports to it.
struct ReadinessEnvironmentModifier: ViewModifier {

    @Environment(\.self) private var environment

    private let readinessManager: ReadinessManager

    init(readinessManager: ReadinessManager) {
        self.readinessManager = readinessManager
    }

    func body(content: Content) -> some View {
        // The manager isn't observed, so recording the environment here doesn't make
        // SwiftUI render again. The body runs again whenever the environment changes.
        let _ = readinessManager.update(environment)
        content
            .environment(\.readinessManager, readinessManager)
    }
}
