import CoreGraphics

/// An error thrown while recording a flow.
public enum MaquetteFlowError: Error, Hashable, Sendable {

    /// The screenshot doesn't have the pixel size of the screen of the device that
    /// the flow was created for. Run the UI test on a simulator of that device.
    case deviceMismatch(expected: CGSize, actual: CGSize)

    /// The screenshot could not be read as an image.
    case screenshotUnreadable

    /// The flow has no frames. Capture at least one before finishing.
    case empty
}
