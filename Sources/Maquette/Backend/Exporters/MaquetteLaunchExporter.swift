import Foundation
import MaquetteBootstrap
#if canImport(UIKit)
import UIKit
#endif

/// Exports every registered maquette when the app was launched for it, and then ends
/// the app.
///
/// Launch the app with ``MaquetteExporter/exportOnLaunchVariable`` set, and Maquette
/// does the rest: no test target and no code in the app. The `MaquetteBootstrap`
/// library notices the variable when the app starts and calls ``exportAndExit()``
/// once the app has finished launching. It finds this class by its Objective-C
/// name, so that name has to stay.
@MainActor
@objc(MaquetteLaunchExporter)
final class MaquetteLaunchExporter: NSObject {

    /// Exports to ``MaquetteExporter/defaultDirectory`` and ends the process: with
    /// status 0 after an export, and with status 1 and a message on standard error
    /// when it failed.
    @objc static func exportAndExit() {
        Task { @MainActor in
            do {
                try await waitForWindowScene(timeout: sceneTimeout)
                let manifest = try await MaquetteExporter(locale: exportLocale).export()
                let directory = MaquetteExporter.defaultDirectory.path(percentEncoded: false)
                print("Maquette export finished: \(manifest.frames.count) frames in \(directory)")
                exit(EXIT_SUCCESS)
            } catch {
                FileHandle.standardError.write(Data("Maquette export failed: \(error)\n".utf8))
                exit(EXIT_FAILURE)
            }
        }
    }

    /// The language to limit the export to, from
    /// ``MaquetteExporter/exportLocaleVariable``, or `nil` to export every variant.
    static var exportLocale: Locale? {
        locale(from: ProcessInfo.processInfo.environment[MaquetteExporter.exportLocaleVariable])
    }

    static func locale(from value: String?) -> Locale? {
        guard let value, !value.isEmpty else { return nil }
        return Locale(identifier: value)
    }

    /// Waits until the app has a window scene. On iOS a view can only be captured in
    /// a window that belongs to a scene, and the scene connects after the app has
    /// finished launching.
    static func waitForWindowScene(timeout: Duration) async throws {
        #if canImport(UIKit)
        let clock = ContinuousClock()
        let deadline = clock.now + timeout
        while !hasActiveWindowScene {
            guard clock.now < deadline else {
                throw MaquetteExportError.noWindowScene
            }
            try await Task.sleep(for: .milliseconds(50))
        }
        #endif
    }

    #if canImport(UIKit)
    private static var hasActiveWindowScene: Bool {
        UIApplication.shared.connectedScenes.contains { $0 is UIWindowScene && $0.activationState == .foregroundActive }
    }
    #endif

    private static var sceneTimeout: Duration { .seconds(30) }

    /// Keeps the linker from leaving `MaquetteBootstrap` out of the app: nothing
    /// else refers to that library.
    @objc nonisolated static func linkBootstrap() {
        MaquetteBootstrapLink()
    }
}
