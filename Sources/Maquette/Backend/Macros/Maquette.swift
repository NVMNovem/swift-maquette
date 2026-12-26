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
/// Pass an animation to record the screen over time, from the moment the view
/// appears. The export then holds a series of frames instead of one:
///
/// ```swift
/// #Maquette("Welcome", device: .iPhone17Pro, animation: MaquetteAnimation(duration: .seconds(2))) {
///     WelcomeView()
/// }
/// ```
///
/// - Parameters:
///   - name: The name of the maquette. The exported files are grouped by this name.
///   - device: The device whose screen the view is rendered for.
///   - colorSchemes: The appearances to render.
///   - dynamicTypeSizes: The Dynamic Type sizes to render.
///   - locales: The locales to render. Leave this empty to render once, in the locale
///     the process runs in.
///   - animation: How the screen is recorded over time, or `nil` for a still.
///   - content: The view to show on the device screen.
@freestanding(declaration)
public macro Maquette<Content: View>(
    _ name: String,
    device: Device,
    colorSchemes: [ColorScheme] = [.light],
    dynamicTypeSizes: [DynamicTypeSize] = [.large],
    locales: [Locale] = [],
    animation: MaquetteAnimation? = nil,
    @ViewBuilder content: @escaping @MainActor () -> Content
) = #externalMacro(module: "MaquetteMacros", type: "MaquetteMacro")
