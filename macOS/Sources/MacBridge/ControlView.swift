import CoreGraphics
import SwiftUI

struct ControlView: View {
    let session: DisplaySession
    @Environment(\.scenePhase) private var scenePhase
    @State private var permissionGranted = false
    @State private var frameRate = 60
    @State private var streamFrameRate = 60
    @State private var receiverHost = ""
    @State private var addingScreen = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Label("MacBridge", systemImage: "display.2")
                    .font(.title2.weight(.semibold))
                Text("Windows ile eşleştir, ardından sanal ekran görüntüsünü gönder.")
                    .foregroundStyle(.secondary)
                if session.experiment.isRunning || session.experiment.hasFinished {
                    GroupBox(session.experiment.isRunning ? "Deney sürüyor" : "Deney tamamlandı") {
                        VStack(spacing: 8) {
                            LabeledContent("Gelen kare", value: session.experiment.statistics.receivedFrames.formatted())
                            LabeledContent("Kodlanan kare", value: session.experiment.statistics.encodedFrames.formatted())
                            LabeledContent("Atlanan kare", value: session.experiment.statistics.skippedFrames.formatted())
                            LabeledContent("Geçen süre", value: "\(session.experiment.elapsedSeconds) sn")
                        }
                        .frame(maxWidth: .infinity)
                        .monospacedDigit()
                        .padding(8)
                        .accessibilityElement(children: .combine)
                    }
                }
                Button("Ekran ekle…", systemImage: "display.badge.plus") { addingScreen = true }
                    .buttonStyle(.borderedProminent)
                    .disabled(session.isBusy || session.isStreaming)
                DisclosureGroup("Gelişmiş bağlantı ve tanılama") {
                PairingView()
                    .disabled(session.isBusy || session.isStreaming)
                GroupBox("Windows’a görüntü aktar") {
                    VStack(alignment: .leading, spacing: 12) {
                        TextField("Windows’un yerel IPv4 adresi", text: $receiverHost)
                            .disabled(session.isBusy || session.isStreaming)
                        Picker("Aktarım kare hızı üst sınırı", selection: $streamFrameRate) {
                            Text("30 FPS").tag(30)
                            Text("60 FPS").tag(60)
                        }.pickerStyle(.segmented).disabled(session.isBusy || session.isStreaming)
                        if session.isStreaming {
                            Text("1080p · \(streamFrameRate) FPS üst sınırı · karşılıklı TLS")
                            Button("Aktarımı durdur") { Task { await session.stop() } }
                        } else {
                            Button("Görüntü gönder (30 sn)") { session.startStreaming(host: receiverHost, frameRate: streamFrameRate) }
                                .disabled(session.isBusy || session.experiment.isRunning || !permissionGranted)
                        }
                        Text("Windows’ta önce görüntü alıcısını başlat. Yalnızca MacBridge sanal ekranı gönderilir.")
                            .font(.callout).foregroundStyle(.secondary)
                        if session.streamedFrames > 0 { Text("Windows’un onayladığı kare: \(session.streamedFrames)") }
                        if let error = session.streamError { Text(error).foregroundStyle(.red).textSelection(.enabled) }
                    }.padding(8)
                }
                }
                GroupBox("Sanal ekran") {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(session.isBusy ? "İşlem sürüyor…" :
                             (session.hasDisplay ? "Açık · 1920 × 1080" : "Kapalı"))
                        HStack {
                            Button("Ekran oluştur") { session.start() }
                                .disabled(session.isBusy || session.hasDisplay)
                            Button("Ekranı kaldır") { Task { await session.stop() } }
                                .disabled(session.isBusy || !session.hasDisplay)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(8)
                }
                GroupBox("Ekran kaydı izni") {
                    HStack {
                        Label(permissionGranted ? "İzin hazır" : "İzin gerekiyor",
                              systemImage: permissionGranted ? "checkmark.circle" : "lock")
                        Spacer()
                        Button("İzin ver…") {
                            session.requestScreenPermission()
                            permissionGranted = CGPreflightScreenCaptureAccess()
                        }
                        .disabled(permissionGranted || session.isBusy || session.experiment.isRunning)
                    }
                    .padding(8)
                }
                GroupBox("Yerel görüntü deneyi") {
                    VStack(alignment: .leading, spacing: 12) {
                        Picker("Kare hızı üst sınırı", selection: $frameRate) {
                            Text("30 FPS").tag(30)
                            Text("60 FPS").tag(60)
                        }
                        .pickerStyle(.segmented)
                        .disabled(session.experiment.isRunning || session.isBusy)
                        if session.experiment.isRunning {
                            ProgressView(value: Double(session.experiment.elapsedSeconds), total: Double(session.experiment.durationSeconds))
                            Button("Deneyi durdur") { Task { await session.stopExperiment() } }
                                .disabled(session.isBusy)
                        } else {
                            Button("Deneyi başlat") { session.startExperiment(frameRate: frameRate) }
                                .buttonStyle(.borderedProminent)
                                .disabled(!permissionGranted || !session.hasDisplay || session.isBusy || session.experiment.isTransitioning)
                        }
                        Text("Görüntü kaydedilmez veya gönderilmez.")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                    .padding(8)
                }
                if let message = session.errorMessage ?? session.experiment.errorMessage {
                    Label(message, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.red)
                        .textSelection(.enabled)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(24)
        }
        .frame(minWidth: 420, minHeight: 560)
        .sheet(isPresented: $addingScreen) {
            EasyPairingView { receiver in
                receiverHost = receiver.host
                if CGPreflightScreenCaptureAccess() {
                    session.startStreaming(host: receiver.host, port: receiver.port, frameRate: streamFrameRate)
                } else {
                    session.requestScreenPermission()
                    permissionGranted = CGPreflightScreenCaptureAccess()
                }
            }
        }
        .task { permissionGranted = CGPreflightScreenCaptureAccess() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { permissionGranted = CGPreflightScreenCaptureAccess() }
        }
    }
}
