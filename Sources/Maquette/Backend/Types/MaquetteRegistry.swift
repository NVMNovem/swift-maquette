import Foundation
import MachO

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
            guard let header = _dyld_get_image_header(index) else { continue }
            for record in records(in: header) {
                definitions.append(definition(from: record))
            }
        }
        return definitions.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    /// The records that `#Maquette` wrote into one loaded image, such as the app or
    /// a framework.
    private static func records(in header: UnsafePointer<mach_header>) -> [MaquetteRecord] {
        // The images of the operating system sit in the shared cache. Those never
        // hold maquettes, and there are hundreds of them.
        guard header.pointee.flags & MH_DYLIB_IN_CACHE == 0 else { return [] }

        // Every platform that Maquette supports is 64-bit.
        let header = UnsafeRawPointer(header).assumingMemoryBound(to: mach_header_64.self)
        var size: UInt = 0
        guard let start = getsectiondata(header, segmentName, sectionName, &size) else { return [] }

        let count = Int(size) / MemoryLayout<MaquetteRecord>.stride
        return start.withMemoryRebound(to: MaquetteRecord.self, capacity: count) { records in
            Array(UnsafeBufferPointer(start: records, count: count))
        }
    }

    /// Calls a record, which creates the definition in the memory it is given.
    private static func definition(from record: MaquetteRecord) -> MaquetteDefinition {
        let definition = UnsafeMutablePointer<MaquetteDefinition>.allocate(capacity: 1)
        defer { definition.deallocate() }

        record(definition)
        return definition.move()
    }

    // The segment and the section that `MaquetteMacro` places the records in. The
    // macro is built as a separate program, so it spells the same two names itself.
    private static var segmentName: String { "__DATA_CONST" }
    private static var sectionName: String { "__maquettes" }
}
