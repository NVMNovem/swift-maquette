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

    private static func makeDirectory() -> URL {
        FileManager.default.temporaryDirectory.appending(path: "maquette-export-\(UUID().uuidString)", directoryHint: .isDirectory)
    }
}
