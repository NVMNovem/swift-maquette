import SwiftUI

/// A screen that Maquette can render: a name, a device, the variants to render and
/// the content itself.
///
/// `#Maquette` creates definitions and registers them. Create one by hand to keep an
/// explicit list instead:
///
/// ```swift
/// let login = MaquetteDefinition("Login", device: .iPhone17Pro) {
///     LoginView(state: .error)
/// }
/// try await MaquetteExporter(definitions: [login]).export()
/// ```
public struct MaquetteDefinition: Sendable {

    /// The name of the maquette, such as "Login".
    public var name: String

    /// The device whose screen the content is rendered for.
    public var device: Device

    /// The variants to render.
    public var variants: [MaquetteVariant]

    /// How the content is recorded over time, or `nil` for a still.
    public var animation: MaquetteAnimation?

    private let makeSource: @MainActor (MaquetteVariant) -> any ScreenSource

    /// Creates a definition for any UI framework.
    ///
    /// - Parameter source: Returns what renders the screen in a variant.
    public init(
        _ name: String,
        device: Device,
        variants: [MaquetteVariant],
        animation: MaquetteAnimation? = nil,
        source: @escaping @MainActor (MaquetteVariant) -> any ScreenSource
    ) {
        self.name = name
        self.device = device
        self.variants = variants
        self.animation = animation
        self.makeSource = source
    }

    /// Creates a definition for a SwiftUI view. `#Maquette` takes the same parameters.
    public init<Content: View>(
        _ name: String,
        device: Device,
        colorSchemes: [ColorScheme] = [.light],
        dynamicTypeSizes: [DynamicTypeSize] = [.large],
        locales: [Locale] = [],
        ready readiness: MaquetteReadiness = .immediately,
        delay: Duration = .zero,
        animation: MaquetteAnimation? = nil,
        @ViewBuilder content: @escaping @MainActor () -> Content
    ) {
        self.init(
            name,
            device: device,
            variants: MaquetteVariant.combinations(
                colorSchemes: colorSchemes,
                dynamicTypeSizes: dynamicTypeSizes,
                locales: locales
            ),
            animation: animation
        ) { variant in
            SwiftUIScreenSource(colorScheme: variant.colorScheme, ready: readiness, delay: delay) {
                content().modifier(VariantEnvironmentModifier(variant: variant))
            }
        }
    }

    /// Renders one frame of the content in a variant, at the pixel size of the screen
    /// of ``device``.
    @MainActor
    public func makeFrame(for variant: MaquetteVariant) async throws -> CGImage {
        try await makeSource(variant).makeFrame(for: device)
    }

    /// Renders the frames of an animation of the content in a variant, each at the
    /// pixel size of the screen of ``device``.
    ///
    /// - Parameter receive: Called with every frame and its index, in order. When the
    ///   recording has to start again, it is called again from index 0.
    @MainActor
    public func makeFrames(
        for variant: MaquetteVariant,
        animation: MaquetteAnimation,
        receive: @MainActor (CGImage, Int) async throws -> Void
    ) async throws {
        try await makeSource(variant).makeFrames(for: device, animation: animation, receive: receive)
    }
}

/// Passes the settings of a variant on to a hosted view. The view lives in its own
/// window, so it doesn't inherit them from anywhere.
private struct VariantEnvironmentModifier: ViewModifier {

    let variant: MaquetteVariant

    func body(content: Content) -> some View {
        if let locale = variant.locale {
            content
                .environment(\.dynamicTypeSize, variant.dynamicTypeSize)
                .environment(\.locale, locale)
                .environment(\.layoutDirection, locale.language.characterDirection == .rightToLeft ? .rightToLeft : .leftToRight)
        } else {
            content
                .environment(\.dynamicTypeSize, variant.dynamicTypeSize)
        }
    }
}

/// Every app that uses `#Maquette` refers to `MaquetteDefinition`, and this refers to
/// what exports on launch, so that the linker keeps that part in the app. Nothing
/// calls it: `@used` keeps the compiler from removing it as unused.
@used
private let launchExporterLink: @Sendable () -> Void = {
    MaquetteLaunchExporter.linkBootstrap()
}
