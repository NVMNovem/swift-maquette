@testable import Maquette

extension MaquetteManifest.FrameSequence {

    /// A sequence of two frames for the device that the tests run on.
    static func sample(name: String, kind: Kind) -> MaquetteManifest.FrameSequence {
        MaquetteManifest.FrameSequence(
            name: name,
            kind: kind,
            device: .currentPlatformSample,
            colorScheme: "light",
            dynamicTypeSize: "large",
            locale: "nl",
            width: 400,
            height: 600,
            framesPerSecond: kind == .animation ? 30 : nil,
            frames: [
                MaquetteManifest.TimedFrame(path: "\(name)/0001.png", time: 0, label: kind == .flow ? "Start" : nil),
                MaquetteManifest.TimedFrame(path: "\(name)/0002.png", time: 0.5),
            ]
        )
    }
}
