import Foundation
import Testing
@testable import MacBridge

struct BrowserApprovalTests {
    @Test func rejectingMacApprovalNeverMakesTheVideoLinkReady() async throws {
        let access = try BrowserAccess(arguments: ["--browser-webrtc", "--browser-port=28980"], token: "654321")
        let server = try BrowserServer(access: access)
        server.onRequest = { _, answer in answer(false) }
        defer { server.stop() }
        try await server.start()
        let watchdog = Task {
            do { try await Task.sleep(for: .seconds(5)) } catch { return }
            server.stop()
        }
        defer { watchdog.cancel() }
        var request = URLRequest(url: URL(string: access.socketURL)!)
        request.setValue(access.origin, forHTTPHeaderField: "Origin")
        request.setValue("macbridge-v1, auth." + access.token, forHTTPHeaderField: "Sec-WebSocket-Protocol")
        let client = URLSession.shared.webSocketTask(with: request)
        client.resume()
        defer { client.cancel(with: .normalClosure, reason: nil) }
        try await client.send(.data(Data("MBV1".utf8)))
        await #expect(throws: (any Error).self) { try await server.link.waitUntilReady() }
        #expect(server.link.failureMessage == "Tarayıcı bağlantısı Mac’te reddedildi.")
        #expect(server.link.reserveFrame() == nil)
        #expect(server.link.frames == 0)
    }
}
