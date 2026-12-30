/// What `#Maquette` writes into the binary for one maquette: a function that creates
/// its definition.
///
/// Every use of `#Maquette` expands to a constant of this type that the compiler
/// places in a section of the binary of its own, with `@section` and `@used`.
/// ``MaquetteRegistry`` reads that section, which is how it finds the maquettes
/// without a list kept by hand. The definition itself is only created when the
/// registry calls the function.
///
/// Don't write a record by hand: use the macro, or pass a list of definitions to
/// ``MaquetteExporter``.
public typealias MaquetteRecord = @MainActor @Sendable () -> MaquetteDefinition
