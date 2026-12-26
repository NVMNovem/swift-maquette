import RealityKit
import SwiftUI

/// Builds the 3D model of a device.
///
/// The proof of concept generates the body from the measurements of the `Device`
/// instead of loading a USDZ file, so that the package ships without model assets.
/// The screen is a separate entity, named ``screenName``, which takes the texture.
@MainActor
enum DeviceEntity {

    static let screenName = "screen"

    static func make(for device: Device) async throws -> Entity {
        let root = Entity()
        root.name = device.name

        let width = device.bodySize.width
        let height = device.bodySize.height
        let depth = device.bodySize.depth

        // Metres per point on the display.
        let (screenWidth, screenHeight) = device.physicalScreenSize
        let metresPerPoint = screenWidth / Double(device.screenSize.width)
        let screenCornerRadius = Double(device.screenCornerRadius) * metresPerPoint
        let bodyCornerRadius = screenCornerRadius + device.bezelWidth

        // Body: a rounded rectangle, extruded along z.
        let outline = Path(
            roundedRect: CGRect(x: -width / 2, y: -height / 2, width: width, height: height),
            cornerRadius: bodyCornerRadius,
            style: .continuous
        )
        var extrusion = MeshResource.ShapeExtrusionOptions()
        extrusion.extrusionMethod = .linear(depth: Float(depth))
        extrusion.chamferRadius = Float(depth * 0.25)
        let bodyMesh = try await MeshResource(extruding: outline, extrusionOptions: extrusion)
        let bodyMaterial = SimpleMaterial(
            color: SimpleMaterial.Color(red: 0.55, green: 0.53, blue: 0.50, alpha: 1),
            roughness: 0.45,
            isMetallic: false
        )
        let body = ModelEntity(mesh: bodyMesh, materials: [bodyMaterial])
        body.name = "body"
        root.addChild(body)

        // Screen: a rounded plane just in front of the body. Black until a frame arrives.
        let screenMesh = MeshResource.generatePlane(
            width: Float(screenWidth),
            height: Float(screenHeight),
            cornerRadius: Float(screenCornerRadius)
        )
        let screen = ModelEntity(mesh: screenMesh, materials: [UnlitMaterial(color: .black)])
        screen.name = screenName
        let front = body.visualBounds(relativeTo: root).max.z
        screen.position = [0, 0, front + 0.0001]
        root.addChild(screen)

        return root
    }

    /// Puts a frame on the screen of a device built by ``make(for:)``.
    static func show(_ texture: TextureResource, on device: Entity) {
        guard let screen = device.findEntity(named: screenName) as? ModelEntity else { return }
        // Unlit: a screen emits its own light and mustn't react to the scene lighting.
        // Without the tone map, so that the colours of the frame arrive unchanged;
        // with it, white is shown as light grey.
        var material = UnlitMaterial(applyPostProcessToneMap: false)
        material.color = .init(tint: .white, texture: .init(texture))
        screen.model?.materials = [material]
    }
}
