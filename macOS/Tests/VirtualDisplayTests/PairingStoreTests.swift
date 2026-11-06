import Testing
@testable import MacBridge

@MainActor
struct PairingStoreTests {
    @Test func fingerprintBoundaries() throws {
        let lower = String(repeating: "ab", count: 32)
        #expect(try PairingStore.normalize(lower) == lower.uppercased())
        #expect(try PairingStore.normalize(lower.chunkedForTest) == lower.uppercased())
        for invalid in ["", String(repeating: "0", count: 63), String(repeating: "0", count: 65),
                        String(repeating: "ﬀ", count: 32), String(repeating: "Ａ", count: 64),
                        String(repeating: " ", count: 257) + lower] {
            #expect(throws: (any Error).self) { try PairingStore.normalize(invalid) }
        }
    }
}

private extension String {
    var chunkedForTest: String { "  " + map(String.init).joined(separator: ":") + "\n" }
}
