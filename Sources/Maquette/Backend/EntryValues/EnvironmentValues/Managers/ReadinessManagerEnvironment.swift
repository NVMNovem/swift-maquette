import SwiftUI

extension EnvironmentValues {

    /// The manager that a hosted view reports its readiness to, or `nil` when the
    /// view isn't being captured by Maquette, such as in the running app.
    @Entry var readinessManager: ReadinessManager? = nil
}
