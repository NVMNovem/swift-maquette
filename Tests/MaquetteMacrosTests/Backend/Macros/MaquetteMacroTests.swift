import Testing

// The macro is built for the Mac that compiles the package, so these tests can't be
// built for an iOS destination.
#if canImport(MaquetteMacros)
import MaquetteMacros
import SwiftSyntaxMacroExpansion
import SwiftSyntaxMacrosGenericTestSupport

@Suite struct MaquetteMacroTests {

    // The content closure is copied as it was written, so its body keeps the
    // indentation of the source and not that of the generated record.
    @Test func expandsToARecordInASection() {
        assertExpansion(
            """
            #Maquette("Login", device: .iPhone17Pro) {
                LoginView(state: .error)
            }
            """,
            expandedSource: """
            @section("__DATA_CONST,__maquettes")
            @used
            private nonisolated let __macro_local_8MaquettefMu_: Maquette.MaquetteRecord = { memory in
                let definition: Maquette.MaquetteDefinition = .init("Login", device: .iPhone17Pro) {
                LoginView(state: .error)
                }
                memory.initializeMemory(as: Maquette::MaquetteDefinition.self, to: definition)
            }
            """
        )
    }

    @Test func passesVariantsOn() {
        assertExpansion(
            """
            #Maquette("Login", device: .iPhone17Pro, colorSchemes: [.light, .dark], locales: [Locale(identifier: "nl")]) {
                LoginView()
            }
            """,
            expandedSource: """
            @section("__DATA_CONST,__maquettes")
            @used
            private nonisolated let __macro_local_8MaquettefMu_: Maquette.MaquetteRecord = { memory in
                let definition: Maquette.MaquetteDefinition = .init("Login", device: .iPhone17Pro, colorSchemes: [.light, .dark], locales: [Locale(identifier: "nl")]) {
                LoginView()
                }
                memory.initializeMemory(as: Maquette::MaquetteDefinition.self, to: definition)
            }
            """
        )
    }

    @Test func passesAnAnimationOn() {
        assertExpansion(
            """
            #Maquette("Welcome", device: .iPhone17Pro, animation: MaquetteAnimation(duration: .seconds(2))) {
                WelcomeView()
            }
            """,
            expandedSource: """
            @section("__DATA_CONST,__maquettes")
            @used
            private nonisolated let __macro_local_8MaquettefMu_: Maquette.MaquetteRecord = { memory in
                let definition: Maquette.MaquetteDefinition = .init("Welcome", device: .iPhone17Pro, animation: MaquetteAnimation(duration: .seconds(2))) {
                WelcomeView()
                }
                memory.initializeMemory(as: Maquette::MaquetteDefinition.self, to: definition)
            }
            """
        )
    }

    @Test func passesADelayOn() {
        assertExpansion(
            """
            #Maquette("Home", device: .iPhone17Pro, delay: .seconds(2)) {
                HomeView()
            }
            """,
            expandedSource: """
            @section("__DATA_CONST,__maquettes")
            @used
            private nonisolated let __macro_local_8MaquettefMu_: Maquette.MaquetteRecord = { memory in
                let definition: Maquette.MaquetteDefinition = .init("Home", device: .iPhone17Pro, delay: .seconds(2)) {
                HomeView()
                }
                memory.initializeMemory(as: Maquette::MaquetteDefinition.self, to: definition)
            }
            """
        )
    }

    @Test func passesAReadinessOn() {
        assertExpansion(
            """
            #Maquette("Home", device: .iPhone17Pro, ready: [.when { store.isLoaded }, .settled]) {
                HomeView()
            }
            """,
            expandedSource: """
            @section("__DATA_CONST,__maquettes")
            @used
            private nonisolated let __macro_local_8MaquettefMu_: Maquette.MaquetteRecord = { memory in
                let definition: Maquette.MaquetteDefinition = .init("Home", device: .iPhone17Pro, ready: [.when {
                            store.isLoaded
                        }, .settled]) {
                HomeView()
                }
                memory.initializeMemory(as: Maquette::MaquetteDefinition.self, to: definition)
            }
            """
        )
    }

    @Test func acceptsContentAsAnArgument() {
        assertExpansion(
            """
            #Maquette("Login", device: .iPhone17Pro, content: makeLogin)
            """,
            expandedSource: """
            @section("__DATA_CONST,__maquettes")
            @used
            private nonisolated let __macro_local_8MaquettefMu_: Maquette.MaquetteRecord = { memory in
                let definition: Maquette.MaquetteDefinition = .init("Login", device: .iPhone17Pro, content: makeLogin)
                memory.initializeMemory(as: Maquette::MaquetteDefinition.self, to: definition)
            }
            """
        )
    }

    @Test func expandsToAStaticRecordInAType() {
        assertExpansion(
            """
            enum Maquettes {
                #Maquette("Login", device: .iPhone17Pro, content: makeLogin)
            }
            """,
            expandedSource: """
            enum Maquettes {
                @section("__DATA_CONST,__maquettes")
                @used
                private nonisolated static let __macro_local_8MaquettefMu_: Maquette.MaquetteRecord = { memory in
                    let definition: Maquette.MaquetteDefinition = .init("Login", device: .iPhone17Pro, content: makeLogin)
                    memory.initializeMemory(as: Maquette::MaquetteDefinition.self, to: definition)
                }
            }
            """
        )
    }

    // A local constant can't be placed in a section.
    @Test func refusesAFunctionBody() {
        assertExpansion(
            """
            func makeMaquettes() {
                #Maquette("Login", device: .iPhone17Pro, content: makeLogin)
            }
            """,
            expandedSource: """
            func makeMaquettes() {
                #Maquette("Login", device: .iPhone17Pro, content: makeLogin)
            }
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "#Maquette has to be written at file scope or directly in a type",
                    line: 2,
                    column: 5
                )
            ]
        )
    }

    private func assertExpansion(
        _ source: String,
        expandedSource: String,
        diagnostics: [DiagnosticSpec] = [],
        sourceLocation: SourceLocation = #_sourceLocation
    ) {
        assertMacroExpansion(
            source,
            expandedSource: expandedSource,
            diagnostics: diagnostics,
            macroSpecs: ["Maquette": MacroSpec(type: MaquetteMacro.self)],
            failureHandler: { failure in
                Issue.record(Comment(rawValue: failure.message), sourceLocation: sourceLocation)
            }
        )
    }
}
#endif
