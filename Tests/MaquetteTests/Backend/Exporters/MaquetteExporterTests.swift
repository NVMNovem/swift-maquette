import Foundation
import ImageIO
import SwiftUI
import Testing
@testable import Maquette

@MainActor
@Suite struct MaquetteExporterTests {

    @Test(.enabled("Needs a host app on iOS: drawHierarchy fails without a window scene") { await canCapture })
    func writesAFramePerVariantAndAManifest() async throws {
        let directory = Self.makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let definition = MaquetteDefinition(
            "Sample: screen",
            device: .currentPlatformSample,
            colorSchemes: [.light, .dark],
            locales: [Locale(identifier: "nl")]
        ) {
            Text("Sample")
        }

        let manifest = try await MaquetteExporter(definitions: [definition]).export(to: directory)

        #expect(manifest.frames.map(\.path) == [
            "Sample-screen/sample-device_light_large_nl.png",
            "Sample-screen/sample-device_dark_large_nl.png",
        ])
        #expect(manifest.frames.map(\.colorScheme) == ["light", "dark"])
        for frame in manifest.frames {
            #expect(frame.name == "Sample: screen")
            #expect(frame.locale == "nl")
            #expect(frame.width == 400)
            #expect(frame.height == 600)

            let url = directory.appending(path: frame.path)
            let source = try #require(CGImageSourceCreateWithURL(url as CFURL, nil))
            let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
            #expect(image.width == 400)
            #expect(image.height == 600)
        }

        let data = try Data(contentsOf: directory.appending(path: MaquetteManifest.fileName))
        #expect(try JSONDecoder().decode(MaquetteManifest.self, from: data) == manifest)
    }

    @Test func writesAnAnimationAsNumberedFramesAndAStill() async throws {
        let directory = Self.makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let folder = "Welcome/sample-device_light_large_nl"
        // A frame of an earlier, longer export.
        let stale = directory.appending(path: "\(folder)/0009.png")
        try FileManager.default.createDirectory(at: stale.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data().write(to: stale)

        let manifest = try await MaquetteExporter(definitions: [Self.animatedDefinition]).export(to: directory)

        let sequence = try #require(manifest.sequences.first)
        #expect(manifest.sequences.count == 1)
        #expect(sequence.name == "Welcome")
        #expect(sequence.kind == .animation)
        #expect(sequence.framesPerSecond == 2)
        #expect(sequence.width == 2)
        #expect(sequence.height == 2)
        #expect(sequence.frames.map(\.path) == ["\(folder)/0001.png", "\(folder)/0002.png", "\(folder)/0003.png"])
        #expect(sequence.frames.map(\.time) == [0, 0.5, 1])
        for frame in sequence.frames {
            #expect(FileManager.default.fileExists(atPath: directory.appending(path: frame.path).path))
        }
        #expect(!FileManager.default.fileExists(atPath: stale.path))

        // A reader that only knows stills finds the end of the animation.
        #expect(manifest.frames.map(\.path) == ["\(folder).png"])
        #expect(FileManager.default.fileExists(atPath: directory.appending(path: "\(folder).png").path))
    }

    /// The UI tests write their flows to the same folder, in another process.
    @Test func keepsRecordedFlowsInTheManifest() async throws {
        let directory = Self.makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let flow = MaquetteManifest.FrameSequence.sample(name: "Login", kind: .flow)
        let removed = MaquetteManifest.FrameSequence.sample(name: "Removed", kind: .animation)
        try MaquetteManifest(frames: [], sequences: [flow, removed]).write(to: directory)

        let manifest = try await MaquetteExporter(definitions: [Self.animatedDefinition]).export(to: directory)

        #expect(manifest.sequences.map(\.name) == ["Welcome", "Login"])
        #expect(manifest.sequences.last == flow)
    }

    @Test func exportsOnlyTheVariantsInTheLanguageOfTheExporter() async throws {
        let directory = Self.makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let definition = Self.stillDefinition(locales: ["nl", "en_BE", "fr"])

        let manifest = try await MaquetteExporter(definitions: [definition], locale: Locale(identifier: "en"))
            .export(to: directory)

        #expect(manifest.frames.map(\.locale) == ["en_BE"])
        #expect(manifest.sequences.map(\.locale) == ["en_BE"])
    }

    @Test func alwaysExportsAVariantThatFollowsTheProcess() async throws {
        let directory = Self.makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let definition = Self.stillDefinition(locales: [nil])

        let manifest = try await MaquetteExporter(definitions: [definition], locale: Locale(identifier: "ja"))
            .export(to: directory)

        #expect(manifest.frames.map(\.locale) == [Locale.current.identifier])
    }

    @Test func addsAnExportOfOneLanguageToTheOthers() async throws {
        let directory = Self.makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let definition = Self.stillDefinition(locales: ["nl", "en"])

        for language in ["nl", "en", "en"] {
            try await MaquetteExporter(definitions: [definition], locale: Locale(identifier: language))
                .export(to: directory)
        }

        let manifest = try #require(try MaquetteManifest.read(from: directory))
        #expect(manifest.frames.map(\.locale) == ["nl", "en"])
        #expect(manifest.sequences.map(\.locale) == ["nl", "en"])
    }

    @Test func replacesTheManifestWithoutALanguage() async throws {
        let directory = Self.makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        try await MaquetteExporter(definitions: [Self.stillDefinition(locales: ["nl", "en"])]).export(to: directory)
        let manifest = try await MaquetteExporter(definitions: [Self.stillDefinition(locales: ["fr"])]).export(to: directory)

        #expect(manifest.frames.map(\.locale) == ["fr"])
    }

    /// An iOS view rendered on macOS would look like a Mac app, so it isn't rendered.
    @Test func leavesOutMaquettesForAnotherPlatform() async throws {
        let directory = Self.makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let definition = MaquetteDefinition("Elsewhere", device: .otherPlatformSample) { Text("Elsewhere") }

        let manifest = try await MaquetteExporter(definitions: [definition]).export(to: directory)

        #expect(manifest.frames.isEmpty)
        #expect(FileManager.default.fileExists(atPath: directory.appending(path: MaquetteManifest.fileName).path))
    }

    @Test func refusesTwoFramesWithTheSameFile() async {
        let directory = Self.makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let definitions = [
            MaquetteDefinition("Login", device: .currentPlatformSample) { Text("One") },
            MaquetteDefinition("Login", device: .currentPlatformSample) { Text("Two") },
        ]

        await #expect(throws: MaquetteExportError.self) {
            try await MaquetteExporter(definitions: definitions).export(to: directory)
        }
    }

    @Test func makesNamesSafeForFiles() {
        #expect(MaquetteExporter.fileName(for: "iPhone 17 Pro") == "iPhone-17-Pro")
        #expect(MaquetteExporter.fileName(for: "Login / error: empty") == "Login-error-empty")
        #expect(MaquetteExporter.fileName(for: "en_US") == "en_US")
        #expect(MaquetteExporter.fileName(for: "../..") == "untitled")
    }

    /// An animation of a source that needs no window, so that the export runs
    /// without a host app.
    private static var animatedDefinition: MaquetteDefinition {
        MaquetteDefinition(
            "Welcome",
            device: .currentPlatformSample,
            variants: [MaquetteVariant(locale: Locale(identifier: "nl"))],
            animation: MaquetteAnimation(duration: .seconds(1), framesPerSecond: 2)
        ) { _ in
            StillSource()
        }
    }

    /// A maquette that needs no capture, with a variant per locale. `nil` is a
    /// variant that follows the process.
    private static func stillDefinition(locales: [String?]) -> MaquetteDefinition {
        MaquetteDefinition(
            "Welcome",
            device: .currentPlatformSample,
            variants: locales.map { MaquetteVariant(locale: $0.map(Locale.init(identifier:))) },
            animation: MaquetteAnimation(duration: .seconds(1), framesPerSecond: 2)
        ) { _ in
            StillSource()
        }
    }

    private static func makeDirectory() -> URL {
        FileManager.default.temporaryDirectory.appending(path: "maquette-export-\(UUID().uuidString)", directoryHint: .isDirectory)
    }
}
