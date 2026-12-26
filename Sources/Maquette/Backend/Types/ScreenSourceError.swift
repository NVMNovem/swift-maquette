/// An error thrown while capturing a frame.
public enum ScreenSourceError: Error, Sendable {

    /// The view hierarchy could not be drawn into an image.
    case captureFailed
}
