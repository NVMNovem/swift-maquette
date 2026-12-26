import SwiftSyntax
import SwiftSyntaxMacros

/// Implements `#Maquette`.
///
/// The macro turns
///
/// ```swift
/// #Maquette("Login", device: .iPhone17Pro) {
///     LoginView(state: .error)
/// }
/// ```
///
/// into a class with a unique name that inherits from `MaquetteProvider` and returns
/// a `MaquetteDefinition` built from the same arguments. The class is what makes the
/// definition discoverable: `MaquetteRegistry` finds every subclass of
/// `MaquetteProvider` at run time, so no list has to be kept by hand.
public struct MaquetteMacro: DeclarationMacro {

    public static func expansion(
        of node: some FreestandingMacroExpansionSyntax,
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        // The arguments are passed on unchanged. The macro declaration and the
        // initializer of `MaquetteDefinition` take the same parameters, so the
        // compiler has already checked them against that signature.
        //
        // The initializer is written as `.init`, which takes its type from the return
        // type of the property. Spelling it `Maquette.MaquetteDefinition(...)` doesn't
        // compile: in an expression `Maquette` is the macro, not the module.
        var definition = ".init(\(node.arguments.trimmed))"
        if let content = node.trailingClosure {
            definition += " \(content.trimmed)"
        }

        let provider = context.makeUniqueName("Maquette")
        return [
            """
            final class \(provider): Maquette.MaquetteProvider {
                override class var definition: Maquette.MaquetteDefinition? {
                    \(raw: definition)
                }
            }
            """
        ]
    }
}
