import CoreGraphics
import Foundation
import Testing
@testable import MacBridge

// Keep all display mutations inside the existing serialized lifecycle suite.
extension VirtualDisplayLifecycleTests {
    @Test(.enabled(if: ProcessInfo.processInfo.environment["MACBRIDGE_DISPLAY_TEST"] == "1"))
    func positionChangeKeepsExtendedSession() async {
        let domain = "MacBridge.DisplayPlacementTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: domain) else { Issue.record("Test preferences unavailable"); return }
        defer { defaults.removePersistentDomain(forName: domain) }
        let session = await readySession(defaults: defaults)
        guard session.hasDisplay else { return }
        let id = session.displayID
        var configuration: CGDisplayConfigRef?
        var status = CGBeginDisplayConfiguration(&configuration)
        if status == .success {
            status = CGConfigureDisplayOrigin(configuration, id, 0, -1080)
            if status == .success { status = CGCompleteDisplayConfiguration(configuration, .forAppOnly) }
            else { CGCancelDisplayConfiguration(configuration) }
        }
        #expect(status == .success)
        let moved = await wait { CGDisplayBounds(id).minY < 0 }
        #expect(moved)
        session.handleDisplayChange()
        #expect(session.displayID == id)
        #expect(session.displayChangeStopCount == 0)
        await session.stop()
        #expect(!session.hasDisplay)
        session.start()
        let restarted = await wait { !session.isBusy }
        #expect(restarted && session.hasDisplay)
        if session.hasDisplay {
            let restoredPosition = await wait { CGDisplayBounds(session.displayID).minY < 0 }
            #expect(restoredPosition)
            if !restoredPosition {
                print("Saved placement: \(String(data: defaults.data(forKey: DisplayPlacement.defaultsKey) ?? Data(), encoding: .utf8) ?? "unreadable"); actual: \(CGDisplayBounds(session.displayID))")
            }
        }
        await session.stop()
    }

    @Test(.enabled(if: ProcessInfo.processInfo.environment["MACBRIDGE_DISPLAY_TEST"] == "1"))
    func resolutionChangeStopsAndSessionCanRestart() async {
        let session = await readySession()
        guard session.hasDisplay else { return }
        guard let modes = CGDisplayCopyAllDisplayModes(session.displayID, nil) as? [CGDisplayMode],
              let mode = modes.first(where: { $0.width == 1280 && $0.height == 720 }) else {
            Issue.record("Required virtual display mode missing")
            await session.stop()
            return
        }
        #expect(CGDisplaySetDisplayMode(session.displayID, mode, nil) == .success)
        let changed = await wait { CGDisplayPixelsWide(session.displayID) != 1920 }
        #expect(changed)
        await verifyStopAndRestart(session)
    }

    @Test(.enabled(if: ProcessInfo.processInfo.environment["MACBRIDGE_DISPLAY_TEST"] == "1"))
    func mirroringStopsAndSessionCanRestart() async {
        let session = await readySession()
        guard session.hasDisplay else { return }
        let id = session.displayID
        var configuration: CGDisplayConfigRef?
        var status = CGBeginDisplayConfiguration(&configuration)
        if status == .success {
            status = CGConfigureDisplayMirrorOfDisplay(configuration, id, CGMainDisplayID())
            if status == .success { status = CGCompleteDisplayConfiguration(configuration, .forAppOnly) }
            else { CGCancelDisplayConfiguration(configuration) }
        }
        #expect(status == .success)
        let mirrored = await wait { CGDisplayIsInMirrorSet(id) != 0 }
        #expect(mirrored)
        await verifyStopAndRestart(session)
    }

    private func verifyStopAndRestart(_ session: DisplaySession) async {
        session.handleDisplayChange()
        let stopped = await wait { !session.hasDisplay && !session.isBusy }
        #expect(stopped)
        #expect(session.displayChangeStopCount == 1)
        session.start()
        let ready = await wait { !session.isBusy }
        #expect(ready && session.hasDisplay)
        #expect(session.errorMessage == nil)
        #expect(CGDisplayPixelsWide(session.displayID) == 1920)
        #expect(CGDisplayIsInMirrorSet(session.displayID) == 0)
        let id = session.displayID
        session.start()
        #expect(session.displayID == id)
        await session.stop()
        await session.stop()
        #expect(!session.hasDisplay && !session.isBusy)
    }

    private func readySession(defaults: UserDefaults? = nil) async -> DisplaySession {
        let session = DisplaySession(placementDefaults: defaults)
        session.start()
        let ready = await wait { !session.isBusy }
        #expect(ready && session.hasDisplay)
        if !ready { await session.stop() }
        return session
    }

    private func wait(_ condition: () -> Bool) async -> Bool {
        for _ in 0..<200 {
            if condition() { return true }
            try? await Task.sleep(for: .milliseconds(50))
        }
        return condition()
    }
}
