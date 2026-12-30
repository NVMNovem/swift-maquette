import Foundation
import Testing
@testable import Maquette

@MainActor
@Suite struct MaquetteLaunchExporterTests {

    /// `MaquetteBootstrap` looks the class and the method up by these names.
    @Test func isFoundByItsObjectiveCName() throws {
        let exporter: AnyClass = try #require(NSClassFromString("MaquetteLaunchExporter"))

        #expect(exporter === MaquetteLaunchExporter.self)
        #expect(exporter.responds(to: NSSelectorFromString("exportAndExit")))
    }

    @Test func readsTheLanguageOfTheExport() {
        #expect(MaquetteLaunchExporter.locale(from: "nl") == Locale(identifier: "nl"))
        #expect(MaquetteLaunchExporter.locale(from: "") == nil)
        #expect(MaquetteLaunchExporter.locale(from: nil) == nil)
    }

    @Test(.enabled("Needs a host app on iOS: a test bundle without one has no window scene") { await canCapture })
    func findsTheWindowSceneOfTheApp() async throws {
        try await MaquetteLaunchExporter.waitForWindowScene(timeout: .seconds(5))
    }
}
