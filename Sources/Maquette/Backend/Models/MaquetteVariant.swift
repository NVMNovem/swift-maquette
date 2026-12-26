import SwiftUI

/// One combination of settings that a maquette is rendered in.
public struct MaquetteVariant: Hashable, Sendable {

    /// The appearance: light or dark.
    public var colorScheme: ColorScheme

    /// The Dynamic Type size.
    public var dynamicTypeSize: DynamicTypeSize

    /// The locale, or `nil` for the locale the process runs in.
    public var locale: Locale?

    public init(
        colorScheme: ColorScheme = .light,
        dynamicTypeSize: DynamicTypeSize = .large,
        locale: Locale? = nil
    ) {
        self.colorScheme = colorScheme
        self.dynamicTypeSize = dynamicTypeSize
        self.locale = locale
    }

    /// Every combination of the given settings, with the locale varying slowest and
    /// the appearance fastest.
    ///
    /// - Parameter locales: The locales to combine. When empty, the variants have no
    ///   locale and follow the process.
    public static func combinations(
        colorSchemes: [ColorScheme],
        dynamicTypeSizes: [DynamicTypeSize],
        locales: [Locale]
    ) -> [MaquetteVariant] {
        let locales: [Locale?] = locales.isEmpty ? [nil] : locales
        return locales.flatMap { locale in
            dynamicTypeSizes.flatMap { dynamicTypeSize in
                colorSchemes.map { colorScheme in
                    MaquetteVariant(colorScheme: colorScheme, dynamicTypeSize: dynamicTypeSize, locale: locale)
                }
            }
        }
    }
}

extension MaquetteVariant {

    /// The appearance as it is written in file names and in the manifest.
    public var colorSchemeName: String {
        switch colorScheme {
        case .light: "light"
        case .dark: "dark"
        @unknown default: "unknown"
        }
    }

    /// The Dynamic Type size as it is written in file names and in the manifest.
    public var dynamicTypeSizeName: String {
        switch dynamicTypeSize {
        case .xSmall: "xSmall"
        case .small: "small"
        case .medium: "medium"
        case .large: "large"
        case .xLarge: "xLarge"
        case .xxLarge: "xxLarge"
        case .xxxLarge: "xxxLarge"
        case .accessibility1: "accessibility1"
        case .accessibility2: "accessibility2"
        case .accessibility3: "accessibility3"
        case .accessibility4: "accessibility4"
        case .accessibility5: "accessibility5"
        @unknown default: "unknown"
        }
    }

    /// The identifier of the locale that the variant is rendered in.
    public var localeIdentifier: String {
        (locale ?? .current).identifier
    }
}
