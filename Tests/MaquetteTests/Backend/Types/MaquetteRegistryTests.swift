import SwiftUI
import Testing
@testable import Maquette

#Maquette("Registry sample", device: .iPhone17Pro, colorSchemes: [.light, .dark]) {
    Text("Registry sample")
}

#Maquette("Another registry sample", device: .iPhone17Pro) {
    Text("Another registry sample")
}

@MainActor
@Suite struct MaquetteRegistryTests {

    @Test func findsDefinitionsWrittenWithTheMacro() throws {
        let definitions = MaquetteRegistry.definitions

        let sample = try #require(definitions.first { $0.name == "Registry sample" })
        #expect(sample.device == .iPhone17Pro)
        #expect(sample.variants.map(\.colorScheme) == [.light, .dark])
        #expect(definitions.contains { $0.name == "Another registry sample" })
    }

    @Test func sortsDefinitionsByName() {
        let names = MaquetteRegistry.definitions.map(\.name)

        let another = names.firstIndex(of: "Another registry sample")
        let sample = names.firstIndex(of: "Registry sample")
        #expect(another != nil && sample != nil)
        if let another, let sample {
            #expect(another < sample)
        }
    }
}
