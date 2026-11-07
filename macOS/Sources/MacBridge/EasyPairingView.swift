import SwiftUI

struct EasyPairingView: View {
    let connect: (DiscoveredReceiver) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var discovery = ReceiverDiscovery()
    @State private var pairing = EasyPairingModel()
    @State private var message: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Ekran ekle").font(.title2.bold())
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
                        .buttonStyle(.borderedProminent)
                        .disabled(!pairing.awaitingApproval)
                }
            } else {
                Text(pairing.isBusy ? pairing.status : (message ?? discovery.status))
                    .foregroundStyle(.secondary)
                if !pairing.status.isEmpty && !pairing.isBusy {
                    Text(pairing.status).textSelection(.enabled)
                }
                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(discovery.receivers) { receiver in
                            Button {
                                message = nil
                                if receiver.isPairing { pairing.start(receiver) }
                                else if let pin = receiver.fingerprint, pin == (try? PairingStore.receiver()) {
                                    connect(receiver)
                                    dismiss()
                                } else { message = "Windows’ta Mac ile eşleştir’i aç, sonra bilgisayarını burada seç." }
                            } label: {
                                HStack {
                                    Label(receiver.name, systemImage: "desktopcomputer")
                                    Spacer()
                                    Text(receiver.isPairing ? "Eşleştir" : "Bağlan")
                                }.padding(8).frame(maxWidth: .infinity)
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
        .task { discovery.start() }
        .onDisappear { discovery.stop(); pairing.cancel() }
    }
}
