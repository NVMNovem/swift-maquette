# Maquette

Maquette renders real views on 3D device models, so that mockups and App Store
previews come straight from code.

```swift
import Maquette

#Preview {
    DeviceMockup(.iPhone17Pro) {
        LoginView(state: .error)
    }
}
```

## Registering screens

`#Maquette` registers a screen with a name, a device and the variants to render. Write
it at file scope, like `#Preview`:

```swift
import Maquette

#Maquette("Login", device: .iPhone17Pro, colorSchemes: [.light, .dark], locales: [Locale(identifier: "nl")]) {
    LoginView(state: .error)
}
```

The view shows its state by itself, so a screen with an error or a filled list needs
no test data and no UI test that taps its way there.

## Exporting to PNG

`MaquetteExporter` renders every registered screen in every variant. Call it from a
test in the test target of your app:

```swift
import Maquette
import Testing

@Test @MainActor func exportMaquettes() async throws {
    try await MaquetteExporter().export()
}
```

```sh
TEST_RUNNER_MAQUETTE_OUTPUT_DIRECTORY="$PWD/Maquettes" \
    xcodebuild test -scheme MyApp -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

The folder gets one PNG file per variant and a `manifest.json` that lists them:

```text
Maquettes/
├── manifest.json
└── Login/
    ├── iphone-17-pro_light_large_nl.png
    └── iphone-17-pro_dark_large_nl.png
```

- On iOS the test has to be hosted in an app, because a view can only be captured in
  a process with a window scene. The test target of an app is hosted by default.
- Link Maquette in the app target only, and let the hosted test use it through the
  app. When the test target links the package too, the process can hold two copies of
  it, and screens registered in the app may then not be found.
- On the command line `xcodebuild` asks to trust a macro package first. Trust it once
  in Xcode, or pass `-skipMacroValidation`.
- A screen is rendered on the platform of its device only. A test run on macOS leaves
  iOS screens out.
- The locale reaches the view through the SwiftUI environment. `Text("Key")` follows
  it; `String(localized:)` without a locale doesn't.
- Without the environment variable the files go to a `Maquette` folder in the
  temporary directory of the process.
- The screens are found at run time. To keep an explicit list instead, create
  `MaquetteDefinition` values and pass them to `MaquetteExporter(definitions:)`.

## How it works

- The view is hosted in a `UIHostingController` at the exact screen size and captured
  with `drawHierarchy`, so UIKit-backed views such as `List` and `NavigationStack`
  render as they do on a device.
- `DeviceMockup` puts the frame on the screen mesh of a generated device body in a
  `RealityView`.
- `#Maquette` expands to a subclass of `MaquetteProvider`, and `MaquetteRegistry` finds
  those subclasses through the Objective-C runtime.
- Only public API is used.

## Requirements

iOS 18 or macOS 15, or later. Swift 6.2.

A view only looks right when its own platform renders it: an iPhone view rendered on
macOS would look like a Mac app. Maquette therefore renders iOS screens in iOS
(simulator, device or Xcode Previews with a simulator destination) and Mac screens on
macOS, and shows a message instead of a wrong image when the two differ. To show an
iOS screen in a Mac app, pass the captured image to `DeviceMockup(_:frame:)`.
