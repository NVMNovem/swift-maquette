import Testing
@testable import Maquette

@MainActor
@Suite struct ScreenSourceTests {

    @Test func deliversAStillForEveryFrameOfAnAnimation() async throws {
        let source = StillSource()
        let animation = MaquetteAnimation(duration: .seconds(1), framesPerSecond: 4)
        var indices: [Int] = []

        try await source.makeFrames(for: .currentPlatformSample, animation: animation) { _, index in
            indices.append(index)
        }

        #expect(indices == [0, 1, 2, 3, 4])
        #expect(source.renderCount == 1)
    }
}
