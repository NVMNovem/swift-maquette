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
/// Write the macro at file scope, like `#Preview`, or directly in a type that isn't
/// generic. It can't be written in a function. Nothing is rendered where it is
/// written: the macro only registers the definition. ``MaquetteRegistry`` finds every
/// definition in the running process, and ``MaquetteExporter`` renders them to PNG
/// files.
///
/// The content has to show the wanted state by itself, for example through an
/// initializer parameter. Nothing can be tapped before the frame is captured.
///
/// The frame is captured as soon as the view has appeared. For content that loads
/// after that, say when the screen is ready. See ``MaquetteReadiness`` for what it
/// can wait for:
///
/// ```swift
/// #Maquette("Home", device: .iPhone17Pro, ready: .when { !ProductStore.shared.products.isEmpty }) {
///     HomeView()
/// }
/// ```
///
/// The content reads `true` from the `isMaquette` environment value, without setting
/// it: use it to leave out what doesn't belong in a mockup.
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
///   - ready: When the screen shows what has to be captured.
///   - delay: How long to wait before the capture, or before the recording of an
///     animation starts. The time counts from when the view has appeared and is
///     ready.
///   - animation: How the screen is recorded over time, or `nil` for a still.
///   - content: The view to show on the device screen.
@freestanding(declaration)
public macro Maquette<Content: View>(
    _ name: String,
    device: Device,
    colorSchemes: [ColorScheme] = [.light],
    dynamicTypeSizes: [DynamicTypeSize] = [.large],
    locales: [Locale] = [],
    ready: MaquetteReadiness = .immediately,
    delay: Duration = .zero,
    animation: MaquetteAnimation? = nil,
    @ViewBuilder content: @escaping @MainActor () -> Content
) = #externalMacro(module: "MaquetteMacros", type: "MaquetteMacro")
