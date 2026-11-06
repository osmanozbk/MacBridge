import CoreGraphics
import Foundation
import Testing
import VirtualDisplayBridge

@Suite(.serialized)
@MainActor
struct VirtualDisplayLifecycleTests {
    @Test(.enabled(if: ProcessInfo.processInfo.environment["MACBRIDGE_DISPLAY_TEST"] == "1"))
    func repeatedCreationAndRemoval() async throws {
        let bridge = MBVirtualDisplay()
        defer { bridge.removeDisplay() }
        let original = try onlineDisplays()
        for cycle in 1...20 {
            #expect(bridge.displayID == 0)
            try #require(bridge.createDisplay(), Comment(rawValue: bridge.lastError ?? "Creation failed"))
            let id = bridge.displayID
            try #require(id != 0)
            try #require(!original.contains(id))
            try #require(await wait(id, online: true, bridge: bridge))
            try #require(await extend(bridge), Comment(rawValue: bridge.lastError ?? "Extension failed"))
            #expect(CGDisplayPixelsWide(id) == 1920)
            #expect(CGDisplayPixelsHigh(id) == 1080)
            #expect(CGDisplayIsInMirrorSet(id) == 0)
            #expect(bridge.createDisplay()) // Duplicate start must not create a second display.
            #expect(bridge.displayID == id)
            #expect(try onlineDisplays().count == original.count + 1)
            bridge.removeDisplay()
            bridge.removeDisplay() // Stop is idempotent.
            #expect(bridge.displayID == 0)
            try #require(await wait(id, online: false, bridge: bridge))
            #expect(try onlineDisplays() == original)
            print("Display lifecycle cycle \(cycle)/20 passed")
        }
    }

    private func extend(_ bridge: MBVirtualDisplay) async throws -> Bool {
        for _ in 0..<60 {
            if bridge.extendDisplay() { return true }
            try await Task.sleep(for: .milliseconds(50))
        }
        return false
    }

    private func onlineDisplays() throws -> Set<CGDirectDisplayID> {
        var ids = [CGDirectDisplayID](repeating: 0, count: 32)
        var count: UInt32 = 0
        try #require(CGGetOnlineDisplayList(UInt32(ids.count), &ids, &count) == .success)
        return Set(ids.prefix(Int(count)))
    }

    private func wait(_ id: CGDirectDisplayID, online: Bool, bridge: MBVirtualDisplay) async throws -> Bool {
        for _ in 0..<60 {
            if try onlineDisplays().contains(id) == online { return true }
            _ = bridge.synchronizeDisplayList()
            try await Task.sleep(for: .milliseconds(50))
        }
        return try onlineDisplays().contains(id) == online
    }
}
