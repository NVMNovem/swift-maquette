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

## Installation

### [Swift Package Manager](https://swift.org/package-manager/)

To use Maquette in a Swift package, add it to the dependencies in your `Package.swift`
file and to the target that uses it:

```swift
// swift-tools-version: 6.3

import PackageDescription

let package = Package(
    name: "YOUR_PROJECT_NAME",
    platforms: [
        .iOS(.v18),
        .macOS(.v15),
    ],
    dependencies: [
        .package(url: "https://github.com/NVMNovem/swift-maquette", from: "0.0.1"),
    ],
    targets: [
        .target(
            name: "YOUR_TARGET_NAME",
            dependencies: [
                .product(name: "Maquette", package: "swift-maquette"),
            ]
        ),
    ]
)
```

A package that also supports other platforms can limit the product to the ones that
Maquette runs on:

```swift
.product(name: "Maquette", package: "swift-maquette", condition: .when(platforms: [.iOS, .macOS]))
```

### Xcode

In an Xcode project, choose File > Add Package Dependencies…, paste
`https://github.com/NVMNovem/swift-maquette` in the search field and add the `Maquette`
library to your app target. Add `MaquetteFlows` to a UI test target only, and only when
you record flows.

Maquette contains a macro, so Xcode asks you to trust the package the first time you
build.

## Registering screens

`#Maquette` registers a screen with a name, a device and the variants to render. Write
it at file scope, like `#Preview`, or directly in a type that isn't generic:

```swift
import Maquette

#Maquette("Login", device: .iPhone17Pro, colorSchemes: [.light, .dark], locales: [Locale(identifier: "nl")]) {
    LoginView(state: .error)
}
```

The view shows its state by itself, so a screen with an error or a filled list needs
no test data and no UI test that taps its way there.

## Knowing that Maquette renders the view

A view sometimes shows something that doesn't belong in a mockup, such as a request
for a review or a banner about notifications. Maquette sets the `isMaquette`
environment value to `true` in every view that it renders, so the view only has to
read it:

```swift
import Maquette

struct HomeView: View {

    @Environment(\.isMaquette) private var isMaquette

    var body: some View {
        ProductList()
            .overlay { if !isMaquette { ReviewRequest() } }
    }
}
```

- You never set the value yourself. It is `true` in the content of `#Maquette`, of a
  `MaquetteDefinition` and of a `DeviceMockup`, and `false` everywhere else.
- A flow recorded with `MaquetteFlows` shows the running app, where the value stays
  `false`.

## Waiting for content

A still is captured as soon as the view has appeared. Content that loads after that,
such as products from a server, would be missing. Say with `ready:` when the screen
shows what you want. The view itself doesn't change:

```swift
#Maquette("Products", device: .iPhone17Pro, ready: .when { !ProductStore.shared.products.isEmpty }) {
    ProductsView()
}
```

A `MaquetteReadiness` can wait for four things:

| Readiness | Ready once |
| --- | --- |
| `.when { condition }` | The condition holds. Maquette keeps checking it on the main actor. |
| `.when { environment in condition }` | The same, for state that is reached through the environment. |
| `.after { try await work() }` | The asynchronous work has finished. |
| `.settled`, `.settled(for:)` | The screen didn't change for half a second, or for the duration you pass. |

Give a readiness that several screens share a name, and combine them in an array.
Maquette waits for each in order. This waits for the products, and then for their
images to stop coming in:

```swift
extension MaquetteReadiness {
    static let productsLoaded = MaquetteReadiness.when { !ProductStore.shared.products.isEmpty }
}

#Maquette("Home", device: .iPhone17Pro, ready: [.productsLoaded, .settled]) {
    HomeView()
}
```

- A condition on the environment gets the environment that the content of the
  maquette is placed in. It doesn't see what the content sets on its own subviews.
- `.settled` compares captures of the screen. A screen that keeps moving, such as one
  with a spinner, never settles. A screen that stands still while it loads settles
  too early, so wait for the content first.
- Maquette gives up after 30 seconds, and the export fails with
  `ScreenSourceError.notReady`. A screen that never loads doesn't end up as an empty
  frame that way.

A view can also say it itself, with `maquetteReady(_:)`. Use it when only the view
knows that it is loading:

```swift
ProductList(products)
    .maquetteReady(!products.isEmpty)
```

Put the modifier on a view that is there from the start, not on the content that
appears once loading is done. Outside Maquette it does nothing, so it can stay in the
app.

For a fixed wait, pass a delay. It counts from when the view has appeared and is
ready:

```swift
#Maquette("Home", device: .iPhone17Pro, delay: .seconds(2)) {
    HomeView()
}
```

With an animation, the recording starts once the screen is ready and the delay has
passed.

The package has DocC documentation. In Xcode, choose Product > Build Documentation
and open the article "Waiting for content" for more.

## Exporting to PNG

Launch the app with `MAQUETTE_EXPORT_ON_LAUNCH` set, and Maquette renders every
registered screen in every variant, writes the files and ends the app. The app needs
no test target and no code for it. In a simulator, `simctl` passes a variable on when
its name starts with `SIMCTL_CHILD_`:

```sh
xcodebuild build -scheme MyApp -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
xcrun simctl install booted path/to/MyApp.app

SIMCTL_CHILD_MAQUETTE_EXPORT_ON_LAUNCH=1 \
SIMCTL_CHILD_MAQUETTE_OUTPUT_DIRECTORY="$PWD/Maquettes" \
    xcrun simctl launch --console-pty --terminate-running-process booted com.example.MyApp
```

The command returns when the app has ended. The app prints
`Maquette export finished: …` after an export and `Maquette export failed: …` when
something went wrong. Look for those lines: `simctl` returns status 0 either way.

The folder gets one PNG file per variant and a `manifest.json` that lists them:

```text
Maquettes/
├── manifest.json
└── Login/
    ├── iphone-17-pro_light_large_nl.png
    └── iphone-17-pro_dark_large_nl.png
```

- Without the variable nothing happens: the app starts as always.
- On the command line `xcodebuild` asks to trust a macro package first. Trust it once
  in Xcode, or pass `-skipMacroValidation`.
- A screen is rendered on the platform of its device only. A Mac app leaves iOS
  screens out. Launch a Mac app with the two variables in its own environment,
  without the `SIMCTL_CHILD_` prefix.
- The locale reaches the view through the SwiftUI environment. `Text("Key")` follows
  it. `String(localized:)` without a locale and what the app loads from a server
  follow the language that the app was started in. To get every language right,
  launch the app once per language into the same folder, with the launch argument
  `-AppleLanguages "(nl)"` after the bundle identifier and
  `SIMCTL_CHILD_MAQUETTE_EXPORT_LOCALE=nl`. Each launch then exports the variants in
  that language and adds them to the manifest.
- Without `MAQUETTE_OUTPUT_DIRECTORY` the files go to a `Maquette` folder in the
  temporary directory of the process.
- The screens are found at run time. To keep an explicit list instead, create
  `MaquetteDefinition` values and pass them to `MaquetteExporter(definitions:)`.

### From a test

`MaquetteExporter` can also be called from a test, so that `xcodebuild test` exports:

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

- On iOS the test has to be hosted in an app, because a view can only be captured in
  a process with a window scene. The test target of an app is hosted by default.
- Link Maquette in the app target only, and let the hosted test use it through the
  app. When the test target links the package too, the process can hold two copies of
  it, and screens registered in the app may then not be found.

## Recording animations

Pass an animation to `#Maquette` to record the screen over time, from the moment the
view appears:

```swift
#Maquette("Welcome", device: .iPhone17Pro, animation: MaquetteAnimation(duration: .seconds(2))) {
    WelcomeView() // starts its animation in onAppear
}
```

The export gets a folder of numbered frames, 30 per second unless you ask otherwise,
and the last frame as a still:

```text
Maquettes/
└── Welcome/
    ├── iphone-17-pro_light_large_nl.png
    └── iphone-17-pro_light_large_nl/
        ├── 0001.png
        ├── 0002.png
        └── …
```

- A capture takes longer than a frame lasts, so the animations run in slow motion
  while they are recorded. The frames play back at the normal speed.
- Slow motion only reaches what SwiftUI animates through `withAnimation`. A
  navigation transition, an implicit `.animation(_:value:)`, a `TimelineView` and a
  timer keep their own pace. Record those at the real pace with fewer frames per
  second: `MaquetteAnimation(duration: .seconds(2), framesPerSecond: 12, slowdown: 1)`.
- A recording in which a capture comes too late for its frame starts again, up to
  three times. At the real pace that happens now and then, mostly right after a
  build.

## Recording flows

A flow is a screen that changes because something is tapped or scrolled. Record it
from a UI test with `MaquetteFlows`, a second library in this package. Add it to the
UI test target only:

```swift
import Maquette
import MaquetteFlows
import XCTest

final class LoginFlowTests: XCTestCase {

    @MainActor func testLogin() throws {
        let app = XCUIApplication()
        let flow = try MaquetteFlow("Login", device: .iPhone17Pro)
        flow.launch(app)

        try flow.capture("Start")
        app.buttons["Log in"].tap()
        try flow.record(for: .seconds(1))
        app.swipeUp()
        try flow.capture("Scrolled")

        try flow.finish()
    }
}
```

- The frames are screenshots of the simulator, status bar included, so run the test
  on the device that the flow is for. A screenshot of another size is refused.
- `launch(_:)` starts the app in the variant of the flow: appearance, Dynamic Type
  size and locale.
- The flow lands in the same folder as the other frames, under
  `Login/flow_iphone-17-pro_light_large_en_US/`, and in the same `manifest.json`.
- `launch(_:)` only changes the language when the app is localized in it.
- A screenshot takes about a tenth of a second, so `record(for:)` gives around ten
  frames per second, each with the moment it was taken.
- `tap()` and the other actions return once the app is idle again. The transition
  that a tap starts is over by then, so a flow shows the screens between the steps
  and not the transitions. To show a transition, record the screen as an animation
  at the real pace.
- The status bar shows the real time. Fix it before the run with
  `xcrun simctl status_bar booted override --time 9:41`.

## The manifest

`manifest.json` lists the stills under `frames` and the animations and flows under
`sequences`. Every sequence has a `kind` (`animation` or `flow`), the same device and
variant fields as a still, and its `frames` with a `path`, a `time` in seconds and,
for a named step of a flow, a `label`. An animation also has `framesPerSecond`.

## How it works

- The view is hosted in a `UIHostingController` at the exact screen size and captured
  with `drawHierarchy`, so UIKit-backed views such as `List` and `NavigationStack`
  render as they do on a device.
- `DeviceMockup` puts the frame on the screen mesh of a generated device body in a
  `RealityView`.
- An animation is recorded from one hosted view that stays in its window, with
  `Animation.speed(_:)` set through the root transaction for slow motion.
- `#Maquette` expands to a constant that `@section` and `@used` place in a section of
  the binary of its own, and `MaquetteRegistry` reads that section. The constant holds
  a C function that creates the definition, so no list has to be kept by hand.
- The export on launch starts from `+load` in a small Objective-C library, the only
  code that runs by itself when an app starts. It reads one environment variable and
  does nothing without it.
- Only public API is used.

## Requirements

iOS 18 or macOS 15, or later. Swift 6.3, for `@section` and `@used`.

A view only looks right when its own platform renders it: an iPhone view rendered on
macOS would look like a Mac app. Maquette therefore renders iOS screens in iOS
(simulator, device or Xcode Previews with a simulator destination) and Mac screens on
macOS, and shows a message instead of a wrong image when the two differ. To show an
iOS screen in a Mac app, pass the captured image to `DeviceMockup(_:frame:)`.
