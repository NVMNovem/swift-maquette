/// An error thrown while capturing a frame.
public enum ScreenSourceError: Error, Hashable, Sendable {

    /// The view hierarchy could not be drawn into an image.
    case captureFailed

    /// The frames of an animation could not be captured in time, even in slow
    /// motion. Record at fewer frames per second, or set a larger
    /// `MaquetteAnimation.slowdown`.
    case recordingTooSlow(slowdown: Double)

    /// The screen didn't become ready in time: a view that uses `maquetteReady(_:)`
    /// kept saying that it is loading, or a `MaquetteReadiness` wasn't met. The screen
    /// may have failed to load its content.
    case notReady(timeout: Duration)
}
