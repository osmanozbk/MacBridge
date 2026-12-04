import Foundation
import Network
import Observation

struct DiscoveredReceiver: Identifiable, Sendable, Equatable {
    let id: String
    let name: String
    let host: String
    let port: UInt16
    let isPairing: Bool
    let fingerprint: String?

    init?(name: String, record: NWTXTRecord) {
        guard name.utf8.count <= 128, record["v"] == "1",
              let host = record["ipv4"], let address = IPv4Address(host),
              let rawPort = record["port"], let port = UInt16(rawPort), port > 0 else { return nil }
        let bytes = Array(address.rawValue)
        guard bytes[0] == 10 || (bytes[0] == 172 && (16...31).contains(bytes[1])) ||
              (bytes[0] == 192 && bytes[1] == 168) else { return nil }
        isPairing = record["mode"] == "pair"
        fingerprint = record["pin"].flatMap { try? PairingStore.normalize($0) }
        self.name = name
        self.host = host
        self.port = port
        id = "\(name)@\(host):\(port)"
    }
}

/// Exists only while the user opens the add-screen sheet. DNS metadata is untrusted.
@MainActor @Observable
final class ReceiverDiscovery {
    private(set) var receivers: [DiscoveredReceiver] = []
    private(set) var status = L10n.s("Searching for Windows computers…")
    @ObservationIgnored private var browser: NWBrowser?
    @ObservationIgnored private var generation = UUID()

    func start() {
        stop()
        status = L10n.s("Choose Pair with Mac on Windows. Searching for computers…")
        let generation = self.generation
        let browser = NWBrowser(for: .bonjourWithTXTRecord(type: "_macbridge._tcp", domain: "local."), using: .tcp)
        self.browser = browser
        browser.browseResultsChangedHandler = { [weak self] results, _ in
            let receivers = results.prefix(64).compactMap { result -> DiscoveredReceiver? in
                guard case .service(let name, _, _, _) = result.endpoint,
                      case .bonjour(let record) = result.metadata else { return nil }
                return DiscoveredReceiver(name: name, record: record)
            }.sorted { $0.id < $1.id }.prefix(64)
            Task { @MainActor [weak self] in
                guard let self, self.generation == generation else { return }
                self.receivers = Array(receivers)
                self.status = receivers.isEmpty ? L10n.s("Open the MacBridge receiver on Windows.") : L10n.s("Choose the computer you want to connect to.")
            }
        }
        browser.stateUpdateHandler = { [weak self] state in
            let message: String?
            switch state {
            case .failed: message = L10n.s("No devices found. Check local network permission.")
            case .waiting: message = L10n.s("Waiting for local network access. Allow MacBridge in System Settings.")
            default: message = nil
            }
            if let message {
                Task { @MainActor [weak self] in
                    guard let self, self.generation == generation else { return }
                    self.status = message
                }
            }
        }
        browser.start(queue: .main)
    }

    func stop() {
        generation = UUID()
        browser?.cancel()
        browser = nil
        receivers = []
    }
}
