import Foundation
import Testing
@testable import MacBridge

struct BrowserAccessTests {
    let token = String(repeating: "a", count: 64)

    @Test func plainHTTPIsLoopbackOnly() throws {
        let local = try BrowserAccess(arguments: [], token: token)
        #expect(local.bind == "127.0.0.1")
        #expect(local.origin == "http://127.0.0.1:8780")
        for address in ["0.0.0.0", "192.168.1.2", "8.8.8.8", "::", "localhost"] {
            #expect(throws: (any Error).self) { try BrowserAccess(arguments: ["--browser-bind=\(address)"], token: token) }
        }
        #expect(throws: (any Error).self) { try BrowserAccess(arguments: ["--browser-host=evil.example"], token: token) }
        #expect(throws: (any Error).self) { try BrowserAccess(arguments: ["--browser-port=65535"], token: token) }
        #expect(throws: (any Error).self) { try BrowserAccess(arguments: ["--browser-tls", "--browser-bind=0.0.0.0"], token: token) }
        let lan = try BrowserAccess(arguments: ["--browser-tls", "--browser-bind=192.168.1.2", "--browser-host=mac.local"], token: token)
        #expect(lan.origin == "https://mac.local:8780")
    }

    @Test func bothOriginAndCapabilityAreRequired() throws {
        let access = try BrowserAccess(arguments: [], token: token)
        let headers = [(name: "Origin", value: access.origin)]
        let protocols = ["macbridge-v1", "auth." + token]
        #expect(access.authorizes(protocols: protocols, headers: headers))
        #expect(access.authorizes(protocols: ["macbridge-v1", " auth." + token], headers: [("Origin", " " + access.origin + " ")]))
        #expect(!access.authorizes(protocols: ["macbridge-v1"], headers: headers))
        #expect(!access.authorizes(protocols: ["macbridge-v1", "auth." + String(repeating: "b", count: 64)], headers: headers))
        #expect(!access.authorizes(protocols: protocols, headers: [("Origin", "http://evil.example")]))
        #expect(!access.authorizes(protocols: protocols, headers: []))
        #expect(!access.authorizes(protocols: protocols, headers: headers + headers))
        #expect(!access.authorizes(protocols: protocols + ["extra"], headers: headers))
    }

    @Test func httpParserRejectsAmbiguousOrUnboundedRequests() {
        let host = "127.0.0.1:8780"
        func parse(_ text: String) -> String? { BrowserServer.requestPath(Data(text.utf8), expectedHost: host) }
        #expect(parse("GET / HTTP/1.1\r\nHost: \(host)\r\n\r\n") == "/")
        #expect(parse("GET /decoder.js HTTP/1.1\r\nHost: \(host)\r\n\r\n") == "/decoder.js")
        for request in [
            "GET /../../etc/passwd HTTP/1.1\r\nHost: \(host)\r\n\r\n",
            "POST / HTTP/1.1\r\nHost: \(host)\r\n\r\n",
            "GET / HTTP/1.1\r\nHost: evil.example\r\n\r\n",
            "GET / HTTP/1.1\r\nHost: \(host)\r\nHost: \(host)\r\n\r\n",
            "GET / HTTP/1.1\r\nHost: \(host)\r\nTransfer-Encoding: chunked\r\n\r\n",
            "GET / HTTP/1.1\r\nHost: \(host)\r\nContent-Length: 1\r\n\r\n",
            "GET / HTTP/1.1\r\nHost: \(host)\r\n\r\nbody",
            "GET / HTTP/1.1\r\nHost: \(host)\r\nX: " + String(repeating: "x", count: 8192) + "\r\n\r\n"
        ] { #expect(parse(request) == nil) }
    }

    @Test func closedOrUnreadyLinkCannotReserveOrHangStartup() async {
        let link = BrowserVideoLink()
        #expect(link.reserveFrame() == nil)
        link.close()
        #expect(link.reserveFrame() == nil)
        await #expect(throws: (any Error).self) { try await link.waitUntilReady() }
        link.close()
        #expect(link.frames == 0)
    }
}
