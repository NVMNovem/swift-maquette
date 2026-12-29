// swift-tools-version: 6.2

import CompilerPluginSupport
import PackageDescription

let package = Package(
    name: "swift-maquette",
    defaultLocalization: "en",
    // `RealityView` on iOS, `MeshResource(extruding:)` and `TextureResource(image:)`
    // all start at iOS 18 and macOS 15.
    platforms: [
        .iOS(.v18),
        .macOS(.v15),
    ],
    products: [
        .library(name: "Maquette", targets: ["Maquette"]),
        // For UI test targets only: it links XCTest.
        .library(name: "MaquetteFlows", targets: ["MaquetteFlows"]),
    ],
    dependencies: [
        .package(url: "https://github.com/swiftlang/swift-syntax.git", "602.0.0"..<"605.0.0"),
    ],
    targets: [
        .macro(
            name: "MaquetteMacros",
            dependencies: [
                .product(name: "SwiftCompilerPlugin", package: "swift-syntax"),
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
            ]
        ),
        // Objective-C: starts the export when the app is launched for it.
        .target(name: "MaquetteBootstrap"),
        .target(
            name: "Maquette",
            dependencies: ["MaquetteBootstrap", "MaquetteMacros"],
            resources: [.process("Resources")]
        ),
        .target(name: "MaquetteFlows", dependencies: ["Maquette"]),
        .testTarget(name: "MaquetteTests", dependencies: ["Maquette"]),
        .testTarget(name: "MaquetteFlowsTests", dependencies: ["MaquetteFlows"]),
        .testTarget(
            name: "MaquetteMacrosTests",
            dependencies: [
                "MaquetteMacros",
                .product(name: "SwiftSyntaxMacroExpansion", package: "swift-syntax"),
                .product(name: "SwiftSyntaxMacrosGenericTestSupport", package: "swift-syntax"),
            ]
        ),
    ]
)
