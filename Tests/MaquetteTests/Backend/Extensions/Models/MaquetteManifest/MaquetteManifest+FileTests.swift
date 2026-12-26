import Foundation
import Testing
@testable import Maquette

@Suite struct MaquetteManifestFileTests {

    @Test func readsBackWhatItWrote() throws {
        let directory = Self.makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let manifest = MaquetteManifest(frames: [], sequences: [.sample(name: "Login", kind: .flow)])

        try manifest.write(to: directory)

        #expect(try MaquetteManifest.read(from: directory) == manifest)
    }

    @Test func readsNothingFromAFolderWithoutManifest() throws {
        #expect(try MaquetteManifest.read(from: Self.makeDirectory()) == nil)
    }

    @Test func replacesTheSequenceThatShowsTheSameThing() {
        let animation = MaquetteManifest.FrameSequence.sample(name: "Login", kind: .animation)
        let flow = MaquetteManifest.FrameSequence.sample(name: "Login", kind: .flow)
        var manifest = MaquetteManifest(frames: [], sequences: [flow, animation])
        var recordedAgain = flow
        recordedAgain.frames.removeLast()

        manifest.replace(recordedAgain)

        #expect(manifest.sequences == [animation, recordedAgain])
    }

    private static func makeDirectory() -> URL {
        FileManager.default.temporaryDirectory.appending(path: "maquette-manifest-\(UUID().uuidString)", directoryHint: .isDirectory)
    }
}
