import CoreGraphics
import Foundation
import Observation
import VirtualDisplayBridge

@MainActor
@Observable
final class DisplaySession {
    let experiment = CaptureExperiment()
    @ObservationIgnored private(set) var systemPauseCount = 0
    @ObservationIgnored private(set) var displayChangeStopCount = 0
    private(set) var displayID: CGDirectDisplayID = 0
    private(set) var isBusy = false
    private(set) var isStreaming = false
    private(set) var streamError: String?
    private(set) var streamedFrames = 0
    private(set) var streamStatistics: VideoTransferStatistics?
    @ObservationIgnored private var videoLink: VideoLink?
    private(set) var errorMessage: String?
    @ObservationIgnored private let bridge = MBVirtualDisplay()
    @ObservationIgnored private var stopOperation: Task<Void, Never>?
    private var isStopping: Bool { stopOperation != nil }
    @ObservationIgnored private var operation: Task<Void, Never>?
    @ObservationIgnored private let placementDefaults: UserDefaults?
    @ObservationIgnored private var placementReady = false
    @ObservationIgnored private var placementReference: (id: CGDirectDisplayID, bounds: CGRect, identity: String)?

    private(set) var isScreenLocked = false
    private(set) var isSystemSleeping = false
    private(set) var isDisplaySleeping = false
    private(set) var isSessionInactive = false
    var canStartSession: Bool {
        !isScreenLocked && !isSystemSleeping && !isDisplaySleeping && !isSessionInactive
    }

    var hasDisplay: Bool { displayID != 0 }

    init(placementDefaults: UserDefaults? = .standard) {
        self.placementDefaults = placementDefaults
        experiment.onStopped = { [weak self] in
            guard let self, self.isStreaming, let link = self.videoLink else { return }
            Task {
                await link.finish()
                self.streamStatistics = link.statistics
                self.streamedFrames = link.statistics.frames
                await self.stop()
            }
        }
        experiment.onRuntimeFailure = { [weak self] in
            guard let self else { return }
            self.experiment.suspendImmediately()
            self.videoLink?.close()
            Task { await self.stop() }
        }
    }

    func start() {
        guard canStartSession, !isBusy, !isStopping, !hasDisplay else { return }
        errorMessage = nil
        isBusy = true
        operation = Task { [self] in
            defer { if !isStopping { isBusy = false } }
            do { try await createOwnedDisplay() }
            catch is CancellationError { }
            catch { errorMessage = error.localizedDescription }
        }
    }

    private func createOwnedDisplay() async throws {
        try Task.checkCancellation()
        let anchorID = CGMainDisplayID()
        placementReference = (anchorID, CGDisplayBounds(anchorID), placementAnchor(anchorID))
        guard bridge.createDisplay() else { throw ProbeFailure(bridge.lastError.map(L10n.text) ?? L10n.s("Could not create the virtual display.")) }
        displayID = bridge.displayID
        do {
            guard try await waitForDisplay(displayID, online: true), try await extendDisplay(),
                  CGDisplayIsInMirrorSet(displayID) == 0,
                  CGDisplayPixelsWide(displayID) == 1920, CGDisplayPixelsHigh(displayID) == 1080 else {
                throw ProbeFailure(L10n.s("Could not verify a 1920 × 1080 extended display."))
            }
            placementReady = true
        } catch {
            bridge.removeDisplay()
            if (try? await waitForDisplay(displayID, online: false)) == true { displayID = 0 }
            throw error
        }
    }

    func startStreaming(host: String, port: UInt16 = 54433, durationSeconds: Int? = nil, frameRate: Int = 60, collectTimings: Bool = false,
                        diagnosticFingerprint: String? = nil,
                        prepareDisplay: (@MainActor (CGDirectDisplayID) throws -> Void)? = nil) {
        guard canStartSession, !isBusy, !isStopping, !experiment.isRunning, !experiment.isTransitioning else { return }
        errorMessage = nil
        streamError = nil
        streamedFrames = 0
        streamStatistics = nil
        isBusy = true
        operation = Task { [self] in
            defer { if !isStopping { isBusy = false } }
            do {
                try Task.checkCancellation()
                guard frameRate == 30 || frameRate == 60 else { throw MediaPipelineError.invalidFrameRate }
                if let durationSeconds {
                    guard (1...30).contains(durationSeconds) else { throw MediaPipelineError.invalidDuration }
                }
                guard CGPreflightScreenCaptureAccess() else { throw MediaPipelineError.permissionRequired }
                guard let identity = try PairingStore.identity() else { throw ProbeFailure(L10n.s("The Mac identity is not ready yet.")) }
                let pin: String
                if let diagnosticFingerprint {
                    guard host == "127.0.0.1", durationSeconds != nil, prepareDisplay != nil, !hasDisplay else {
                        throw ProbeFailure(L10n.s("An explicit diagnostic pin is only allowed for a local synthetic test."))
                    }
                    pin = diagnosticFingerprint
                } else {
                    guard let approved = try PairingStore.receiver() else { throw ProbeFailure(L10n.s("Approve the Windows identity first.")) }
                    pin = approved
                }
                let options = try ReceiverProbeOptions(arguments: ["--probe-receiver", "--host=\(host)", "--port=\(port)", "--fingerprint=\(pin)"])
                let link = try VideoLink(options: options, identity: identity, frameRate: frameRate, collectTimings: collectTimings)
                videoLink = link
                try await link.connect()
                try Task.checkCancellation()
                guard canStartSession else { throw ProbeFailure(L10n.s("The session is not active.")) }
                if !hasDisplay { try await createOwnedDisplay() }
                guard bridge.displayID == displayID else { throw MediaPipelineError.invalidDisplay }
                try prepareDisplay?(displayID)
                await experiment.start(displayID: displayID, frameRate: frameRate, durationSeconds: durationSeconds,
                                       videoLink: link, externalFailure: { link.failureMessage })
                guard experiment.isRunning else { throw ProbeFailure(experiment.errorMessage ?? L10n.s("Could not start video streaming.")) }
                isStreaming = true
            } catch {
                if !Task.isCancelled && !(error is CancellationError) { streamError = error.localizedDescription }
                videoLink?.close()
                // Run cleanup after this operation has returned; never await ourselves.
                Task { await self.stop() }
            }
        }
    }

    func requestScreenPermission() {
        if !CGRequestScreenCaptureAccess() {
            errorMessage = L10n.s("Allow screen recording in System Settings > Privacy & Security, then reopen the app.")
        } else {
            errorMessage = nil
        }
    }

    func startExperiment(frameRate: Int, durationSeconds: Int = 30) {
        guard canStartSession, !isBusy, !isStopping, hasDisplay, !experiment.isRunning, !experiment.isTransitioning else { return }
        guard bridge.displayID == displayID else {
            errorMessage = L10n.s("Could not verify the MacBridge display identity.")
            return
        }
        errorMessage = nil
        isBusy = true
        operation = Task { [self] in
            defer { if !isStopping { isBusy = false } }
            guard !Task.isCancelled else { return }
            await experiment.start(displayID: displayID, frameRate: frameRate, durationSeconds: durationSeconds)
        }
    }

    func stopExperiment() async {
        if isStreaming { await stop(); return }
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        await experiment.stop()
    }

    func handleSystemEvent(_ event: SystemSessionEvent) {
        switch event {
        case .locked: isScreenLocked = true
        case .unlocked: isScreenLocked = false; return
        case .willSleep: isSystemSleeping = true
        case .didWake: isSystemSleeping = false; return
        case .displaySleep: isDisplaySleeping = true
        case .displayWake: isDisplaySleeping = false; return
        case .inactive: isSessionInactive = true
        case .active: isSessionInactive = false; return
        }
        suspendForSystemEvent()
    }

    func suspendForSystemEvent() {
        // Gate new frames synchronously, before returning from the OS notification.
        systemPauseCount += 1
        experiment.suspendImmediately()
        videoLink?.close()
        operation?.cancel()
        Task {
            await stop()
            errorMessage = L10n.s("A system event stopped the session. Choose Add display to continue.")
        }
    }

    func handleDisplayChange() {
        guard hasDisplay, !isBusy, !isStopping else { return }
        let online = (try? isOnline(displayID)) == true
        guard !online || CGDisplayIsInMirrorSet(displayID) != 0 ||
                CGDisplayPixelsWide(displayID) != 1920 || CGDisplayPixelsHigh(displayID) != 1080 else {
            rememberPlacement()
            return
        }
        displayChangeStopCount += 1
        experiment.suspendImmediately()
        videoLink?.close()
        Task {
            await stop()
            errorMessage = L10n.s("The virtual display configuration changed; the session was stopped.")
        }
    }

    func stop() async {
        rememberPlacement()
        placementReady = false
        if let videoLink {
            if let failure = videoLink.failureMessage { streamError = failure }
            streamStatistics = videoLink.statistics
            streamedFrames = videoLink.statistics.frames
            videoLink.close()
            self.videoLink = nil
        }
        isStreaming = false
        if let stopOperation { await stopOperation.value; return }
        isBusy = true
        let pending = operation
        operation = nil
        pending?.cancel()
        let cleanup = Task { [self] in
            await pending?.value
            await experiment.stop()
            let previousID = displayID
            bridge.removeDisplay()
            guard previousID != 0 else { return }
            do {
                if try await waitForDisplay(previousID, online: false) {
                    displayID = 0
                    errorMessage = nil
                } else {
                    errorMessage = L10n.s("The display has not been removed yet. Try again or quit the app.")
                }
            } catch {
                errorMessage = L10n.s("Could not verify display removal.")
            }
        }
        stopOperation = cleanup
        await cleanup.value
        stopOperation = nil
        isBusy = false
    }

    private func extendDisplay() async throws -> Bool {
        // Creating a virtual display can temporarily make it the main display.
        // Use the physical reference captured before creation instead.
        guard let reference = placementReference else { return false }
        let bounds = reference.bounds
        let saved = placementDefaults?.data(forKey: DisplayPlacement.defaultsKey)
            .flatMap { try? JSONDecoder().decode(DisplayPlacement.self, from: $0) }
        let origin = saved?.origin(relativeTo: reference.identity, at: bounds.origin)
            ?? CGPoint(x: bounds.maxX, y: bounds.minY)
        for _ in 0..<60 {
            try Task.checkCancellation()
            if bridge.extendDisplay(at: origin) { return true }
            try await Task.sleep(for: .milliseconds(50))
        }
        return false
    }

    private func rememberPlacement() {
        guard placementReady, let placementDefaults, hasDisplay,
              (try? isOnline(displayID)) == true, CGDisplayIsInMirrorSet(displayID) == 0,
              CGDisplayPixelsWide(displayID) == 1920, CGDisplayPixelsHigh(displayID) == 1080 else { return }
        guard let reference = placementReference, reference.id != displayID,
              (try? isOnline(reference.id)) == true,
              let placement = DisplayPlacement(anchor: reference.identity,
                  origin: CGDisplayBounds(displayID).origin, anchorOrigin: CGDisplayBounds(reference.id).origin),
              let data = try? JSONEncoder().encode(placement) else { return }
        if let previous = placementDefaults.data(forKey: DisplayPlacement.defaultsKey),
           (try? JSONDecoder().decode(DisplayPlacement.self, from: previous)) == placement { return }
        placementDefaults.set(data, forKey: DisplayPlacement.defaultsKey)
    }

    private func placementAnchor(_ id: CGDirectDisplayID) -> String {
        "\(CGDisplayVendorNumber(id)):\(CGDisplayModelNumber(id)):\(CGDisplaySerialNumber(id)):\(CGDisplayIsBuiltin(id)):\(CGDisplayPixelsWide(id))x\(CGDisplayPixelsHigh(id))"
    }

    private func isOnline(_ id: CGDirectDisplayID) throws -> Bool {
        var displays = [CGDirectDisplayID](repeating: 0, count: 32)
        var count: UInt32 = 0
        guard CGGetOnlineDisplayList(UInt32(displays.count), &displays, &count) == .success else {
            throw CocoaError(.featureUnsupported)
        }
        return displays.prefix(Int(count)).contains(id)
    }

    // Bounded readiness checks during transitions only; no timer runs while idle.
    private func waitForDisplay(_ id: CGDirectDisplayID, online: Bool) async throws -> Bool {
        for _ in 0..<60 {
            try Task.checkCancellation()
            if try isOnline(id) == online { return true }
            _ = bridge.synchronizeDisplayList()
            try await Task.sleep(for: .milliseconds(50))
        }
        return try isOnline(id) == online
    }
}
