import SwiftUI

/// Registers a view as a maquette: a screen with a name, a device and the variants it
/// has to be rendered in.
///
/// ```swift
/// #Maquette("Login", device: .iPhone17Pro, colorSchemes: [.light, .dark]) {
///     LoginView(state: .error)
/// }
/// ```
///
/// Write the macro at file scope, like `#Preview`. Nothing is rendered where it is
/// written: the macro only registers the definition. ``MaquetteRegistry`` finds every
/// definition in the running process, and ``MaquetteExporter`` renders them to PNG
/// files.
///
/// The content has to show the wanted state by itself, for example through an
/// initializer parameter. Nothing can be tapped before the frame is captured.
///
/// - Parameters:
///   - name: The name of the maquette. The exported files are grouped by this name.
///   - device: The device whose screen the view is rendered for.
///   - colorSchemes: The appearances to render.
///   - dynamicTypeSizes: The Dynamic Type sizes to render.
///   - locales: The locales to render. Leave this empty to render once, in the locale
///     the process runs in.
///   - content: The view to show on the device screen.
@freestanding(declaration)
public macro Maquette<Content: View>(
    _ name: String,
    device: Device,
    colorSchemes: [ColorScheme] = [.light],
    dynamicTypeSizes: [DynamicTypeSize] = [.large],
    locales: [Locale] = [],
    @ViewBuilder content: @escaping @MainActor () -> Content
) = #externalMacro(module: "MaquetteMacros", type: "MaquetteMacro")
