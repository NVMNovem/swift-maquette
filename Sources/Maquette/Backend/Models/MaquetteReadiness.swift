import SwiftUI

/// When a screen shows what has to be captured.
///
/// A still is captured as soon as the view has appeared. A screen that loads its
/// content after that, such as products from a server, says here what Maquette has to
/// wait for. Nothing in the view itself has to change:
///
/// ```swift
/// #Maquette("Products", device: .iPhone17Pro, ready: .when { !ProductStore.shared.products.isEmpty }) {
///     ProductsView()
/// }
/// ```
///
/// Give a readiness that several screens share a name, the way you would add a
/// colour or a style:
///
/// ```swift
/// extension MaquetteReadiness {
///     static let productsLoaded = MaquetteReadiness.when { !ProductStore.shared.products.isEmpty }
/// }
///
/// #Maquette("Home", device: .iPhone17Pro, ready: .productsLoaded) {
///     HomeView()
/// }
/// ```
///
/// An array waits for each readiness in order. This waits for the products, and then
/// for their images to stop coming in:
///
/// ```swift
/// #Maquette("Home", device: .iPhone17Pro, ready: [.productsLoaded, .settled]) {
///     HomeView()
/// }
/// ```
///
/// Maquette gives up after 30 seconds and the export fails with
/// ``ScreenSourceError/notReady(timeout:)``, so that a screen that never loads doesn't
/// end up as an empty frame.
public struct MaquetteReadiness: Sendable {

    /// One thing to wait for.
    enum Step: Sendable {

        /// Wait until the condition holds. It gets the environment of the screen.
        case condition(@MainActor (EnvironmentValues) -> Bool)

        /// Wait until the work has finished.
        case work(@MainActor () async throws -> Void)

        /// Wait until the screen didn't change for a duration.
        case settled(Duration)
    }

    /// What to wait for, in order.
    let steps: [Step]

    init(steps: [Step]) {
        self.steps = steps
    }

    /// Waits for each readiness in order.
    public init(_ readinesses: [MaquetteReadiness]) {
        self.init(steps: readinesses.flatMap(\.steps))
    }
}

extension MaquetteReadiness {

    /// Ready as soon as the view has appeared.
    public static var immediately: MaquetteReadiness {
        MaquetteReadiness(steps: [])
    }

    /// Ready once the screen has stopped changing for half a second.
    ///
    /// Use this for content that comes in by itself and that the screen shows as it
    /// arrives, such as images. See ``settled(for:)``.
    public static var settled: MaquetteReadiness {
        settled(for: .milliseconds(500))
    }

    /// Ready once a condition holds.
    ///
    /// Maquette checks the condition on the main actor until it returns `true`:
    ///
    /// ```swift
    /// #Maquette("Products", device: .iPhone17Pro, ready: .when { !ProductStore.shared.products.isEmpty }) {
    ///     ProductsView()
    /// }
    /// ```
    ///
    /// - Parameter condition: Returns whether the screen shows what has to be captured.
    public static func when(_ condition: @escaping @MainActor () -> Bool) -> MaquetteReadiness {
        MaquetteReadiness(steps: [.condition { _ in condition() }])
    }

    /// Ready once a condition on the environment holds.
    ///
    /// Use this when the state that the screen loads is reached through the
    /// environment:
    ///
    /// ```swift
    /// #Maquette("Products", device: .iPhone17Pro, ready: .when { !$0.productStore.products.isEmpty }) {
    ///     ProductsView()
    /// }
    /// ```
    ///
    /// - Parameter condition: Returns whether the screen shows what has to be
    ///   captured. It gets the environment that the content of the maquette is placed
    ///   in, so it doesn't see what the content sets on its own subviews.
    public static func when(_ condition: @escaping @MainActor (EnvironmentValues) -> Bool) -> MaquetteReadiness {
        MaquetteReadiness(steps: [.condition(condition)])
    }

    /// Ready once asynchronous work has finished.
    ///
    /// The work starts when the view has appeared:
    ///
    /// ```swift
    /// #Maquette("Products", device: .iPhone17Pro, ready: .after { try await ProductStore.shared.refresh() }) {
    ///     ProductsView()
    /// }
    /// ```
    ///
    /// - Parameter work: What to wait for. An error that it throws ends the export.
    ///   It is cancelled when it takes too long.
    public static func after(_ work: @escaping @MainActor () async throws -> Void) -> MaquetteReadiness {
        MaquetteReadiness(steps: [.work(work)])
    }

    /// Ready once the screen has stopped changing for a duration.
    ///
    /// Maquette compares captures of the screen. A screen that keeps moving, such as
    /// one with a spinner or a blinking cursor, never settles. A screen that stands
    /// still while it loads settles too early: wait for the content first, with
    /// `when(_:)` or ``after(_:)``.
    ///
    /// - Parameter duration: How long the screen has to stay the same.
    public static func settled(for duration: Duration) -> MaquetteReadiness {
        MaquetteReadiness(steps: [.settled(max(.zero, duration))])
    }
}

extension MaquetteReadiness: ExpressibleByArrayLiteral {

    public init(arrayLiteral elements: MaquetteReadiness...) {
        self.init(elements)
    }
}
