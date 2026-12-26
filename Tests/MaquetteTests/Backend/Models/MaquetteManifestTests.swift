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

    @Test func keepsSequencesThroughEncodingAndDecoding() throws {
        let manifest = MaquetteManifest(frames: [], sequences: [.sample(name: "Welcome", kind: .animation)])

        let data = try JSONEncoder().encode(manifest)

        #expect(try JSONDecoder().decode(MaquetteManifest.self, from: data) == manifest)
    }

    /// A manifest from before frame sequences existed has no `sequences` key.
    @Test func readsAManifestWithoutSequences() throws {
        let json = #"{"version": 1, "frames": []}"#

        let manifest = try JSONDecoder().decode(MaquetteManifest.self, from: Data(json.utf8))

        #expect(manifest.sequences.isEmpty)
    }

    /// Previews Builder refuses a manifest with a version it doesn't know, and frame
    /// sequences were added in a way that an older reader can ignore.
    @Test func keepsTheVersionThatOlderReadersAccept() {
        #expect(MaquetteManifest.currentVersion == 1)
    }

    @Test func matchesASequenceOnNameKindDeviceAndVariant() {
        let sequence = MaquetteManifest.FrameSequence.sample(name: "Login", kind: .flow)
        var longer = sequence
        longer.frames.append(MaquetteManifest.TimedFrame(path: "Login/extra.png", time: 9))
        var dark = sequence
        dark.colorScheme = "dark"

        #expect(sequence.matches(longer))
        #expect(!sequence.matches(dark))
        #expect(!sequence.matches(.sample(name: "Login", kind: .animation)))
        #expect(!sequence.matches(.sample(name: "Settings", kind: .flow)))
    }

    /// Other tools read the manifest, so the platform is written as plain text.
    @Test func writesThePlatformAsText() throws {
        let data = try JSONEncoder().encode(Device.Platform.iOS)

        #expect(String(decoding: data, as: UTF8.self) == "\"iOS\"")
    }
}
