import CoreGraphics
import SwiftUI

struct ControlView: View {
    let session: DisplaySession
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("appearancePreference") private var appearancePreference = "system"
    @State private var permissionGranted = false
    @State private var showingSetup = false
    @State private var addingScreen = false
    @State private var receiverName: String?
    @State private var openScreenPickerAfterSetup = false

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 6) {
                    Label("MacBridge", systemImage: "display.2")
                        .font(.title2.weight(.semibold))
                    Text(L10n.s("Wireless second display")).font(.callout).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)

                ConnectionCard(
                    session: session, permissionGranted: permissionGranted,
                    receiverName: receiverName, requestPermission: requestPermission,
                    addScreen: { addingScreen = true })

                if let message = session.streamError ?? session.errorMessage ?? session.experiment.errorMessage {
                    VStack(alignment: .leading, spacing: 8) {
                        Label(message, systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.red).textSelection(.enabled)
                        Button(L10n.s("Connection help")) { showingSetup = true }.buttonStyle(.borderless)
                    }
                    .font(.callout).frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                }

                Divider()
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: permissionGranted ? "checkmark.shield" : "lock.shield").accessibilityHidden(true)
                    Text(permissionGranted ? L10n.s("Screen permission ready") : L10n.s("Sharing is in your control"))
                    Spacer()
                    Text(L10n.s("Second display only")).foregroundStyle(.tertiary)
                }
                .font(.caption).foregroundStyle(.secondary)

                if DeveloperTools.isEnabled {
                    DeveloperToolsView(session: session, permissionGranted: permissionGranted) { host in
                        receiverName = nil
                        session.startStreaming(host: host, frameRate: 60)
                    }
                }
            }
            .padding(24)
            .frame(maxWidth: 480)
            .frame(maxWidth: .infinity)
        }
        .background { StudioBackdrop().ignoresSafeArea() }
        .toolbar {
            ToolbarItemGroup {
                Button(L10n.s("Display settings"), systemImage: "slider.horizontal.3") {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.Displays-Settings.extension") {
                        NSWorkspace.shared.open(url)
                    }
                }.help(L10n.s("Open macOS display settings"))
                Button(L10n.s("Setup and help"), systemImage: "questionmark.circle") { showingSetup = true }
                    .help(L10n.s("Setup and help"))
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
