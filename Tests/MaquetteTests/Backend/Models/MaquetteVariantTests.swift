import Foundation
import SwiftUI
import Testing
@testable import Maquette

@Suite struct MaquetteVariantTests {

    @Test func combinesEverySetting() {
        let variants = MaquetteVariant.combinations(
            colorSchemes: [.light, .dark],
            dynamicTypeSizes: [.large, .accessibility1],
            locales: [Locale(identifier: "nl"), Locale(identifier: "fr")]
        )

        #expect(variants.count == 8)
        #expect(Set(variants).count == 8)
        // The locale varies slowest, the appearance fastest.
        #expect(variants[0] == MaquetteVariant(colorScheme: .light, dynamicTypeSize: .large, locale: Locale(identifier: "nl")))
        #expect(variants[1] == MaquetteVariant(colorScheme: .dark, dynamicTypeSize: .large, locale: Locale(identifier: "nl")))
        #expect(variants[7] == MaquetteVariant(colorScheme: .dark, dynamicTypeSize: .accessibility1, locale: Locale(identifier: "fr")))
    }

    @Test func noLocalesFollowsTheProcess() {
        let variants = MaquetteVariant.combinations(colorSchemes: [.light], dynamicTypeSizes: [.large], locales: [])

        #expect(variants == [MaquetteVariant()])
        #expect(variants[0].locale == nil)
        #expect(variants[0].localeIdentifier == Locale.current.identifier)
    }

    @Test func namesSettings() {
        let variant = MaquetteVariant(colorScheme: .dark, dynamicTypeSize: .accessibility3, locale: Locale(identifier: "nl"))

        #expect(variant.colorSchemeName == "dark")
        #expect(variant.dynamicTypeSizeName == "accessibility3")
        #expect(variant.localeIdentifier == "nl")
    }
}
