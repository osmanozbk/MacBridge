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
    @ObservationIgnored private var operation: Task<Void, Never>?
    @ObservationIgnored private var decision: CheckedContinuation<Bool, Never>?
    @ObservationIgnored private var generation = UUID()

    func start(_ receiver: DiscoveredReceiver) {
        cancel()
        let generation = self.generation
        isBusy = true
        status = "\(receiver.name) ile bağlantı kuruluyor…"
        operation = Task { [self] in
            let timeout = Task { [weak self] in
                do { try await Task.sleep(for: .seconds(90)) } catch { return }
                guard let self, self.generation == generation else { return }
                self.cancel()
                self.status = "Eşleştirme süresi doldu. Yeniden deneyebilirsin."
            }
            let channel = PairingChannel(host: receiver.host)
            defer { timeout.cancel() }
            do {
                guard let identity = try PairingStore.identity() else { throw ProbeFailure("Mac kimliği henüz hazırlanmadı.") }
                var certificate: SecCertificate?
                guard SecIdentityCopyCertificate(identity, &certificate) == errSecSuccess, let certificate else { throw ProbeFailure("Mac kimliği okunamadı.") }
                let verification = try await channel.begin()
                try Task.checkCancellation()
                code = verification
                awaitingApproval = true
                status = "İki ekrandaki kod aynı mı?"
                let approved = await withTaskCancellationHandler {
                    await withCheckedContinuation { decision = $0 }
                } onCancel: {
                    Task { @MainActor [weak self] in
                        guard let self, self.generation == generation else { return }
                        self.answer(false)
                    }
                }
                guard approved else { throw CancellationError() }
                status = "Windows’un onayı bekleniyor…"
                let fingerprint = try await channel.finish(localCertificate: SecCertificateCopyData(certificate) as Data)
                try Task.checkCancellation()
                // Only after local user approval and the authenticated peer's receipt.
                try PairingStore.approve(receiver: fingerprint)
                pairedHost = receiver.host
                status = "Eşleştirme tamamlandı."
            } catch {
                if self.generation == generation { status = error is CancellationError ? "Eşleştirme iptal edildi." : error.localizedDescription }
            }
            await channel.close()
            if self.generation == generation { code = nil; isBusy = false; operation = nil }
        }
    }
    func answer(_ approved: Bool) { awaitingApproval = false; let pending = decision; decision = nil; pending?.resume(returning: approved) }
    func cancel() {
        pairedHost = nil
        generation = UUID()
        answer(false)
        operation?.cancel()
        operation = nil
        code = nil
        isBusy = false
    }
}
