import Foundation
import Testing
@testable import MacBridge

extension VirtualDisplayLifecycleTests {
    @Test(.enabled(if: ProcessInfo.processInfo.environment["MACBRIDGE_DISPLAY_TEST"] == "1"))
    func immediateStopCancelsPendingStart() async {
        let session = DisplaySession()
        session.start()
        await session.stop()
        #expect(!session.isBusy)
        #expect(!session.hasDisplay)
        #expect(session.errorMessage == nil)
        await session.stop()
        #expect(!session.hasDisplay)
    }

    @Test(.enabled(if: ProcessInfo.processInfo.environment["MACBRIDGE_DISPLAY_TEST"] == "1"))
    func menuSessionCreatesAndCleansDisplay() async throws {
        let session = DisplaySession()
        session.start()
        for _ in 0..<300 {
            if !session.isBusy { break }
            try await Task.sleep(for: .milliseconds(50))
        }
        let created = session.hasDisplay && !session.isBusy && session.errorMessage == nil
        let error = session.errorMessage
        await session.stop()
        #expect(created, Comment(rawValue: error ?? "Session failed to become ready"))
        #expect(!session.isBusy)
        #expect(!session.hasDisplay)
        #expect(session.errorMessage == nil)
    }
}
