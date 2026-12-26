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

    private let makeSource: @MainActor (MaquetteVariant) -> any ScreenSource

    /// Creates a definition for any UI framework.
    ///
    /// - Parameter source: Returns what renders the screen in a variant.
    public init(
        _ name: String,
        device: Device,
        variants: [MaquetteVariant],
        source: @escaping @MainActor (MaquetteVariant) -> any ScreenSource
    ) {
        self.name = name
        self.device = device
        self.variants = variants
        self.makeSource = source
    }

    /// Creates a definition for a SwiftUI view. `#Maquette` takes the same parameters.
    public init<Content: View>(
        _ name: String,
        device: Device,
        colorSchemes: [ColorScheme] = [.light],
        dynamicTypeSizes: [DynamicTypeSize] = [.large],
        locales: [Locale] = [],
        @ViewBuilder content: @escaping @MainActor () -> Content
    ) {
        self.init(
            name,
            device: device,
            variants: MaquetteVariant.combinations(
                colorSchemes: colorSchemes,
                dynamicTypeSizes: dynamicTypeSizes,
                locales: locales
            )
        ) { variant in
            SwiftUIScreenSource(colorScheme: variant.colorScheme) {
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
