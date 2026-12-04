import AppKit

/// Development commands. Secret identity import uses stdin only, never argv or disk.
@MainActor
enum PairingRun {
    static func run(arguments: [String]) async {
        struct Import: Decodable { let pfx: Data; let password: String }
        struct Report: Encodable { let passed: Bool; let fingerprint: String?; let error: String? }
        var fingerprint: String?
        var failure: String?
        do {
            if arguments.contains("--install-tls-identity") {
                guard arguments.filter({ $0.hasPrefix("--") }).count == 1 else { throw ProbeFailure(L10n.s("Invalid setup options.")) }
                let input = FileHandle.standardInput.readData(ofLength: 65537)
                guard !input.isEmpty, input.count <= 65536 else { throw ProbeFailure(L10n.s("Invalid identity input size.")) }
                let bundle = try JSONDecoder().decode(Import.self, from: input)
                fingerprint = try PairingStore.importIdentity(pfx: bundle.pfx, password: bundle.password)
            } else {
                guard let identity = try PairingStore.identity() else { throw ProbeFailure(L10n.s("The Mac identity is not ready yet.")) }
                fingerprint = try PairingStore.fingerprint(identity)
                if arguments.contains("--probe-paired") {
                    guard let receiver = try PairingStore.receiver() else { throw ProbeFailure(L10n.s("Approve the Windows identity in the app first.")) }
                    let forwarded = arguments.dropFirst().map { $0 == "--probe-paired" ? "--probe-receiver" : $0 }
                    guard !forwarded.contains(where: { $0.hasPrefix("--fingerprint=") || $0 == "--mutual" }) else { throw ProbeFailure(L10n.s("A saved pairing cannot be changed from the command line.")) }
                    let options = try ReceiverProbeOptions(arguments: forwarded + ["--fingerprint=\(receiver)"])
                    try await ReceiverProbe(options: options, clientIdentity: identity).run()
                } else if arguments.filter({ $0.hasPrefix("--") }).count != 1 { throw ProbeFailure(L10n.s("Invalid identity options.")) }
            }
        } catch { failure = error.localizedDescription }
        if let data = try? JSONEncoder().encode(Report(passed: failure == nil, fingerprint: fingerprint, error: failure)) {
            FileHandle.standardOutput.write(data)
            FileHandle.standardOutput.write(Data("\n".utf8))
        }
        NSApplication.shared.terminate(nil)
    }
}
