#ifndef MAQUETTE_BOOTSTRAP_H
#define MAQUETTE_BOOTSTRAP_H

/// Does nothing. Maquette refers to it so that the linker keeps this library, whose
/// only work happens when it is loaded.
void MaquetteBootstrapLink(void);

#endif
