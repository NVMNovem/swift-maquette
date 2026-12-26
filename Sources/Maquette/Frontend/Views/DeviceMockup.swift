#if canImport(UIKit)
import RealityKit
import SwiftUI

/// Shows a view on the screen of a 3D device.
///
/// ```swift
/// #Preview {
///     DeviceMockup(.iPhone17Pro) {
///         LoginView(state: .error)
///     }
/// }
/// ```
///
/// The content is rendered in real UIKit at the exact size of the device screen and
/// then put on the model as a texture. It follows the color scheme of the
/// environment, so `.preferredColorScheme(.dark)` works as it does on any view.
///
/// The content is a still image: it isn't interactive and doesn't animate.
public struct DeviceMockup<Content: View>: View {

    private let device: Device
    private let yaw: Angle
    private let pitch: Angle
    private let content: Content

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.locale) private var locale

    @State private var texture: TextureResource?

    /// - Parameters:
    ///   - device: The device to show.
    ///   - yaw: The rotation of the device around its vertical axis.
    ///   - pitch: The rotation of the device around its horizontal axis.
    ///   - content: The view to show on the device screen.
    public init(
        _ device: Device,
        yaw: Angle = .degrees(-25),
        pitch: Angle = .degrees(8),
        @ViewBuilder content: () -> Content
    ) {
        self.device = device
        self.yaw = yaw
        self.pitch = pitch
        self.content = content()
    }

    public var body: some View {
        RealityView { scene in
            scene.camera = .virtual

            guard let model = try? await DeviceEntity.make(for: device) else { return }
            model.name = Self.modelName
            model.orientation = orientation
            scene.add(model)
            if let texture {
                DeviceEntity.show(texture, on: model)
            }

            scene.add(Self.makeCamera(for: device))
            scene.add(Self.makeLight(intensity: 4000, from: [-1, 1.5, 2]))
            scene.add(Self.makeLight(intensity: 1500, from: [1.5, -0.5, 1]))
        } update: { scene in
            guard let model = scene.entities.first(where: { $0.name == Self.modelName }) else { return }
            model.orientation = orientation
            if let texture {
                DeviceEntity.show(texture, on: model)
            }
        }
        .task(id: CaptureID(device: device, colorScheme: colorScheme, dynamicTypeSize: dynamicTypeSize, locale: locale)) {
            await capture()
        }
    }

    private var orientation: simd_quatf {
        simd_quatf(angle: Float(pitch.radians), axis: [1, 0, 0])
            * simd_quatf(angle: Float(yaw.radians), axis: [0, 1, 0])
    }

    private func capture() async {
        // The hosted view lives in its own window, so the environment values that
        // define a variant are passed on by hand.
        let source = SwiftUIScreenSource(colorScheme: colorScheme) {
            content
                .environment(\.dynamicTypeSize, dynamicTypeSize)
                .environment(\.locale, locale)
        }
        do {
            let frame = try await source.makeFrame(for: device)
            texture = try await TextureResource(image: frame, options: .init(semantic: .color))
        } catch {
            // Leave the screen black; the model itself is still shown.
        }
    }
}

extension DeviceMockup {

    private static var modelName: String { "maquette.device" }

    /// A camera far enough away to frame the whole device.
    private static func makeCamera(for device: Device) -> Entity {
        let camera = PerspectiveCamera()
        camera.camera.fieldOfViewInDegrees = 30
        camera.camera.near = 0.01
        camera.camera.far = 10
        camera.position = [0, 0, Float(device.bodySize.height) * 2.6]
        return camera
    }

    private static func makeLight(intensity: Float, from position: SIMD3<Float>) -> Entity {
        let light = DirectionalLight()
        light.light.intensity = intensity
        light.look(at: .zero, from: position, relativeTo: nil)
        return light
    }
}

/// Everything that requires a new capture when it changes.
private struct CaptureID: Hashable {
    var device: Device
    var colorScheme: ColorScheme
    var dynamicTypeSize: DynamicTypeSize
    var locale: Locale
}

#if DEBUG
/// A static screen with UIKit-backed views (`NavigationStack`, `List`), to check that
/// the capture draws them correctly.
private struct SampleScreen: View {
    var body: some View {
        NavigationStack {
            List {
                Section("Account") {
                    Label("Profile", systemImage: "person.crop.circle")
                    Label("Notifications", systemImage: "bell")
                    Label("Privacy", systemImage: "hand.raised")
                }
                Section("About") {
                    LabeledContent("Version", value: "1.0")
                }
            }
            .navigationTitle("Settings")
        }
    }
}

#Preview("iPhone 17 Pro") {
    DeviceMockup(.iPhone17Pro) {
        SampleScreen()
    }
}

#Preview("iPhone 17 Pro, dark") {
    DeviceMockup(.iPhone17Pro) {
        SampleScreen()
    }
    .preferredColorScheme(.dark)
}

#Preview("Flat capture") {
    // The same screen without the 3D model, to compare against.
    SampleScreen()
}
#endif
#endif
