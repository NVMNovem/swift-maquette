# ``MaquetteFlows``

Record a scripted flow of your app from a UI test.

## Overview

A flow is a screen that changes because something is tapped or scrolled. A UI test
drives the real app, and a ``MaquetteFlow`` captures the screen between the steps.
The frames land in the same export folder and the same manifest as the screens that
`MaquetteExporter` renders.

MaquetteFlows links XCTest, so add it to a UI test target only. The app itself uses
the library `Maquette`.

See <doc:RecordingAFlow> to get started.

## Topics

### Recording

- <doc:RecordingAFlow>
- ``MaquetteFlow``
- ``MaquetteFlowError``
