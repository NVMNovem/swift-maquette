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

    /// The distance from the centre of a device at which a camera on the z-axis sees
    /// the whole device, with a small margin around it.
    ///
    /// - Parameters:
    ///   - device: The device to frame.
    ///   - orientation: The rotation of the device.
    ///   - aspectRatio: The width of the view divided by its height.
    ///   - fieldOfView: The vertical field of view of the camera, in degrees.
    ///   - margin: The empty space around the device, as a fraction of the distance.
    static func fittingDistance(
        for device: Device,
        orientation: simd_quatf,
        aspectRatio: Float,
        fieldOfView: Float,
        margin: Float = 0.08
    ) -> Float {
        let half = SIMD3<Float>(
            Float(device.bodySize.width),
            Float(device.bodySize.height),
            Float(device.bodySize.depth)
        ) / 2
        let verticalSlope = tan(fieldOfView * .pi / 360)
        let horizontalSlope = verticalSlope * aspectRatio

        // Every corner of the body has to be inside the view frustum. A corner at
        // depth z is visible when its offset from the axis is at most the slope times
        // its distance to the camera.
        var distance: Float = 0
        for x in [-half.x, half.x] {
            for y in [-half.y, half.y] {
                for z in [-half.z, half.z] {
                    let corner = orientation.act([x, y, z])
                    distance = max(
                        distance,
                        corner.z + abs(corner.y) / verticalSlope,
                        corner.z + abs(corner.x) / horizontalSlope
                    )
                }
            }
        }
        return distance * (1 + margin)
    }
}
