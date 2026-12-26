import Foundation
import Testing
@testable import Maquette

@Suite struct MaquetteManifestTests {

    @Test func survivesEncodingAndDecoding() throws {
        let manifest = MaquetteManifest(frames: [
            MaquetteManifest.Frame(
                name: "Login",
                device: .iPhone17Pro,
                colorScheme: "dark",
                dynamicTypeSize: "large",
                locale: "nl",
                width: 1206,
                height: 2622,
                path: "Login/iphone-17-pro_dark_large_nl.png"
            ),
        ])

        let data = try JSONEncoder().encode(manifest)
        let decoded = try JSONDecoder().decode(MaquetteManifest.self, from: data)

        #expect(decoded == manifest)
        #expect(decoded.version == MaquetteManifest.currentVersion)
    }

    /// Other tools read the manifest, so the platform is written as plain text.
    @Test func writesThePlatformAsText() throws {
        let data = try JSONEncoder().encode(Device.Platform.iOS)

        #expect(String(decoding: data, as: UTF8.self) == "\"iOS\"")
    }
}
