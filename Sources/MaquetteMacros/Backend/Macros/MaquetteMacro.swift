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
/// into a constant with a unique name that holds a `MaquetteRecord`: a function that
/// creates a `MaquetteDefinition` from the same arguments. `@section` places
/// the constant in a section of the binary of its own, and `@used` keeps it there
/// although nothing refers to it. That is what makes the definition discoverable:
/// `MaquetteRegistry` reads the section at run time, so no list has to be kept by
/// hand.
public struct MaquetteMacro: DeclarationMacro {

    /// The segment and the section of the binary that hold the records, in the
    /// spelling of Mach-O. `MaquetteRegistry` reads the same section.
    static let section = "__DATA_CONST,__maquettes"

    public static func expansion(
        of node: some FreestandingMacroExpansionSyntax,
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        // The arguments are passed on unchanged. The macro declaration and the
        // initializer of `MaquetteDefinition` take the same parameters, so the
        // compiler has already checked them against that signature.
        //
        // The initializer is written as `.init`, which takes its type from the constant
        // it is assigned to. Spelling it `Maquette.MaquetteDefinition(...)` doesn't
        // compile: in an expression `Maquette.` is the macro, not the module. Where
        // the expansion does need the type in an expression, it uses a module
        // selector, `Maquette::MaquetteDefinition`.
        var definition = ".init(\(node.arguments.trimmed))"
        if let content = node.trailingClosure {
            definition += " \(content.trimmed)"
        }

        // `@section` only takes a constant, and a closure that captures nothing is
        // one. The record is a C function, so that the content can mention globals
        // of the app. The definition is created when the registry calls the closure.
        let modifiers = try isWrittenInType(context) ? "private nonisolated static" : "private nonisolated"
        let record = context.makeUniqueName("Maquette")
        return [
            """
            @section("\(raw: section)")
            @used
            \(raw: modifiers) let \(record): Maquette.MaquetteRecord = { memory in
                let definition: Maquette.MaquetteDefinition = \(raw: definition)
                memory.initializeMemory(as: Maquette::MaquetteDefinition.self, to: definition)
            }
            """
        ]
    }

    /// Whether the macro is written directly in a type, where the record has to be a
    /// static property. At file scope it is a global constant.
    ///
    /// - Throws: ``MaquetteMacroError/unsupportedScope`` anywhere else: `@section`
    ///   doesn't apply to a local constant.
    private static func isWrittenInType(_ context: some MacroExpansionContext) throws -> Bool {
        guard let scope = context.lexicalContext.first else { return false }

        let isType = scope.is(StructDeclSyntax.self)
            || scope.is(ClassDeclSyntax.self)
            || scope.is(EnumDeclSyntax.self)
            || scope.is(ActorDeclSyntax.self)
            || scope.is(ExtensionDeclSyntax.self)
        guard isType else { throw MaquetteMacroError.unsupportedScope }
        return true
    }
}
