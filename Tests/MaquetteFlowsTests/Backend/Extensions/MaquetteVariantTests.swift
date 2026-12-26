import Foundation
import Maquette
import Testing
@testable import MaquetteFlows

@Suite struct MaquetteVariantTests {

    @Test func launchesInTheDynamicTypeSizeOfTheVariant() {
        let variant = MaquetteVariant(dynamicTypeSize: .accessibility1)

        #expect(variant.launchArguments == ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM"])
    }

    @Test func launchesInTheLocaleOfTheVariant() {
        let variant = MaquetteVariant(locale: Locale(identifier: "nl_BE"))

        #expect(variant.launchArguments == [
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryL",
            "-AppleLanguages", "(nl-BE)",
            "-AppleLocale", "nl_BE",
        ])
    }
}
