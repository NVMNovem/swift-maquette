import CoreGraphics

/// Something that delivers the pixels shown on a device screen.
///
/// Every UI framework that Maquette supports implements this protocol. The 3D side
/// only ever sees frames and never knows which framework produced them.
@MainActor
public protocol ScreenSource {

    /// Renders one frame at the exact pixel size of the screen of `device`.
    func makeFrame(for device: Device) async throws -> CGImage

    /// Renders the frames of an animation, each at the exact pixel size of the screen
    /// of `device`.
    ///
    /// The default implementation renders a still: it calls ``makeFrame(for:)`` once
    /// and delivers that image for every frame.
    ///
    /// - Parameter receive: Called with every frame and its index, in order. A source
    ///   that has to start a recording again calls it again from index 0, so a frame
    ///   with an index that was delivered before replaces the earlier one.
    func makeFrames(
        for device: Device,
        animation: MaquetteAnimation,
        receive: @MainActor (CGImage, Int) async throws -> Void
    ) async throws
}

extension ScreenSource {

    public func makeFrames(
        for device: Device,
        animation: MaquetteAnimation,
        receive: @MainActor (CGImage, Int) async throws -> Void
    ) async throws {
        let frame = try await makeFrame(for: device)
        for index in 0..<animation.frameCount {
            try await receive(frame, index)
        }
    }
}
