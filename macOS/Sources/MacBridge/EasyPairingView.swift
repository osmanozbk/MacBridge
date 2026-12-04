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
            Label(L10n.s("Add display"), systemImage: "display.badge.plus")
                .font(.title2.weight(.semibold))
            Text(L10n.s("One network. Two computers. More room to work."))
                .font(.callout).foregroundStyle(.secondary)
            if let code = pairing.code {
                Text(pairing.awaitingApproval ? L10n.s("Compare this code with the Windows screen.") : pairing.status)
                Text(code)
                    .font(.system(size: 38, weight: .medium, design: .monospaced))
                    .accessibilityLabel(L10n.s("Pairing code ") + code.map(String.init).joined(separator: " "))
                Text(L10n.s("This pairing replaces any previously saved device."))
                    .font(.callout).foregroundStyle(.secondary)
                HStack {
                    Button(L10n.s("Cancel")) { pairing.cancel() }.keyboardShortcut(.cancelAction)
                    Spacer()
                    Button(L10n.s("Same code, pair")) { pairing.answer(true) }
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
                                Text(L10n.s("Find your Windows computer")).font(.headline)
                                Text(L10n.s("Open MacBridge on Windows. Make sure both devices are on the same network."))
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
                                    message = L10n.s("Choose Pair with Mac on Windows, then select your computer here.")
                                }
                            } label: {
                                HStack {
                                    Image(systemName: "desktopcomputer")
                                        .font(.title2).foregroundStyle(.tint).accessibilityHidden(true)
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(receiver.name).font(.headline)
                                        Text(
                                            receiver.isPairing
                                                ? L10n.s("First connection · confirm a short code")
                                                : (receiver.fingerprint != nil && receiver.fingerprint == trustedFingerprint
                                                    ? L10n.s("Saved computer") : L10n.s("Start pairing on Windows"))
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
                    Button(L10n.s("Close")) { dismiss() }.keyboardShortcut(.cancelAction)
                    Spacer()
                    Button(L10n.s("Search again")) { discovery.start() }.disabled(pairing.isBusy)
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
