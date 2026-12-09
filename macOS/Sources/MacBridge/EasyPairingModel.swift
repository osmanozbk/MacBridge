import Foundation
import Observation
import Security

@MainActor @Observable
final class EasyPairingModel {
    private(set) var awaitingApproval = false
    private(set) var code: String?
    private(set) var status = ""
    private(set) var isBusy = false
    private(set) var pairedHost: String?
    private(set) var pairedFingerprint: String?
    @ObservationIgnored private var operation: Task<Void, Never>?
    @ObservationIgnored private var decision: CheckedContinuation<Bool, Never>?
    @ObservationIgnored private var generation = UUID()

    func start(_ receiver: DiscoveredReceiver) {
        cancel()
        let generation = self.generation
        isBusy = true
        status = L10n.s("Connecting to \(receiver.name)…")
        operation = Task { [self] in
            let timeout = Task { [weak self] in
                do { try await Task.sleep(for: .seconds(90)) } catch { return }
                guard let self, self.generation == generation else { return }
                self.cancel()
                self.status = L10n.s("Pairing timed out. Try again.")
            }
            let channel = PairingChannel(host: receiver.host)
            defer { timeout.cancel() }
            do {
                let identity = try await PairingStore.prepareIdentity()
                var certificate: SecCertificate?
                guard SecIdentityCopyCertificate(identity, &certificate) == errSecSuccess, let certificate else { throw ProbeFailure(L10n.s("Could not read the Mac identity.")) }
                let verification = try await channel.begin()
                try Task.checkCancellation()
                code = verification
                awaitingApproval = true
                status = L10n.s("Do both screens show the same code?")
                let approved = await withTaskCancellationHandler {
                    await withCheckedContinuation { decision = $0 }
                } onCancel: {
                    Task { @MainActor [weak self] in
                        guard let self, self.generation == generation else { return }
                        self.answer(false)
                    }
                }
                guard approved else { throw CancellationError() }
                status = L10n.s("Waiting for approval on Windows…")
                let fingerprint = try await channel.finish(localCertificate: SecCertificateCopyData(certificate) as Data)
                try Task.checkCancellation()
                // Only after local user approval and the authenticated peer's receipt.
                try PairingStore.approve(receiver: fingerprint)
                pairedFingerprint = fingerprint
                pairedHost = receiver.host
                status = L10n.s("Pairing completed.")
            } catch {
                if self.generation == generation { status = error is CancellationError ? L10n.s("Pairing cancelled.") : error.localizedDescription }
            }
            await channel.close()
            if self.generation == generation { code = nil; isBusy = false; operation = nil }
        }
    }
    func answer(_ approved: Bool) { awaitingApproval = false; let pending = decision; decision = nil; pending?.resume(returning: approved) }
    func cancel() {
        pairedHost = nil
        pairedFingerprint = nil
        generation = UUID()
        answer(false)
        operation?.cancel()
        operation = nil
        code = nil
        isBusy = false
    }

    static func isSavedReceiver(_ receiver: DiscoveredReceiver,
                                load: @MainActor () throws -> String? = { try PairingStore.receiver() }) throws -> Bool {
        guard !receiver.isPairing, let pin = receiver.fingerprint else { return false }
        return try load() == pin
    }
}
