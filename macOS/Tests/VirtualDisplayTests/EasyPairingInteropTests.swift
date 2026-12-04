import Foundation
import Testing
@testable import MacBridge

struct EasyPairingInteropTests {
    @Test(.enabled(if: ProcessInfo.processInfo.environment["MACBRIDGE_PAIRING_TEST"] == "1"))
    func swiftClientAndDotNetReceiverUseSameCodeAndAuthenticatedIdentity() async throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let library = root.appendingPathComponent("build/pairing-native/libMacBridge.Pairing.dylib")
        let process = Process()
        let input = Pipe(), output = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = ["dotnet", root.appendingPathComponent("tests/ReceiverProbeChecks/bin/Release/net10.0/ReceiverProbeChecks.dll").path, "--serve-easy-pairing"]
        var environment = ProcessInfo.processInfo.environment
        environment["MACBRIDGE_PAIRING_LIBRARY"] = library.path
        process.environment = environment
        process.standardInput = input
        process.standardOutput = output
        func line() throws -> Data {
            var data = Data()
            while data.count < 8192 {
                guard let byte = try output.fileHandleForReading.read(upToCount: 1), !byte.isEmpty else { throw ProbeFailure("The test receiver closed.") }
                if byte[0] == 10 { return data }
                data.append(byte)
            }
            throw ProbeFailure("The test report size limit was exceeded.")
        }
        struct Identity: Decodable { let clientCertificate: Data; let fingerprint: String }
        struct Code: Decodable { let code: String }
        struct Result: Decodable { let passed: Bool }
        try process.run()
        defer { if process.isRunning { process.terminate() }; process.waitUntilExit() }
        let identity = try JSONDecoder().decode(Identity.self, from: line())
        let channel = PairingChannel(host: "127.0.0.1", libraryURL: library)
        do {
            let localCode = try await channel.begin()
            let peerCode = try JSONDecoder().decode(Code.self, from: line())
            #expect(localCode == peerCode.code)
            try input.fileHandleForWriting.write(contentsOf: Data("approve\n".utf8))
            let fingerprint = try await channel.finish(localCertificate: identity.clientCertificate)
            #expect(fingerprint == identity.fingerprint)
            #expect(try JSONDecoder().decode(Result.self, from: line()).passed)
            await channel.close()
        } catch { await channel.close(); throw error }
        // Neither side touches the user's persistent identities or trust stores.
    }
}
