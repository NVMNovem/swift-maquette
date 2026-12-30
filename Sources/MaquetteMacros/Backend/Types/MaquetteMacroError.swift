/// Why `#Maquette` can't be expanded where it is written.
enum MaquetteMacroError: Error, CustomStringConvertible {

    /// The macro is written in a function, a closure or another place that can't
    /// hold a constant with a fixed place in the binary.
    case unsupportedScope

    var description: String {
        switch self {
        case .unsupportedScope:
            "#Maquette has to be written at file scope or directly in a type"
        }
    }
}
