import Maquette
import SwiftUI

extension MaquetteVariant {

    /// The launch arguments that make an app start in the Dynamic Type size and the
    /// locale of the variant. The appearance is a setting of the device and has no
    /// launch argument.
    public var launchArguments: [String] {
        var arguments = ["-UIPreferredContentSizeCategoryName", contentSizeCategoryName]
        if let locale {
            let language = locale.identifier.replacingOccurrences(of: "_", with: "-")
            arguments += ["-AppleLanguages", "(\(language))", "-AppleLocale", locale.identifier]
        }
        return arguments
    }

    /// The name of the content size category that UIKit uses for the Dynamic Type
    /// size.
    var contentSizeCategoryName: String {
        switch dynamicTypeSize {
        case .xSmall: "UICTContentSizeCategoryXS"
        case .small: "UICTContentSizeCategoryS"
        case .medium: "UICTContentSizeCategoryM"
        case .large: "UICTContentSizeCategoryL"
        case .xLarge: "UICTContentSizeCategoryXL"
        case .xxLarge: "UICTContentSizeCategoryXXL"
        case .xxxLarge: "UICTContentSizeCategoryXXXL"
        case .accessibility1: "UICTContentSizeCategoryAccessibilityM"
        case .accessibility2: "UICTContentSizeCategoryAccessibilityL"
        case .accessibility3: "UICTContentSizeCategoryAccessibilityXL"
        case .accessibility4: "UICTContentSizeCategoryAccessibilityXXL"
        case .accessibility5: "UICTContentSizeCategoryAccessibilityXXXL"
        @unknown default: "UICTContentSizeCategoryL"
        }
    }
}
