# ``Maquette``

Render real views on device mockups, straight from your code.

## Overview

Maquette shows a view on the screen of a device, at the exact size of that screen.
You decide in code which view is shown in which state, so a mockup or an App Store
preview comes out the same every time.

Register a screen at file scope, like `#Preview`:

```swift
import Maquette

#Maquette("Login", device: .iPhone17Pro, colorSchemes: [.light, .dark]) {
    LoginView(state: .error)
}
```

``MaquetteExporter`` then renders every registered screen in every variant to PNG
files, with a manifest that describes them. To look at a screen on a device while
you work, put it in a ``DeviceMockup`` inside a `#Preview`.

A screen that loads its content after it appears says when it is ready. See
<doc:WaitingForContent>.

## Topics

### Registering screens

- ``Maquette(_:device:colorSchemes:dynamicTypeSizes:locales:ready:delay:animation:content:)``
- ``MaquetteDefinition``
- ``MaquetteVariant``
- ``Device``

### Waiting for content

- <doc:WaitingForContent>
- ``MaquetteReadiness``

### Recording animations

- ``MaquetteAnimation``

### Exporting

- ``MaquetteExporter``
- ``MaquetteManifest``
- ``MaquetteExportError``
- ``MaquetteRegistry``
- ``MaquetteProvider``

### Showing a device

- ``DeviceMockup``

### Rendering

- ``ScreenSource``
- ``SwiftUIScreenSource``
- ``ScreenSourceError``
