import SwiftUI

/// Kept for local troubleshooting; absent from the daily interface by default.
struct DeveloperToolsView: View {
    let session: DisplaySession
    let permissionGranted: Bool
    let connectManually: (String) -> Void
    @State private var frameRate = 60
    @State private var receiverHost = ""

    var body: some View {
        DisclosureGroup("Araçlar ve tanılama") {
            VStack(alignment: .leading, spacing: 18) {
                if session.experiment.isRunning || session.experiment.hasFinished {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(session.experiment.isRunning ? "Oturum sürüyor" : "Son oturum")
                                .font(.subheadline.weight(.medium))
                            Text(
                                "\(session.experiment.statistics.encodedFrames.formatted()) kare kodlandı · \(session.experiment.elapsedSeconds) sn"
                            )
                            .font(.caption).foregroundStyle(.secondary).monospacedDigit()
                        }
                        Spacer()
                        if session.experiment.isRunning {
                            Button("Durdur") { Task { await session.stopExperiment() } }.disabled(session.isBusy)
                        }
                    }
                }

                GroupBox("Sanal ekran") {
                    HStack {
                        Label(session.hasDisplay ? "1920 × 1080 · Açık" : "Kapalı", systemImage: "display")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Oluştur") { session.start() }.disabled(session.isBusy || session.hasDisplay)
                        Button("Kaldır") { Task { await session.stop() } }.disabled(session.isBusy || !session.hasDisplay)
                    }.padding(8)
                }
                GroupBox("Yerel görüntü deneyi") {
                    VStack(alignment: .leading, spacing: 12) {
                        Picker("Kare hızı üst sınırı", selection: $frameRate) {
                            Text("30 FPS").tag(30)
                            Text("60 FPS").tag(60)
                        }.pickerStyle(.segmented).disabled(session.experiment.isRunning || session.isBusy)
                        Button("30 saniyelik deneyi başlat") { session.startExperiment(frameRate: frameRate) }
                            .disabled(
                                !permissionGranted || !session.hasDisplay || session.isBusy || session.experiment.isRunning
                                    || session.experiment.isTransitioning)
                        Text("Bu testte görüntü kaydedilmez veya gönderilmez.")
                            .font(.caption).foregroundStyle(.secondary)
                        if session.experiment.hasFinished || session.experiment.isRunning {
                            LabeledContent(
                                "Gelen / Atlanan",
                                value:
                                    "\(session.experiment.statistics.receivedFrames) / \(session.experiment.statistics.skippedFrames)"
                            )
                            .font(.caption).monospacedDigit()
                        }
                    }.padding(8)
                }
                GroupBox("Elle bağlantı") {
                    VStack(alignment: .leading, spacing: 12) {
                        TextField("Windows’un yerel IPv4 adresi", text: $receiverHost)
                            .textFieldStyle(.roundedBorder).disabled(session.isBusy || session.isStreaming)
                        Button("Görüntü gönder") {
                            connectManually(receiverHost)
                        }
                        .disabled(session.isBusy || session.isStreaming || session.experiment.isRunning || !permissionGranted)
                        if session.streamedFrames > 0 {
                            Text("Windows’un onayladığı kare: \(session.streamedFrames)").font(.caption).monospacedDigit()
                        }
                    }.padding(8)
                }
                PairingView().disabled(session.isBusy || session.isStreaming)
            }.padding(.top, 14)
        }
        .font(.callout)

    }
}
