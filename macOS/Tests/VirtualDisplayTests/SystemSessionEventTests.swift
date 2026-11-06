import AppKit
import Testing
@testable import MacBridge

@MainActor
struct SystemSessionEventTests {
    @Test
    func independentRestrictionsDoNotResumeEachOther() async {
        let session = DisplaySession()
        session.handleSystemEvent(.locked)
        session.handleSystemEvent(.willSleep)
        session.handleSystemEvent(.displaySleep)
        session.handleSystemEvent(.inactive)
        #expect(!session.canStartSession)
        session.handleSystemEvent(.unlocked)
        session.handleSystemEvent(.didWake)
        session.handleSystemEvent(.displayWake)
        #expect(!session.canStartSession)
        session.start()
        #expect(!session.hasDisplay)
        session.handleSystemEvent(.active)
        await session.stop()
        #expect(session.canStartSession)
        #expect(!session.hasDisplay)
        #expect(!session.experiment.isRunning)
        #expect(session.systemPauseCount == 4)
    }

    @Test
    func duplicateLockAndUnlockNeverStartCapture() async {
        let session = DisplaySession()
        session.handleSystemEvent(.locked)
        session.handleSystemEvent(.locked)
        session.startExperiment(frameRate: 30)
        #expect(!session.canStartSession)
        session.handleSystemEvent(.unlocked)
        session.handleSystemEvent(.unlocked)
        await session.stop()
        #expect(session.canStartSession)
        #expect(!session.hasDisplay)
        #expect(!session.experiment.isRunning)
        #expect(session.experiment.statistics.submittedFrames == 0)
    }

    @Test
    func notificationRoutingIncludesLockAndRecovery() {
        #expect(SystemSessionEvent(SystemSessionEvent.lockNotification) == .locked)
        #expect(SystemSessionEvent(SystemSessionEvent.unlockNotification) == .unlocked)
        #expect(SystemSessionEvent(NSWorkspace.willSleepNotification) == .willSleep)
        #expect(SystemSessionEvent(NSWorkspace.didWakeNotification) == .didWake)
        #expect(SystemSessionEvent(Notification.Name("unrelated")) == nil)
    }
}
