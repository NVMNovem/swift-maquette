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

## Status

Proof of concept (milestone 1): one generated iPhone body with a static SwiftUI view
as its screen texture.

- The view is hosted in a `UIHostingController` at the exact screen size and captured
  with `drawHierarchy`, so UIKit-backed views such as `List` and `NavigationStack`
  render as they do on a device.
- The frame is put on the screen mesh in a `RealityView`.
- Only public API is used.

## Requirements

iOS 18 or later, Swift 6.2.
