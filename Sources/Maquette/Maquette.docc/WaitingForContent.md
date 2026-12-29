# Waiting for content

Capture a screen once it shows what it loads, without changing the view.

## Overview

A still is captured as soon as the view has appeared. Content that loads after that,
such as products from a server, would be missing from the frame. Say with `ready:`
when the screen shows what you want:

```swift
#Maquette("Products", device: .iPhone17Pro, ready: .when { !ProductStore.shared.products.isEmpty }) {
    ProductsView()
}
```

The content of the maquette stays the view of your app. Nothing has to be wrapped
around it, and the view doesn't have to know about Maquette.

### Choose what to wait for

A ``MaquetteReadiness`` can wait for four things:

| Readiness | Ready once |
| --- | --- |
| `.when { condition }` | The condition holds. Maquette keeps checking it on the main actor. |
| `.when { environment in condition }` | The same, for state that is reached through the environment. |
| `.after { try await work() }` | The asynchronous work has finished. |
| `.settled`, `.settled(for:)` | The screen didn't change for half a second, or for the duration you pass. |

Leave `ready:` out, or pass ``MaquetteReadiness/immediately``, to capture as soon as
the view has appeared.

### Share a readiness between screens

Give a readiness that several screens need a name, the way you would add a colour
or a style:

```swift
extension MaquetteReadiness {
    static let productsLoaded = MaquetteReadiness.when { !ProductStore.shared.products.isEmpty }
}

#Maquette("Home", device: .iPhone17Pro, ready: .productsLoaded) {
    HomeView()
}

#Maquette("Collections", device: .iPhone17Pro, ready: .productsLoaded) {
    CollectionsView()
}
```

### Wait for several things

An array waits for each readiness in order. This waits for the products, and then
for their images to stop coming in:

```swift
#Maquette("Home", device: .iPhone17Pro, ready: [.productsLoaded, .settled]) {
    HomeView()
}
```

### Read state from the environment

When the screen reaches its state through the environment, use the condition that
gets the environment:

```swift
#Maquette("Products", device: .iPhone17Pro, ready: .when { !$0.productStore.products.isEmpty }) {
    ProductsView()
}
```

The condition gets the environment that the content of the maquette is placed in.
It doesn't see what the content sets on its own subviews.

### Know what settled means

``MaquetteReadiness/settled`` compares captures of the screen.

- A screen that keeps moving, such as one with a spinner or a blinking cursor, never
  settles.
- A screen that stands still while it loads settles too early. Wait for the content
  first, and for the screen to settle after that.

### Let a view say it itself

When only a view knows that it is loading, it can hold back the capture with
`maquetteReady(_:)`:

```swift
ProductList(products)
    .maquetteReady(!products.isEmpty)
```

Put the modifier on a view that is there from the start, not on the content that
appears once loading is done. Outside Maquette it does nothing, so it can stay in
the app. Maquette waits for these views and for the readiness of the maquette.

### Wait a fixed time

Pass a delay to wait a fixed time. It counts from when the view has appeared and is
ready:

```swift
#Maquette("Home", device: .iPhone17Pro, delay: .seconds(2)) {
    HomeView()
}
```

### When a screen never becomes ready

Maquette gives up after 30 seconds, and the export fails with
``ScreenSourceError/notReady(timeout:)``. A screen that never loads doesn't end up as
an empty frame that way.

Work that you pass to ``MaquetteReadiness/after(_:)`` is cancelled at that moment.
Work that ignores cancellation keeps the export waiting until it ends.

With an animation, the recording starts once the screen is ready and the delay has
passed.
