import Testing
@testable import Maquette

@Suite struct MaquetteAnimationTests {

    @Test func countsAFrameAtTheStartAndAtTheEnd() {
        #expect(MaquetteAnimation(duration: .seconds(2), framesPerSecond: 30).frameCount == 61)
        #expect(MaquetteAnimation(duration: .milliseconds(500), framesPerSecond: 10).frameCount == 6)
        #expect(MaquetteAnimation(duration: .zero).frameCount == 1)
    }

    @Test func spacesTheFramesEvenly() {
        let animation = MaquetteAnimation(duration: .seconds(1), framesPerSecond: 20)

        #expect(animation.frameInterval == .milliseconds(50))
        #expect(animation.time(ofFrame: 0) == 0)
        #expect(animation.time(ofFrame: 20) == 1)
    }

    @Test func refusesLessThanOneFramePerSecond() {
        #expect(MaquetteAnimation(duration: .seconds(1), framesPerSecond: 0).framesPerSecond == 1)
    }

    /// The default slowdown leaves the capture budget between two frames.
    @Test func slowsDownEnoughToCaptureEveryFrame() {
        let animation = MaquetteAnimation(duration: .seconds(1), framesPerSecond: 30)

        #expect(animation.frameInterval * animation.initialSlowdown == MaquetteAnimation.captureBudget)
    }

    @Test func neverSpeedsTheAnimationUp() {
        #expect(MaquetteAnimation(duration: .seconds(1), framesPerSecond: 1).initialSlowdown == 1)
        #expect(MaquetteAnimation(duration: .seconds(1), slowdown: 0.5).initialSlowdown == 1)
        #expect(MaquetteAnimation(duration: .seconds(1), slowdown: 4).initialSlowdown == 4)
    }
}
