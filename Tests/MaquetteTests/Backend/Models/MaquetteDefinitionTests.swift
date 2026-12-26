import SwiftUI
import Testing
@testable import Maquette

@Suite struct MaquetteDefinitionTests {

    @Test func rendersOnceByDefault() {
        let definition = MaquetteDefinition("Login", device: .iPhone17Pro) { Text("Login") }

        #expect(definition.name == "Login")
        #expect(definition.device == .iPhone17Pro)
        #expect(definition.variants == [MaquetteVariant()])
    }

    @Test func combinesTheGivenSettings() {
        let definition = MaquetteDefinition(
            "Login",
            device: .iPhone17Pro,
            colorSchemes: [.light, .dark],
            locales: [Locale(identifier: "nl"), Locale(identifier: "fr")]
        ) {
            Text("Login")
        }

        #expect(definition.variants.count == 4)
    }

    @MainActor
    @Test(.enabled("Needs a host app on iOS: drawHierarchy fails without a window scene") { await canCapture })
    func rendersAtThePixelSizeOfTheDevice() async throws {
        let device = Device.currentPlatformSample
        let definition = MaquetteDefinition("Sample", device: device) { Text("Sample") }

        let frame = try await definition.makeFrame(for: MaquetteVariant(colorScheme: .dark))

        #expect(frame.width == 400)
        #expect(frame.height == 600)
    }
}
