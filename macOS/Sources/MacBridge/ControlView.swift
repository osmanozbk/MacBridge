import CoreGraphics
import SwiftUI

struct ControlView: View {
    let session: DisplaySession
    @Environment(\.scenePhase) private var scenePhase
    @State private var permissionGranted = false
    @State private var frameRate = 60
    @AppStorage("appearancePreference") private var appearancePreference = "system"
    @AppStorage("preferredStreamFrameRate") private var streamFrameRate = 60
    @AppStorage("hasSeenQuickStart") private var hasSeenQuickStart = false
    @State private var showingSetup = false
    @State private var receiverHost = ""
    @State private var addingScreen = false

    private var status: String {
        if session.isBusy { return "Hazırlanıyor" }
        if session.isStreaming { return "Görüntü aktarılıyor" }
        if session.experiment.isRunning { return "Yerel deney çalışıyor" }
        if !permissionGranted { return "Ekran izni bekleniyor" }
        return session.hasDisplay ? "Sanal ekran açık" : "Bağlantıya hazır"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                HStack(spacing: 12) {
                    Image(systemName: "display.2")
                        .font(.title2).foregroundStyle(.tint)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("MacBridge").font(.title2.weight(.semibold))
                        Text("Daha fazla alan. Aynı Mac.").font(.callout).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Kurulum ve yardım", systemImage: "questionmark.circle") { showingSetup = true }
                        .labelStyle(.iconOnly).buttonStyle(.borderless).help("Kurulum ve yardım")
                }

                if !hasSeenQuickStart {
                    GroupBox {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Başlarken").font(.headline)
                            Text("Windows alıcısını aç, sonra Ekran ekle ile bilgisayarını seç. İlk bağlantıda iki ekrandaki kısa kodu onayla.")
                                .font(.callout).foregroundStyle(.secondary)
                            HStack {
                                Button("Kurulumu göster") { showingSetup = true }
                                Spacer()
                                Button("Anladım") { hasSeenQuickStart = true }
                            }
                        }.padding(8).frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

                GroupBox {
                    VStack(spacing: 20) {
                        Image(systemName: session.isStreaming ? "display.2" : "desktopcomputer")
                            .font(.system(size: 48, weight: .light))
                            .foregroundStyle(.tint)
                            .frame(height: 72)
                            .accessibilityHidden(true)
                        VStack(spacing: 8) {
                            Text(session.isStreaming ? "Çalışma alanın genişledi." : (permissionGranted ? "İkinci ekranın, hemen yanında." : "Önce Mac’ini hazırla."))
                                .font(.title3.weight(.semibold))
                            Text(session.isStreaming
                                 ? "Mac’inin sanal ekranı Windows’a aktarılıyor. Sen durdurana veya bağlantı kesilene kadar açık kalır."
                                 : (permissionGranted ? "Windows bilgisayarını aynı ağ üzerinden Mac’ine ikinci ekran olarak bağla." : "Sanal ekranı Windows’ta gösterebilmek için ekran kaydı izni gerekiyor."))
                                .font(.callout).foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        if session.isBusy {
                            ProgressView("Bağlantı hazırlanıyor…").controlSize(.small)
                            Button("Vazgeç") { Task { await session.stop() } }
                        } else if session.isStreaming {
                            Button("Aktarımı durdur", systemImage: "stop.fill") { Task { await session.stop() } }
                                .controlSize(.large)
                                .disabled(session.isBusy)
                        } else if !permissionGranted {
                            Button("Ekran izni ver…", systemImage: "lock.open") { requestPermission() }
                                .buttonStyle(.borderedProminent).controlSize(.large)
                        } else {
                            Button("Ekran ekle…", systemImage: "plus") { addingScreen = true }
                                .buttonStyle(.borderedProminent)
                                .controlSize(.large)
                                .disabled(session.isBusy || session.experiment.isRunning || session.experiment.isTransitioning)
                        }
                        Label(status, systemImage: session.isStreaming ? "checkmark.circle.fill" : "circle.dotted")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity)
                }

                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Görüntü").font(.subheadline.weight(.medium))
                        Text("1080p · Kare hızı üst sınırı").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 12)
                    Picker("Aktarım kare hızı üst sınırı", selection: $streamFrameRate) {
                        Text("30 FPS").tag(30)
                        Text("60 FPS").tag(60)
                    }
                    .pickerStyle(.segmented).labelsHidden().frame(width: 154)
                    .disabled(session.isBusy || session.isStreaming)
                }

                if let message = session.streamError ?? session.errorMessage ?? session.experiment.errorMessage {
                    Label(message, systemImage: "exclamationmark.triangle")
                        .font(.callout).foregroundStyle(.red).textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if session.experiment.isRunning || session.experiment.hasFinished {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(session.experiment.isRunning ? "Oturum sürüyor" : "Son oturum")
                                .font(.subheadline.weight(.medium))
                            Text("\(session.experiment.statistics.encodedFrames.formatted()) kare kodlandı · \(session.experiment.elapsedSeconds) sn")
                                .font(.caption).foregroundStyle(.secondary).monospacedDigit()
                        }
                        Spacer()
                        if session.experiment.isRunning {
                            Button("Durdur") { Task { await session.stopExperiment() } }.disabled(session.isBusy)
                        }
                    }
                }

                Divider()
                DisclosureGroup("Araçlar ve tanılama") {
                    VStack(alignment: .leading, spacing: 18) {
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
                                    .disabled(!permissionGranted || !session.hasDisplay || session.isBusy || session.experiment.isRunning || session.experiment.isTransitioning)
                                Text("Bu testte görüntü kaydedilmez veya gönderilmez.")
                                    .font(.caption).foregroundStyle(.secondary)
                                if session.experiment.hasFinished || session.experiment.isRunning {
                                    LabeledContent("Gelen / Atlanan", value: "\(session.experiment.statistics.receivedFrames) / \(session.experiment.statistics.skippedFrames)")
                                        .font(.caption).monospacedDigit()
                                }
                            }.padding(8)
                        }
                        GroupBox("Elle bağlantı") {
                            VStack(alignment: .leading, spacing: 12) {
                                TextField("Windows’un yerel IPv4 adresi", text: $receiverHost)
                                    .textFieldStyle(.roundedBorder).disabled(session.isBusy || session.isStreaming)
                                Button("Görüntü gönder") { session.startStreaming(host: receiverHost, frameRate: streamFrameRate) }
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

                Label(permissionGranted ? "İzin hazır · Yalnızca sanal ekran paylaşılır" : "Yalnızca MacBridge sanal ekranı paylaşılır",
                      systemImage: permissionGranted ? "checkmark.shield" : "display")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .padding(28)
            .frame(maxWidth: 620)
            .frame(maxWidth: .infinity)
        }
        .frame(minWidth: 440, minHeight: 540)
        .preferredColorScheme(appearancePreference == "light" ? .light : appearancePreference == "dark" ? .dark : nil)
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
        .sheet(isPresented: $showingSetup) {
            SetupView(permissionGranted: permissionGranted, requestPermission: requestPermission)
        }
        .task {
            permissionGranted = CGPreflightScreenCaptureAccess()
            if streamFrameRate != 30 && streamFrameRate != 60 { streamFrameRate = 60 }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { permissionGranted = CGPreflightScreenCaptureAccess() }
        }
    }

    private func requestPermission() {
        session.requestScreenPermission()
        permissionGranted = CGPreflightScreenCaptureAccess()
    }
}
