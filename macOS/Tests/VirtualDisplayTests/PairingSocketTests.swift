import Testing
@testable import MacBridge

struct PairingSocketTests {
    @Test(.timeLimit(.minutes(1)))
    func closingBeforeConnectDoesNotLeaveAnAwaitingContinuation() async {
        let socket = PairingSocket(host: "127.0.0.1")
        socket.close()
        do {
            try await socket.connect()
            Issue.record("Closed pairing connection started")
        } catch { #expect(error is CancellationError) }
    }
}
