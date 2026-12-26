import CoreGraphics

/// Something that delivers the pixels shown on a device screen.
///
/// Every UI framework that Maquette supports implements this protocol. The 3D side
/// only ever sees frames and never knows which framework produced them.
@MainActor
public protocol ScreenSource {

    /// Renders one frame at the exact pixel size of the screen of `device`.
    func makeFrame(for device: Device) async throws -> CGImage
}
