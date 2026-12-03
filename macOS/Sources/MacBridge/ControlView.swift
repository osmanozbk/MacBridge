import CoreGraphics
import SwiftUI

struct ControlView: View {
    let session: DisplaySession
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage("appearancePreference") private var appearancePreference = "system"
    @State private var permissionGranted = false
    @State private var showingSetup = false
    @State private var addingScreen = false
    @State private var receiverName: String?
    @State private var openScreenPickerAfterSetup = false

    var body: some View {
        ScrollView {
            VStack(spacing: 30) {
                HStack {
                    HStack(spacing: 8) {
                        Image(systemName: "display.2").foregroundStyle(.blue).accessibilityHidden(true)
                        Text("MacBridge").font(.headline)
                    }
                    Spacer()
                    Button("Kurulum ve yardım", systemImage: "questionmark.circle") { showingSetup = true }
                        .labelStyle(.iconOnly).buttonStyle(.borderless).help("Kurulum ve yardım")
                }

                ConnectionCard(
                    session: session, permissionGranted: permissionGranted,
                    receiverName: receiverName, requestPermission: requestPermission,
                    addScreen: { addingScreen = true })

                if let message = session.streamError ?? session.errorMessage ?? session.experiment.errorMessage {
                    VStack(alignment: .leading, spacing: 8) {
                        Label(message, systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.red).textSelection(.enabled)
                        Button("Bağlantı yardımı") { showingSetup = true }.buttonStyle(.borderless)
                    }
                    .font(.callout).frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                }

                Divider()
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: permissionGranted ? "checkmark.shield" : "lock.shield").accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(permissionGranted ? "Ekran izni hazır" : "Paylaşım senin kontrolünde")
                        Text("Yalnızca ikinci ekranın paylaşılır.").foregroundStyle(.tertiary)
                    }
                    Spacer()
                    Button("Ekran ayarları", systemImage: "slider.horizontal.3") {
                        if let url = URL(string: "x-apple.systempreferences:com.apple.Displays-Settings.extension") {
                            NSWorkspace.shared.open(url)
                        }
                    }.labelStyle(.iconOnly).buttonStyle(.borderless).help("macOS ekran ayarlarını aç")
                }
                .font(.caption).foregroundStyle(.secondary)

                if DeveloperTools.isEnabled {
                    DeveloperToolsView(session: session, permissionGranted: permissionGranted) { host in
                        receiverName = nil
                        session.startStreaming(host: host, frameRate: 60)
                    }
                }
            }
            .padding(28)
            .frame(maxWidth: 480)
            .frame(maxWidth: .infinity)
        }
        .background {
            ZStack {
                LinearGradient(
                    colors: colorScheme == .dark
                        ? [Color(red: 0.095, green: 0.105, blue: 0.13), Color(red: 0.035, green: 0.04, blue: 0.05)]
                        : [Color(red: 0.965, green: 0.975, blue: 0.995), Color(nsColor: .windowBackgroundColor)],
                    startPoint: .topLeading, endPoint: .bottomTrailing)
            }
        }
        .frame(minWidth: 380, minHeight: 520)
        .preferredColorScheme(appearancePreference == "light" ? .light : appearancePreference == "dark" ? .dark : nil)
        .sheet(isPresented: $addingScreen) {
            EasyPairingView { receiver in
                receiverName = receiver.name
                if CGPreflightScreenCaptureAccess() {
                    session.startStreaming(host: receiver.host, port: receiver.port, frameRate: 60)
                } else {
                    requestPermission()
                }
            }
        }
        .sheet(
            isPresented: $showingSetup,
            onDismiss: {
                if openScreenPickerAfterSetup {
                    openScreenPickerAfterSetup = false
                    addingScreen = true
                }
            }
        ) {
            SetupView(
                permissionGranted: permissionGranted, requestPermission: requestPermission,
                chooseScreen: {
                    openScreenPickerAfterSetup = true
                    showingSetup = false
                },
                canChooseScreen: !session.isBusy && !session.isStreaming && !session.experiment.isRunning
                    && !session.experiment.isTransitioning && session.canStartSession)
        }
        .task { permissionGranted = CGPreflightScreenCaptureAccess() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { permissionGranted = CGPreflightScreenCaptureAccess() }
        }
    }

    private func requestPermission() {
        session.requestScreenPermission()
        permissionGranted = CGPreflightScreenCaptureAccess()
    }
}
