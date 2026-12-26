import Foundation
import MachO
import ObjectiveC

/// Finds the maquettes that were registered with `#Maquette`.
@MainActor
public enum MaquetteRegistry {

    /// Every maquette in the running process, sorted by name.
    ///
    /// This covers the app, its frameworks and, during a test run, the test bundle.
    /// The definitions are looked up again on every call.
    ///
    /// A definition in a static library is only found when the linker kept the file
    /// it is written in. A file that nothing else refers to can be left out; in that
    /// case pass the definitions to ``MaquetteExporter/init(definitions:)`` yourself.
    public static var definitions: [MaquetteDefinition] {
        var definitions: [MaquetteDefinition] = []
        for index in 0..<_dyld_image_count() {
            guard let image = _dyld_get_image_name(index), !isSystemImage(String(cString: image)) else { continue }

            var count: UInt32 = 0
            guard let names = objc_copyClassNamesForImage(image, &count) else { continue }
            defer { free(names) }

            for name in UnsafeBufferPointer(start: names, count: Int(count)) {
                guard let provider = objc_lookUpClass(name) as? MaquetteProvider.Type,
                      let definition = provider.definition
                else { continue }
                definitions.append(definition)
            }
        }
        return definitions.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    /// Whether an image belongs to the operating system. Those never hold maquettes,
    /// and there are hundreds of them. In a simulator the system images sit inside
    /// the runtime, under the same two folders.
    private static func isSystemImage(_ path: String) -> Bool {
        path.contains("/System/Library/") || path.contains("/usr/lib/")
    }
}
