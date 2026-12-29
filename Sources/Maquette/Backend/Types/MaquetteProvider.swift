import Foundation

/// The base class of the classes that `#Maquette` generates.
///
/// Every use of `#Maquette` expands to a subclass that overrides ``definition``.
/// ``MaquetteRegistry`` looks those subclasses up through the Objective-C runtime,
/// which is why this is a class that inherits from `NSObject`. Don't subclass it by
/// hand: use the macro, or pass a list of definitions to ``MaquetteExporter``.
@MainActor
open class MaquetteProvider: NSObject {

    /// The maquette that the subclass registers, or `nil` for this base class.
    open class var definition: MaquetteDefinition? { nil }

    /// Every app that uses `#Maquette` refers to this class, and this refers to what
    /// exports on launch, so that the linker keeps that part in the app. It is
    /// `@objc` so that the compiler doesn't remove it as unused.
    @objc static func linkLaunchExporter() {
        MaquetteLaunchExporter.linkBootstrap()
    }
}
