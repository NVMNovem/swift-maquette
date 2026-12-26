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
/// The content is rendered by the platform the mockup runs on, at the exact size of
/// the device screen, and then put on the model as a texture. That only gives a
/// correct image on the platform of the device: an iOS view rendered on macOS would
/// look like a Mac app. So when the two differ, the mockup doesn't render the content
/// and shows a message instead. To show an iOS screen on macOS, capture it in iOS and
/// pass the image to ``init(_:frame:yaw:pitch:)``.
///
/// The content follows the color scheme of the environment, so
/// `.preferredColorScheme(.dark)` works as it does on any view.
///
/// The content is a still image: it isn't interactive and doesn't animate.
public struct DeviceMockup<Content: View>: View {

    private let device: Device
    private let yaw: Angle
    private let pitch: Angle
    private let screen: Screen

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.locale) private var locale

    @State private var texture: TextureResource?
    @State private var isModelReady = false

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
        self.screen = .content(content())
    }

    /// Shows a frame that was captured earlier, for example in a simulator.
    ///
    /// - Parameters:
    ///   - device: The device to show.
    ///   - frame: The image to show on the device screen, ideally at the pixel size
    ///     of the screen.
    ///   - yaw: The rotation of the device around its vertical axis.
    ///   - pitch: The rotation of the device around its horizontal axis.
    public init(
        _ device: Device,
        frame: CGImage,
        yaw: Angle = .degrees(-25),
        pitch: Angle = .degrees(8)
    ) where Content == EmptyView {
        self.device = device
        self.yaw = yaw
        self.pitch = pitch
        self.screen = .frame(frame)
    }

    public var body: some View {
        // Read the state here, in `body` itself. SwiftUI only re-evaluates a view for
        // state that its body reads, and a read inside the closures below doesn't
        // count: without these lines a frame that arrives late never reaches `update`.
        let texture = texture
        let isModelReady = isModelReady

        GeometryReader { proxy in
            let size = proxy.size
            RealityView { scene in
                #if os(iOS)
                // iOS defaults to the device camera; a mockup is never augmented reality.
                scene.camera = .virtual
                #endif

                guard let model = try? await DeviceEntity.make(for: device) else { return }
                model.name = Self.modelName
                model.orientation = orientation
                scene.add(model)

                let camera = Self.makeCamera()
                Self.frame(model, with: camera, in: size, for: device)
                scene.add(camera)
                scene.add(Self.makeLight(intensity: 4000, from: [-1, 1.5, 2]))
                scene.add(Self.makeLight(intensity: 1500, from: [1.5, -0.5, 1]))

                // Building the model is asynchronous, so the frame may have arrived in
                // the meantime. Changing state runs `update` again, which shows it.
                self.isModelReady = true
            } update: { scene in
                guard isModelReady, let model = scene.entities.first(where: { $0.name == Self.modelName }) else { return }
                model.orientation = orientation
                if let camera = scene.entities.first(where: { $0.name == Self.cameraName }) {
                    Self.frame(model, with: camera, in: size, for: device)
                }
                if let texture {
                    DeviceEntity.show(texture, on: model)
                }
            }
        }
        .overlay {
            if rendersOnAnotherPlatform {
                VStack(spacing: 4) {
                    Text("This view has to be rendered on its own platform.", tableName: "DeviceMockup", bundle: .module)
                        .font(.headline)
                    Text("Run the mockup there, or pass a captured frame.", tableName: "DeviceMockup", bundle: .module)
                        .font(.subheadline)
                }
                .multilineTextAlignment(.center)
                .padding()
                .background(.regularMaterial, in: .rect(cornerRadius: 12))
                .padding()
            }
        }
        .task(id: CaptureID(device: device, frame: screen.frameID, colorScheme: colorScheme, dynamicTypeSize: dynamicTypeSize, locale: locale)) {
            await capture()
        }
    }

    private var orientation: simd_quatf {
        simd_quatf(angle: Float(pitch.radians), axis: [1, 0, 0])
            * simd_quatf(angle: Float(yaw.radians), axis: [0, 1, 0])
    }

    /// Whether the content belongs to another platform than the one this runs on, so
    /// that rendering it here would give the wrong look.
    private var rendersOnAnotherPlatform: Bool {
        if case .content = screen { device.platform != Device.Platform.current } else { false }
    }

    private func capture() async {
        guard !rendersOnAnotherPlatform else { return }
        do {
            let frame: CGImage
            switch screen {
            case .frame(let image):
                frame = image
            case .content(let content):
                // The hosted view lives in its own window, so the environment values
                // that define a variant are passed on by hand.
                let source = SwiftUIScreenSource(colorScheme: colorScheme) {
                    content
                        .environment(\.dynamicTypeSize, dynamicTypeSize)
                        .environment(\.locale, locale)
                }
                frame = try await source.makeFrame(for: device)
            }
            texture = try await TextureResource(image: frame, options: .init(semantic: .color))
        } catch {
            // Leave the screen black; the model itself is still shown.
        }
    }
}

extension DeviceMockup {

    /// What the screen of the device shows.
    private enum Screen {
        case content(Content)
        case frame(CGImage)

        /// Identifies a frame, so that a new one replaces the texture.
        var frameID: ObjectIdentifier? {
            if case .frame(let image) = self { ObjectIdentifier(image) } else { nil }
        }
    }
}

extension DeviceMockup {

    private static var modelName: String { "maquette.device" }

    private static var cameraName: String { "maquette.camera" }

    /// The vertical field of view of the camera, in degrees.
    private static var fieldOfView: Float { 30 }

    private static func makeCamera() -> Entity {
        let camera = PerspectiveCamera()
        camera.name = cameraName
        camera.camera.fieldOfViewOrientation = .vertical
        camera.camera.fieldOfViewInDegrees = fieldOfView
        camera.camera.near = 0.01
        camera.camera.far = 10
        return camera
    }

    /// Moves the camera so that the device, as it is rotated now, fills the view.
    private static func frame(_ model: Entity, with camera: Entity, in size: CGSize, for device: Device) {
        guard size.width > 0, size.height > 0 else { return }
        let distance = DeviceEntity.fittingDistance(
            for: device,
            orientation: model.orientation,
            aspectRatio: Float(size.width / size.height),
            fieldOfView: fieldOfView
        )
        camera.position = [0, 0, distance]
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
    var frame: ObjectIdentifier?
    var colorScheme: ColorScheme
    var dynamicTypeSize: DynamicTypeSize
    var locale: Locale
}

#if DEBUG
/// A static sample screen. Any SwiftUI view works on a mockup. This one uses
/// `NavigationStack` and `List` on purpose: SwiftUI builds those on UIKit or AppKit
/// internally, which makes them the hardest views to capture correctly.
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

#Preview("Fixed frame, no capture") {
    // Only the 3D model with a generated image on its screen. When this one works
    // and the previews above don't, the problem is in the capture.
    if let frame = makeSampleFrame(for: .iPhone17Pro) {
        DeviceMockup(.iPhone17Pro, frame: frame)
    }
}

/// A two-colour image at the pixel size of the screen of `device`.
private func makeSampleFrame(for device: Device) -> CGImage? {
    let width = Int(device.pixelSize.width)
    let height = Int(device.pixelSize.height)
    guard let context = CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return nil }
    context.setFillColor(red: 0.10, green: 0.45, blue: 0.90, alpha: 1)
    context.fill(CGRect(x: 0, y: 0, width: width, height: height))
    // Core Graphics has its origin at the bottom, so this is the top third.
    context.setFillColor(red: 1, green: 1, blue: 1, alpha: 1)
    context.fill(CGRect(x: 0, y: height * 2 / 3, width: width, height: height / 3))
    return context.makeImage()
}
#endif
