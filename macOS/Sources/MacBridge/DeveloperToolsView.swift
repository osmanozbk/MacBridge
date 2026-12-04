import SwiftUI

struct DeveloperToolsView: View {
    let session: DisplaySession
    let permissionGranted: Bool
    let connectManually: (String) -> Void
    @State private var frameRate = 60
    @State private var receiverHost = ""

    var body: some View {
        DisclosureGroup(L10n.s("Tools and diagnostics")) {
            VStack(alignment: .leading, spacing: 18) {
                if session.experiment.isRunning || session.experiment.hasFinished {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(session.experiment.isRunning ? L10n.s("Session running") : L10n.s("Last session"))
                                .font(.subheadline.weight(.medium))
                            Text(
                                L10n.s("\(session.experiment.statistics.encodedFrames.formatted()) frames encoded · \(session.experiment.elapsedSeconds) s")
                            )
                            .font(.caption).foregroundStyle(.secondary).monospacedDigit()
                        }
                        Spacer()
                        if session.experiment.isRunning {
                            Button(L10n.s("Stop")) { Task { await session.stopExperiment() } }.disabled(session.isBusy)
                        }
                    }
                }

                GroupBox(L10n.s("Virtual display")) {
                    HStack {
                        Label(session.hasDisplay ? L10n.s("1920 × 1080 · On") : L10n.s("Off"), systemImage: "display")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button(L10n.s("Create")) { session.start() }.disabled(session.isBusy || session.hasDisplay)
                        Button(L10n.s("Remove")) { Task { await session.stop() } }.disabled(session.isBusy || !session.hasDisplay)
                    }.padding(8)
                }
                GroupBox(L10n.s("Local video experiment")) {
                    VStack(alignment: .leading, spacing: 12) {
                        Picker(L10n.s("Frame rate limit"), selection: $frameRate) {
                            Text("30 FPS").tag(30)
                            Text("60 FPS").tag(60)
                        }.pickerStyle(.segmented).disabled(session.experiment.isRunning || session.isBusy)
                        Button(L10n.s("Start 30-second experiment")) { session.startExperiment(frameRate: frameRate) }
                            .disabled(
                                !permissionGranted || !session.hasDisplay || session.isBusy || session.experiment.isRunning
                                    || session.experiment.isTransitioning)
                        Text(L10n.s("This test does not save or transmit video."))
                            .font(.caption).foregroundStyle(.secondary)
                        if session.experiment.hasFinished || session.experiment.isRunning {
                            LabeledContent(
                                L10n.s("Received / Skipped"),
                                value:
                                    "\(session.experiment.statistics.receivedFrames) / \(session.experiment.statistics.skippedFrames)"
                            )
                            .font(.caption).monospacedDigit()
                        }
                    }.padding(8)
                }
                GroupBox(L10n.s("Manual connection")) {
                    VStack(alignment: .leading, spacing: 12) {
                        TextField(L10n.s("Windows local IPv4 address"), text: $receiverHost)
                            .textFieldStyle(.roundedBorder).disabled(session.isBusy || session.isStreaming)
                        Button(L10n.s("Send video")) {
                            connectManually(receiverHost)
                        }
                        .disabled(session.isBusy || session.isStreaming || session.experiment.isRunning || !permissionGranted)
                        if session.streamedFrames > 0 {
                            Text(L10n.s("Frames acknowledged by Windows: \(session.streamedFrames)")).font(.caption).monospacedDigit()
                        }
                    }.padding(8)
                }
                PairingView().disabled(session.isBusy || session.isStreaming)
            }.padding(.top, 14)
        }
        .font(.callout)

    }
}
