import SwiftUI

fileprivate struct MaquetteReadyModifier: ViewModifier {

    @Environment(\.readinessManager) private var readinessManager
    @State private var id = UUID()

    private let isReady: Bool

    init(isReady: Bool) {
        self.isReady = isReady
    }

    func body(content: Content) -> some View {
        content
            .onChange(of: isReady, initial: true) { _, isReady in
                readinessManager?.update(isReady, for: id)
            }
            .onDisappear {
                readinessManager?.remove(id)
            }
    }
}

extension View {

    /// Tells Maquette whether this view shows what has to be captured.
    ///
    /// A still is captured as soon as the view has appeared. Content that loads after
    /// that, such as products from a server, would be missing. Pass `false` for as
    /// long as the view is loading, and Maquette waits with the capture:
    ///
    /// ```swift
    /// ProductList(products)
    ///     .maquetteReady(!products.isEmpty)
    /// ```
    ///
    /// Put the modifier on a view that is there from the start, and not on the content
    /// that appears once loading is done: Maquette can't wait for a view that it has
    /// not seen yet. When several views use the modifier, Maquette waits for all of
    /// them. A recording of an animation starts once the view is ready.
    ///
    /// Maquette gives up after 30 seconds and the export fails, so that a view that
    /// never loads doesn't end up as an empty screen. Outside Maquette the modifier
    /// does nothing.
    ///
    /// - Parameter isReady: Whether the view is ready to be captured.
    public func maquetteReady(_ isReady: Bool) -> some View {
        modifier(MaquetteReadyModifier(isReady: isReady))
    }
}
