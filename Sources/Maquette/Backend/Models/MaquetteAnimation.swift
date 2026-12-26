import Foundation

/// How a maquette is recorded over time: for how long and at how many frames per
/// second.
///
/// ```swift
/// #Maquette("Welcome", device: .iPhone17Pro, animation: MaquetteAnimation(duration: .seconds(2))) {
///     WelcomeView()
/// }
/// ```
///
/// The recording starts when the view appears, so start the animation there, for
/// example in `onAppear`.
///
/// Capturing a screen takes longer than one frame lasts. By default the animations
/// therefore run in slow motion while they are recorded, and the frames are captured
/// that much further apart. Played back at ``framesPerSecond``, the sequence runs at
/// the normal speed.
///
/// Slow motion only reaches what SwiftUI animates through `withAnimation`. A
/// navigation transition, an implicit `.animation(_:value:)`, a `TimelineView` and a
/// timer keep their own pace and would play too fast. Record those at the real pace,
/// with fewer frames per second:
///
/// ```swift
/// MaquetteAnimation(duration: .seconds(2), framesPerSecond: 12, slowdown: 1)
/// ```
public struct MaquetteAnimation: Hashable, Sendable {

    /// The length of the recording, at the normal speed of the animation.
    public var duration: Duration

    /// The number of frames per second of the recording.
    public var framesPerSecond: Int

    /// How many times slower than normal the animations run while they are recorded,
    /// or `nil` to pick a value that fits ``framesPerSecond``. A value of 1 records
    /// at the real pace.
    ///
    /// A recording that can't keep up starts again: twice as slow with `nil`, and at
    /// the same pace with a value. After three attempts it fails.
    public var slowdown: Double?

    public init(duration: Duration, framesPerSecond: Int = 30, slowdown: Double? = nil) {
        self.duration = duration
        self.framesPerSecond = max(1, framesPerSecond)
        self.slowdown = slowdown
    }

    /// The number of frames in the recording: one at the start, one at the end and
    /// one for every step of ``frameInterval`` in between.
    public var frameCount: Int {
        Int((duration / frameInterval).rounded()) + 1
    }

    /// The time between two frames, at the normal speed of the animation.
    public var frameInterval: Duration {
        .seconds(1) / framesPerSecond
    }

    /// The moment a frame shows, in seconds from the start of the animation.
    public func time(ofFrame index: Int) -> Double {
        Double(index) / Double(framesPerSecond)
    }

    /// The time that capturing one frame is given. With the default ``slowdown``, two
    /// frames are captured this far apart. A capture of an iPhone screen took about
    /// 36 ms in the simulator on an M1 Pro.
    static let captureBudget: Duration = .milliseconds(150)

    /// The value of ``slowdown`` to start a recording with.
    var initialSlowdown: Double {
        max(1, slowdown ?? Self.captureBudget / frameInterval)
    }
}
