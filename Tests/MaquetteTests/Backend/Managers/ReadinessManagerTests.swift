import Foundation
import Testing
@testable import Maquette

@MainActor
@Suite struct ReadinessManagerTests {

    @Test func isReadyWhenNoViewReported() {
        #expect(ReadinessManager().isReady)
    }

    @Test func waitsForEveryView() {
        let manager = ReadinessManager()
        let first = UUID()
        let second = UUID()

        manager.update(false, for: first)
        manager.update(true, for: second)
        #expect(!manager.isReady)

        manager.update(true, for: first)
        #expect(manager.isReady)
    }

    @Test func forgetsAViewThatDisappeared() {
        let manager = ReadinessManager()
        let id = UUID()

        manager.update(false, for: id)
        manager.remove(id)

        #expect(manager.isReady)
    }

    @Test func returnsOnceTheViewIsReady() async throws {
        let manager = ReadinessManager()
        let id = UUID()
        manager.update(false, for: id)

        Task {
            try await Task.sleep(for: .milliseconds(100))
            manager.update(true, for: id)
        }
        try await manager.waitUntilReady(timeout: .seconds(5))

        #expect(manager.isReady)
    }

    @Test func throwsWhenTheViewStaysBusy() async {
        let manager = ReadinessManager()
        manager.update(false, for: UUID())

        await #expect(throws: ScreenSourceError.notReady(timeout: .milliseconds(100))) {
            try await manager.waitUntilReady(timeout: .milliseconds(100))
        }
    }
}
