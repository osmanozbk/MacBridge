import SwiftUI

struct ConnectionCard: View {
    let session: DisplaySession
    let permissionGranted: Bool
    let receiverName: String?
    let requestPermission: () -> Void
    let addScreen: () -> Void

    private var title: String {
        if session.isBusy { return L10n.s("Getting ready") }
        if session.isStreaming { return L10n.s("Your workspace just grew") }
        if session.experiment.isRunning { return L10n.s("Local experiment running") }
        if !permissionGranted { return L10n.s("Set up your Mac") }
        return L10n.s("Connect your display")
    }

    private var detail: String {
        if session.isBusy { return L10n.s("Preparing the connection and display.") }
        if session.isStreaming { return L10n.s("Move your windows to the second display. Keep working on your Mac as usual.") }
        if session.experiment.isRunning { return L10n.s("This experiment does not send video to Windows.") }
        if !permissionGranted { return L10n.s("macOS screen recording permission is required to share the second display.") }
        return L10n.s("Use your Windows computer as a second display for your Mac. On the same local network.")
    }

    var body: some View {
        VStack(spacing: 22) {
            DisplayArtwork()
            VStack(spacing: 10) {
                Text(title).font(.system(.title, design: .default, weight: .semibold))
                    .fixedSize(horizontal: false, vertical: true)
                Text(detail).font(.callout).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(.center)

            if session.isStreaming {
                HStack(spacing: 10) {
                    Image(systemName: "desktopcomputer").foregroundStyle(.blue).accessibilityHidden(true)
                    Text(receiverName ?? L10n.s("Windows computer")).font(.callout.weight(.medium))
                    Spacer(minLength: 8)
                    Label(L10n.s("Connected"), systemImage: "checkmark.circle.fill")
                        .font(.caption).foregroundStyle(.green)
                }
                .padding(14)
                .background(.quaternary.opacity(0.45), in: .rect(cornerRadius: 12))
            }

            Group {
                if session.isBusy {
                    HStack {
                        ProgressView().controlSize(.small)
                        Spacer()
                        Button(L10n.s("Cancel")) { Task { await session.stop() } }.nativeActionStyle()
                    }
                } else if session.isStreaming {
                    Button {
                        Task { await session.stop() }
                    } label: {
                        Label(L10n.s("Disconnect"), systemImage: "stop.fill").frame(maxWidth: .infinity)
                    }
                    .nativeActionStyle().controlSize(.large)
                } else if session.experiment.isRunning || session.experiment.isTransitioning {
                    Button(L10n.s("Stop local experiment")) { Task { await session.stopExperiment() } }
                        .nativeActionStyle()
                        .disabled(session.experiment.isTransitioning)
                } else if !permissionGranted {
                    Button(action: requestPermission) {
                        Label(L10n.s("Allow screen recording…"), systemImage: "lock.open").frame(maxWidth: .infinity)
                    }
                    .nativeActionStyle(prominent: true, monochrome: true).controlSize(.large)
                } else {
                    Button(action: addScreen) {
                        Label(L10n.s("Add display…"), systemImage: "plus").frame(maxWidth: .infinity)
                    }
                    .nativeActionStyle(prominent: true, monochrome: true).controlSize(.large)
                    .disabled(!session.canStartSession)
                }
            }
        }
        .padding(.horizontal, 8)
    }
}
