/// What `#Maquette` writes into the binary for one maquette: a function that creates
/// its definition.
///
/// Every use of `#Maquette` expands to a constant of this type that the compiler
/// places in a section of the binary of its own, with `@section` and `@used`.
/// ``MaquetteRegistry`` reads that section, which is how it finds the maquettes
/// without a list kept by hand. The definition itself is only created when the
/// registry calls the function.
///
/// The function follows the C calling convention, because `@section` only takes a
/// constant: a Swift closure that mentions a global constant or variable of the app
/// doesn't count as one, and a C function does. That is also why the definition is
/// handed back through a pointer, as a C function can't return a Swift value.
///
/// Don't write a record by hand: use the macro, or pass a list of definitions to
/// ``MaquetteExporter``.
///
/// - Parameter definition: Uninitialized memory for one ``MaquetteDefinition``. The
///   function initializes it.
public typealias MaquetteRecord = @MainActor @convention(c) (_ definition: UnsafeMutableRawPointer) -> Void
