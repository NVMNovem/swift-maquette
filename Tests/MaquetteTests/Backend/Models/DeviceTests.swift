import CoreGraphics
import Testing
@testable import Maquette

@Suite struct DeviceTests {

    @Test func iPhone17ProPixelSize() {
        #expect(Device.iPhone17Pro.pixelSize == CGSize(width: 1206, height: 2622))
    }

    @Test func iPhone17ProRunsIOS() {
        #expect(Device.iPhone17Pro.platform == .iOS)
    }

    @Test func screenFitsInsideBody() {
        let device = Device.iPhone17Pro
        let screen = device.physicalScreenSize
        #expect(screen.width < device.bodySize.width)
        #expect(screen.height < device.bodySize.height)
    }
}
