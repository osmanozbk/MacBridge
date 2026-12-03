import SwiftUI

struct EasyPairingView: View {
    let connect: (DiscoveredReceiver) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var discovery = ReceiverDiscovery()
    @State private var pairing = EasyPairingModel()
    @State private var message: String?
    @State private var didConnect = false
    @State private var trustedFingerprint: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Label("Ekran ekle", systemImage: "display.badge.plus")
                .font(.title2.weight(.semibold))
            Text("Aynı ağ. İki bilgisayar. Daha fazla çalışma alanı.")
                .font(.callout).foregroundStyle(.secondary)
            if let code = pairing.code {
                Text(pairing.awaitingApproval ? "Windows ekranındaki kodla karşılaştır." : pairing.status)
                Text(code)
                    .font(.system(size: 38, weight: .medium, design: .monospaced))
                    .accessibilityLabel("Eşleştirme kodu " + code.map(String.init).joined(separator: " "))
                Text("Kayıtlı bir cihaz varsa bu eşleştirme onun yerini alır.")
                    .font(.callout).foregroundStyle(.secondary)
                HStack {
                    Button("İptal") { pairing.cancel() }.keyboardShortcut(.cancelAction)
                    Spacer()
                    Button("Kod aynı, eşleştir") { pairing.answer(true) }
                        .nativeActionStyle(prominent: true)
                        .disabled(!pairing.awaitingApproval)
                }
            } else {
                Text(pairing.isBusy ? pairing.status : (message ?? discovery.status))
                    .foregroundStyle(.secondary)
                if !pairing.status.isEmpty && !pairing.isBusy {
                    Text(pairing.status).textSelection(.enabled)
                }
                ScrollView {
                    VStack(spacing: 10) {
                        if discovery.receivers.isEmpty {
                            VStack(spacing: 12) {
                                Image(systemName: "desktopcomputer").font(.system(size: 32, weight: .light)).foregroundStyle(.secondary)
                                    .accessibilityHidden(true)
                                Text("Windows bilgisayarını bulalım").font(.headline)
                                Text("Windows’ta MacBridge’i aç. İki cihazın aynı ağa bağlı olduğundan emin ol.")
                                    .font(.callout).foregroundStyle(.secondary).multilineTextAlignment(.center)
                            }.padding(24).frame(maxWidth: .infinity)
                        }
                        ForEach(discovery.receivers) { receiver in
                            Button {
                                message = nil
                                if receiver.isPairing {
                                    pairing.start(receiver)
                                } else if let pin = receiver.fingerprint, pin == (try? PairingStore.receiver()) {
                                    connectOnce(receiver)
                                } else {
                                    message = "Windows’ta Mac ile eşleştir’i aç, sonra bilgisayarını burada seç."
                                }
                            } label: {
                                HStack {
                                    Image(systemName: "desktopcomputer")
                                        .font(.title2).foregroundStyle(.tint).accessibilityHidden(true)
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(receiver.name).font(.headline)
                                        Text(
                                            receiver.isPairing
                                                ? "İlk bağlantı · kısa kodla onayla"
                                                : (receiver.fingerprint != nil && receiver.fingerprint == trustedFingerprint
                                                    ? "Kayıtlı bilgisayar" : "Windows’ta eşleştirmeyi aç")
                                        )
                                        .font(.caption).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right").foregroundStyle(.secondary).accessibilityHidden(true)
                                }.padding(12).frame(maxWidth: .infinity)
                            }
                            .disabled(pairing.isBusy || (receiver.isPairing && pairing.pairedHost == receiver.host))
                        }
                    }
                }.frame(minHeight: 100, maxHeight: 240)
                HStack {
                    Button("Kapat") { dismiss() }.keyboardShortcut(.cancelAction)
                    Spacer()
                    Button("Yeniden ara") { discovery.start() }.disabled(pairing.isBusy)
                }
            }
        }
        .padding(24)
        .frame(minWidth: 440, idealWidth: 480, maxWidth: 620)
        .task {
            trustedFingerprint = try? PairingStore.receiver()
            discovery.start()
        }
        .onChange(of: pairing.pairedHost) { _, _ in
            trustedFingerprint = try? PairingStore.receiver()
            connectNewPairWhenReady()
        }
        .onChange(of: discovery.receivers) { _, _ in connectNewPairWhenReady() }
        .onDisappear {
            discovery.stop()
            pairing.cancel()
        }
    }

    private func connectNewPairWhenReady() {
        guard let host = pairing.pairedHost,
            let pin = try? PairingStore.receiver(),
            let receiver = discovery.receivers.first(where: {
                $0.host == host && !$0.isPairing && $0.fingerprint == pin
            })
        else { return }
        connectOnce(receiver)
    }

    private func connectOnce(_ receiver: DiscoveredReceiver) {
        guard !didConnect else { return }
        didConnect = true
        connect(receiver)
        dismiss()
    }
}
