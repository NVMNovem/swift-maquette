# Recording a flow

Capture the screens of your app between the taps and swipes of a UI test.

## Overview

Create a ``MaquetteFlow`` in a UI test, launch the app through it, and capture the
screen wherever the flow has to show a step:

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

### Run the test on the right device

The frames are screenshots of the simulator or device that the test runs on, status
bar included. Run the test on the device that the flow is for. A screenshot of
another size is refused with ``MaquetteFlowError/deviceMismatch(expected:actual:)``.

On macOS, pass a window of the app as the screen, such as `app.windows.firstMatch`.

### Choose the variant

``MaquetteFlow/launch(_:)`` starts the app in the variant of the flow: its
appearance, Dynamic Type size and locale.

```swift
let variant = MaquetteVariant(colorScheme: .dark, locale: Locale(identifier: "nl_BE"))
let flow = try MaquetteFlow("Login", device: .iPhone17Pro, variant: variant)
flow.launch(app)
```

- The appearance is a setting of the device and stays after the test.
- The language only changes when the app is localized in it.

### Capture steps and movement

``MaquetteFlow/capture(_:)`` adds one frame, with an optional name for the step.
``MaquetteFlow/record(for:)`` captures again and again for a while. Use it for
something that keeps moving by itself, such as a loading animation.

A screenshot takes about a tenth of a second, so a recording gives around ten frames
per second, each with the moment it was taken. It is not a smooth video.

`tap()` and the other actions of a UI test return once the app is idle again. The
transition that a tap starts is over by then, so a flow shows the screens between
the steps and not the transitions. To show a transition, record the screen as an
animation with `MaquetteAnimation` in the library `Maquette`.

### Finish the flow

Call ``MaquetteFlow/finish()`` once, at the end of the test. It adds the flow to
`manifest.json` in the export folder as a frame sequence. A flow without frames
throws ``MaquetteFlowError/empty``.

The frames of the example land under `Login/flow_iphone-17-pro_light_large_en_US/`,
next to the frames that `MaquetteExporter` writes. Recording a flow again replaces
its earlier frames.

### Fix the status bar

The status bar shows the real time. Set it before the run:

```
xcrun simctl status_bar booted override --time 9:41
```
