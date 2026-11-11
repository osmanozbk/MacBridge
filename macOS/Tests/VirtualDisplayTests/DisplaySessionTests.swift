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

    @Test(.enabled(if: ProcessInfo.processInfo.environment["MACBRIDGE_DISPLAY_TEST"] == "1"))
    func simultaneousStopsWaitForCleanup() async throws {
        let session = DisplaySession()
        session.start()
        for _ in 0..<300 {
            if !session.isBusy { break }
            try await Task.sleep(for: .milliseconds(50))
        }
        let ready = session.hasDisplay && !session.isBusy
        async let first: Void = session.stop()
        async let second: Void = session.stop()
        _ = await (first, second)
        #expect(ready)
        #expect(!session.isBusy)
        #expect(!session.hasDisplay)
        #expect(session.errorMessage == nil)
    }

    @Test(.enabled(if: ProcessInfo.processInfo.environment["MACBRIDGE_DISPLAY_TEST"] == "1"))
    func pauseRequestCleansPendingCreation() async {
        let session = DisplaySession()
        session.start()
        await Task.yield()
        session.suspendForSystemEvent()
        await session.stop()
        #expect(session.systemPauseCount == 1)
        #expect(!session.hasDisplay)
        #expect(!session.isBusy)
    }
}


extension VirtualDisplayLifecycleTests {
    @Test(.enabled(if: ProcessInfo.processInfo.environment["MACBRIDGE_DISPLAY_TEST"] == "1"))
    func lockCleansDisplayWithoutAutomaticRestart() async throws {
        let session = DisplaySession()
        session.start()
        for _ in 0..<300 {
            if !session.isBusy { break }
            try await Task.sleep(for: .milliseconds(50))
        }
        let ready = session.hasDisplay && !session.isBusy
        session.handleSystemEvent(.locked)
        for _ in 0..<300 {
            if !session.hasDisplay && !session.isBusy { break }
            try await Task.sleep(for: .milliseconds(50))
        }
        #expect(ready)
        #expect(!session.hasDisplay)
        #expect(!session.isBusy)
        #expect(!session.canStartSession)
        session.start()
        #expect(!session.hasDisplay)
        session.handleSystemEvent(.unlocked)
        #expect(session.canStartSession)
        #expect(!session.hasDisplay)
        #expect(!session.experiment.isRunning)
        await session.stop()
    }
}


extension VirtualDisplayLifecycleTests {
    @Test func newStreamAttemptClearsSystemPauseAndCanBeImmediatelyCancelled() async throws {
        let session = DisplaySession()
        session.handleSystemEvent(.locked)
        for _ in 0..<100 {
            if session.errorMessage != nil { break }
            await Task.yield()
        }
        try #require(session.errorMessage != nil)
        #expect(!session.canStartSession)
        session.handleSystemEvent(.unlocked)
        session.startStreaming(host: "127.0.0.1")
        #expect(session.errorMessage == nil)
        #expect(session.isBusy)
        // Cancel before the MainActor startup task can perform permission/identity/network work.
        await session.stop()
        #expect(!session.isBusy)
        #expect(!session.hasDisplay)
        #expect(!session.isStreaming)
        #expect(!session.experiment.isRunning)
        #expect(session.streamError == nil)
    }
}
