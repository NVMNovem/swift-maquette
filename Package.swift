// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "swift-maquette",
    // `RealityView` on iOS, `MeshResource(extruding:)` and `TextureResource(image:)`
    // all start at iOS 18 and macOS 15.
    platforms: [
        .iOS(.v18),
        .macOS(.v15),
    ],
    products: [
        .library(name: "Maquette", targets: ["Maquette"]),
    ],
    targets: [
        .target(name: "Maquette"),
        .testTarget(name: "MaquetteTests", dependencies: ["Maquette"]),
    ]
)
