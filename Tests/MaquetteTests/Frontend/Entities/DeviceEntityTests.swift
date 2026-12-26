import RealityKit
import Testing
@testable import Maquette

@MainActor
@Suite struct DeviceEntityTests {

    private let upright = simd_quatf(angle: 0, axis: [0, 1, 0])

    /// In a tall view an upright phone is limited by its height.
    @Test func uprightDeviceFitsByHeightInTallView() {
        let device = Device.iPhone17Pro
        let distance = DeviceEntity.fittingDistance(
            for: device, orientation: upright, aspectRatio: 1, fieldOfView: 30, margin: 0
        )
        let expected = Float(device.bodySize.depth / 2) + Float(device.bodySize.height / 2) / tan(15 * Float.pi / 180)
        #expect(abs(distance - expected) < 0.0001)
    }

    /// In a narrow view the width decides, so the camera has to move back.
    @Test func narrowViewMovesCameraBack() {
        let wide = DeviceEntity.fittingDistance(
            for: .iPhone17Pro, orientation: upright, aspectRatio: 1, fieldOfView: 30
        )
        let narrow = DeviceEntity.fittingDistance(
            for: .iPhone17Pro, orientation: upright, aspectRatio: 0.2, fieldOfView: 30
        )
        #expect(narrow > wide)
    }

    @Test func marginMovesCameraBack() {
        let tight = DeviceEntity.fittingDistance(
            for: .iPhone17Pro, orientation: upright, aspectRatio: 1, fieldOfView: 30, margin: 0
        )
        let loose = DeviceEntity.fittingDistance(
            for: .iPhone17Pro, orientation: upright, aspectRatio: 1, fieldOfView: 30, margin: 0.1
        )
        #expect(abs(loose - tight * 1.1) < 0.0001)
    }
}
