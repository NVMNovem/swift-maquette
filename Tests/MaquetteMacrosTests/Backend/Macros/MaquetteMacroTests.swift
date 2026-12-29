import Testing

// The macro is built for the Mac that compiles the package, so these tests can't be
// built for an iOS destination.
#if canImport(MaquetteMacros)
import MaquetteMacros
import SwiftSyntaxMacroExpansion
import SwiftSyntaxMacrosGenericTestSupport

@Suite struct MaquetteMacroTests {

    // The content closure is copied as it was written, so its body keeps the
    // indentation of the source and not that of the generated class.
    @Test func expandsToAProviderClass() {
        assertExpansion(
            """
            #Maquette("Login", device: .iPhone17Pro) {
                LoginView(state: .error)
            }
            """,
            expandedSource: """
            final class __macro_local_8MaquettefMu_: Maquette.MaquetteProvider {
                override class var definition: Maquette.MaquetteDefinition? {
                    .init("Login", device: .iPhone17Pro) {
                LoginView(state: .error)
                    }
                }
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
            final class __macro_local_8MaquettefMu_: Maquette.MaquetteProvider {
                override class var definition: Maquette.MaquetteDefinition? {
                    .init("Login", device: .iPhone17Pro, colorSchemes: [.light, .dark], locales: [Locale(identifier: "nl")]) {
                LoginView()
                    }
                }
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
            final class __macro_local_8MaquettefMu_: Maquette.MaquetteProvider {
                override class var definition: Maquette.MaquetteDefinition? {
                    .init("Welcome", device: .iPhone17Pro, animation: MaquetteAnimation(duration: .seconds(2))) {
                WelcomeView()
                    }
                }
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
            final class __macro_local_8MaquettefMu_: Maquette.MaquetteProvider {
                override class var definition: Maquette.MaquetteDefinition? {
                    .init("Home", device: .iPhone17Pro, delay: .seconds(2)) {
                HomeView()
                    }
                }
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
            final class __macro_local_8MaquettefMu_: Maquette.MaquetteProvider {
                override class var definition: Maquette.MaquetteDefinition? {
                    .init("Home", device: .iPhone17Pro, ready: [.when {
                                store.isLoaded
                            }, .settled]) {
                HomeView()
                    }
                }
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
            final class __macro_local_8MaquettefMu_: Maquette.MaquetteProvider {
                override class var definition: Maquette.MaquetteDefinition? {
                    .init("Login", device: .iPhone17Pro, content: makeLogin)
                }
            }
            """
        )
    }

    private func assertExpansion(
        _ source: String,
        expandedSource: String,
        sourceLocation: SourceLocation = #_sourceLocation
    ) {
        assertMacroExpansion(
            source,
            expandedSource: expandedSource,
            macroSpecs: ["Maquette": MacroSpec(type: MaquetteMacro.self)],
            failureHandler: { failure in
                Issue.record(Comment(rawValue: failure.message), sourceLocation: sourceLocation)
            }
        )
    }
}
#endif
