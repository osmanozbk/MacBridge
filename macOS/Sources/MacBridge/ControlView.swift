import CoreGraphics
import SwiftUI

struct ControlView: View {
    let session: DisplaySession
    let browserSharing: BrowserSharing
    @State private var showingBrowser = false
    @AppStorage("connectionMethod") private var connectionMethod = "app"
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("appearancePreference") private var appearancePreference = "system"
    @State private var permissionGranted = false
    @State private var showingSetup = false
    @State private var addingScreen = false
    @State private var receiverName: String?
    @State private var openScreenPickerAfterSetup = false

    var body: some View {
        ScrollView {
            VStack(spacing: 30) {
                Picker("Bağlantı yöntemi", selection: $connectionMethod) {
                    Text("Uygulama ile").tag("app")
                    Text("Tarayıcı ile").tag("browser")
                }
                .pickerStyle(.segmented)
                .disabled(session.isBusy || session.isStreaming || browserSharing.isActive)

                if connectionMethod == "browser" {
                    BrowserConnectionCard(sharing: browserSharing, permissionGranted: permissionGranted,
                                          requestPermission: requestPermission, showConnection: { showingBrowser = true })
                } else {
                    ConnectionCard(
                        session: session, permissionGranted: permissionGranted,
                        receiverName: browserSharing.isActive ? "Web tarayıcısı" : receiverName, requestPermission: requestPermission,
                        addScreen: { addingScreen = true }, canAddScreen: !browserSharing.isActive)
                }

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
        .background(Color(nsColor: .windowBackgroundColor))
        .toolbar {
            ToolbarItemGroup {
                Button("Ekran ayarları", systemImage: "slider.horizontal.3") {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.Displays-Settings.extension") {
                        NSWorkspace.shared.open(url)
                    }
                }.help("macOS ekran ayarlarını aç")
                Button("Kurulum ve yardım", systemImage: "questionmark.circle") { showingSetup = true }
                    .help("Kurulum ve yardım")
            }
        }
        .onChange(of: browserSharing.requestSource) { _, source in
            if source != nil { showingBrowser = true }
        }
        .sheet(isPresented: $showingBrowser) { BrowserSharingView(sharing: browserSharing) }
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
