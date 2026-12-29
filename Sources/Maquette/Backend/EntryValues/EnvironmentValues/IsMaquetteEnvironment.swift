import SwiftUI

extension EnvironmentValues {

    /// Whether the view is being rendered by Maquette instead of shown in the
    /// running app.
    ///
    /// Maquette sets this to `true` for every view that it renders: the content of
    /// `#Maquette`, of a `MaquetteDefinition`, of a `SwiftUIScreenSource` and of a
    /// `DeviceMockup`. Everywhere else it is `false`. Read it to leave out what
    /// doesn't belong in a mockup, such as a request for a review:
    ///
    /// ```swift
    /// @Environment(\.isMaquette) private var isMaquette
    /// ```
    ///
    /// There is no need to set it yourself.
    @Entry public var isMaquette: Bool = false
}
