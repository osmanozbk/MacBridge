import CoreGraphics
import Observation
import VirtualDisplayBridge

@MainActor
@Observable
final class DisplaySession {
    let experiment = CaptureExperiment()
    @ObservationIgnored private(set) var systemPauseCount = 0
    @ObservationIgnored private(set) var displayChangeStopCount = 0
    private(set) var displayID: CGDirectDisplayID = 0
    @ObservationIgnored var browserListenerActive = false
    private(set) var isBusy = false
    private(set) var isStreaming = false
    private(set) var streamError: String?
    private(set) var streamedFrames = 0
    private(set) var streamStatistics: VideoTransferStatistics?
    @ObservationIgnored private var videoLink: VideoLink?
    @ObservationIgnored private var browserLink: BrowserVideoLink?
    @ObservationIgnored var browserDidStop: (@MainActor () -> Void)?
    private(set) var errorMessage: String?
    @ObservationIgnored private let bridge = MBVirtualDisplay()
    @ObservationIgnored private var stopOperation: Task<Void, Never>?
    private var isStopping: Bool { stopOperation != nil }
    @ObservationIgnored private var operation: Task<Void, Never>?

    private(set) var isScreenLocked = false
    private(set) var isSystemSleeping = false
    private(set) var isDisplaySleeping = false
    private(set) var isSessionInactive = false
    var canStartSession: Bool {
        !isScreenLocked && !isSystemSleeping && !isDisplaySleeping && !isSessionInactive
    }

    var hasDisplay: Bool { displayID != 0 }

    init() {
        experiment.onStopped = { [weak self] in
            guard let self, self.isStreaming else { return }
            if self.browserLink != nil { Task { await self.stop() }; return }
            guard let link = self.videoLink else { return }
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
            self.browserLink?.close()
            Task { await self.stop() }
        }
    }

    func start() {
        guard canStartSession, !browserListenerActive, !isBusy, !isStopping, !hasDisplay else { return }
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
        guard bridge.createDisplay() else { throw ProbeFailure(bridge.lastError ?? "Sanal ekran oluşturulamadı.") }
        displayID = bridge.displayID
        do {
            guard try await waitForDisplay(displayID, online: true), try await extendDisplay(),
                  CGDisplayIsInMirrorSet(displayID) == 0,
                  CGDisplayPixelsWide(displayID) == 1920, CGDisplayPixelsHigh(displayID) == 1080 else {
                throw ProbeFailure("1920 × 1080 genişletilmiş ekran doğrulanamadı.")
            }
        } catch {
            bridge.removeDisplay()
            if (try? await waitForDisplay(displayID, online: false)) == true { displayID = 0 }
            throw error
        }
    }

    func startStreaming(host: String, port: UInt16 = 54433, durationSeconds: Int? = nil, frameRate: Int = 60, collectTimings: Bool = false,
                        diagnosticFingerprint: String? = nil,
                        prepareDisplay: (@MainActor (CGDirectDisplayID) throws -> Void)? = nil) {
        guard canStartSession, !browserListenerActive, !isBusy, !isStopping, !experiment.isRunning, !experiment.isTransitioning else { return }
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
                guard let identity = try PairingStore.identity() else { throw ProbeFailure("Mac kimliği henüz hazırlanmadı.") }
                let pin: String
                if let diagnosticFingerprint {
                    guard host == "127.0.0.1", durationSeconds != nil, prepareDisplay != nil, !hasDisplay else {
                        throw ProbeFailure("Açık tanılama pini yalnızca yerel sentetik test içindir.")
                    }
                    pin = diagnosticFingerprint
                } else {
                    guard let approved = try PairingStore.receiver() else { throw ProbeFailure("Önce Windows kimliğini onaylayın.") }
                    pin = approved
                }
                let options = try ReceiverProbeOptions(arguments: ["--probe-receiver", "--host=\(host)", "--port=\(port)", "--fingerprint=\(pin)"])
                let link = try VideoLink(options: options, identity: identity, frameRate: frameRate, collectTimings: collectTimings)
                videoLink = link
                try await link.connect()
                try Task.checkCancellation()
                guard canStartSession else { throw ProbeFailure("Oturum şu anda etkin değil.") }
                if !hasDisplay { try await createOwnedDisplay() }
                guard bridge.displayID == displayID else { throw MediaPipelineError.invalidDisplay }
                try prepareDisplay?(displayID)
                await experiment.start(displayID: displayID, frameRate: frameRate, durationSeconds: durationSeconds,
                                       videoLink: link, externalFailure: { link.failureMessage })
                guard experiment.isRunning else { throw ProbeFailure(experiment.errorMessage ?? "Görüntü aktarımı başlatılamadı.") }
                isStreaming = true
            } catch {
                if !Task.isCancelled && !(error is CancellationError) { streamError = error.localizedDescription }
                videoLink?.close()
                // Run cleanup after this operation has returned; never await ourselves.
                Task { await self.stop() }
            }
        }
    }

    func startBrowserStreaming(link: BrowserVideoLink, durationSeconds: Int?,
                               prepareDisplay: @escaping @MainActor (CGDirectDisplayID) throws -> Void) {
        guard canStartSession, !isBusy, !isStopping, !hasDisplay else {
            streamError = "Tarayıcı için boş ve etkin bir ekran oturumu gerekli."
            let completion = browserDidStop; browserDidStop = nil; completion?()
            return
        }
        browserLink = link
        errorMessage = nil; streamError = nil
        isBusy = true
        operation = Task { [self] in
            defer { if !isStopping { isBusy = false } }
            do {
                try Task.checkCancellation()
                guard CGPreflightScreenCaptureAccess() else { throw MediaPipelineError.permissionRequired }
                try await createOwnedDisplay()
                guard canStartSession, bridge.displayID == displayID else { throw MediaPipelineError.invalidDisplay }
                try prepareDisplay(displayID)
                await experiment.start(displayID: displayID, frameRate: 60, durationSeconds: durationSeconds,
                                       videoLink: link, externalFailure: { link.failureMessage })
                guard experiment.isRunning else { throw ProbeFailure(experiment.errorMessage ?? "Tarayıcı yakalaması başlayamadı.") }
                isStreaming = true
                print("{\"type\":\"browser-active\"}"); fflush(stdout)
            } catch {
                if !(error is CancellationError) { streamError = error.localizedDescription }
                Task { await self.stop() }
            }
        }
    }

    func requestScreenPermission() {
        if !CGRequestScreenCaptureAccess() {
            errorMessage = "Sistem Ayarları > Gizlilik ve Güvenlik > Ekran Kaydı bölümünden izin verip uygulamayı yeniden açın."
        } else {
            errorMessage = nil
        }
    }

    func startExperiment(frameRate: Int, durationSeconds: Int = 30) {
        guard canStartSession, !isBusy, !isStopping, hasDisplay, !experiment.isRunning, !experiment.isTransitioning else { return }
        guard bridge.displayID == displayID else {
            errorMessage = "MacBridge ekranının kimliği doğrulanamadı."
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
        browserLink?.close()
        operation?.cancel()
        Task {
            await stop()
            errorMessage = "Sistem olayı nedeniyle oturum durduruldu. Devam etmek için Ekran ekle’yi seçin."
        }
    }

    func handleDisplayChange() {
        guard hasDisplay, !isBusy, !isStopping else { return }
        let online = (try? isOnline(displayID)) == true
        guard !online || CGDisplayIsInMirrorSet(displayID) != 0 ||
                CGDisplayPixelsWide(displayID) != 1920 || CGDisplayPixelsHigh(displayID) != 1080 else { return }
        displayChangeStopCount += 1
        experiment.suspendImmediately()
        videoLink?.close()
        browserLink?.close()
        Task {
            await stop()
            errorMessage = "Sanal ekran yapılandırması değişti; oturum durduruldu."
        }
    }

    func stop() async {
        if let browserLink {
            streamedFrames = browserLink.frames
            browserLink.close()
            self.browserLink = nil
        }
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
                    errorMessage = "Ekran henüz kaldırılmadı. Yeniden deneyin veya uygulamadan çıkın."
                }
            } catch {
                errorMessage = "Ekranın kaldırılması doğrulanamadı."
            }
        }
        stopOperation = cleanup
        await cleanup.value
        stopOperation = nil
        isBusy = false
        let completion = browserDidStop
        browserDidStop = nil
        completion?()
    }

    private func extendDisplay() async throws -> Bool {
        for _ in 0..<60 {
            try Task.checkCancellation()
            if bridge.extendDisplay() { return true }
            try await Task.sleep(for: .milliseconds(50))
        }
        return false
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
