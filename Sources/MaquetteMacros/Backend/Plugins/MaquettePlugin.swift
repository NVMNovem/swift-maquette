import SwiftCompilerPlugin
import SwiftSyntaxMacros

/// The compiler plugin that provides the macros of Maquette.
@main
struct MaquettePlugin: CompilerPlugin {

    let providingMacros: [any Macro.Type] = [
        MaquetteMacro.self,
    ]
}
