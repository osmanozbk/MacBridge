import Testing
@testable import MacBridge

struct BrowserRTCTests {
    @Test func insecureLANRequiresExplicitRTCModeAndShortCodeIsSessionOnly() throws {
        let access = try BrowserAccess(arguments: ["--browser-webrtc", "--browser-bind=192.168.1.10", "--browser-host=192.168.1.10"], token: "000123")
        #expect(access.rtc && !access.tls)
        #expect(access.pageURL == "http://192.168.1.10:8780/#000123")
        #expect(throws: (any Error).self) { try BrowserAccess(arguments: [], token: "000123") }
        #expect(throws: (any Error).self) { try BrowserAccess(arguments: ["--browser-webrtc", "--browser-bind=0.0.0.0"], token: "000123") }
        #expect(throws: (any Error).self) { try BrowserAccess(arguments: ["--browser-webrtc", "--browser-bind=8.8.8.8"], token: "000123") }
        #expect(throws: (any Error).self) { try BrowserAccess(arguments: ["--browser-webrtc"], token: "12345") }
        let code = BrowserAccess.randomJoinCode()
        #expect(code.count == 6 && code.allSatisfy(\.isNumber))
    }

    @Test func answerCannotIntroducePublicOrNamedICEProbeTargets() {
        let sdp = "v=0\r\na=ice-ufrag:fixture\r\na=candidate:1 1 udp 1 192.168.1.15 50000 typ host\r\na=candidate:2 1 udp 1 8.8.8.8 53 typ host\r\na=candidate:3 1 udp 1 arbitrary.example 443 typ host\r\na=candidate:4 1 tcp 1 192.168.1.15 443 typ host\r\na=candidate:5 1 udp 1 127.0.0.1 50000 typ host\r\na=candidate:6 1 udp 1 peer.local 50000 typ host\r\na=fingerprint:sha-256 fixture\r\n"
        let filtered = BrowserRTC.localAnswer(sdp)
        #expect(filtered.contains("192.168.1.15 50000"))
        #expect(filtered.contains("127.0.0.1 50000"))
        #expect(filtered.contains("a=fingerprint:sha-256 fixture"))
        #expect(filtered.contains("a=ice-ufrag:fixture"))
        #expect(!filtered.contains("8.8.8.8"))
        #expect(!filtered.contains("arbitrary.example"))
        #expect(!filtered.contains("peer.local"))
        #expect(!filtered.contains("1 tcp"))
        #expect(!BrowserRTC.localAnswer(sdp.replacingOccurrences(of: "\r\n", with: "\n")).contains("8.8.8.8"))
        #expect(!BrowserRTC.isLocalIPv4("010.0.0.1"))
        #expect(!BrowserRTC.isLocalIPv4("192.168.001.5"))
        #expect(!BrowserRTC.isLocalIPv4("192.168.1.999"))
        #expect(!BrowserRTC.isLocalIPv4("172.32.1.2"))
        #expect(BrowserRTC.isLocalIPv4("172.16.1.2"))
    }

    @Test @MainActor func nativeConnectCannotRaceAnActiveBrowserListener() {
        let session = DisplaySession()
        session.browserListenerActive = true
        let sharing = BrowserSharing(session: session)
        sharing.start()
        #expect(!sharing.isActive && !sharing.isStarting)
        session.start()
        session.startStreaming(host: "192.168.1.15")
        #expect(!session.isBusy)
        #expect(!session.hasDisplay)
        #expect(!session.isStreaming)
    }
}
