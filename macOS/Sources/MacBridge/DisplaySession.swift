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
    private(set) var isBusy = false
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
        experiment.onRuntimeFailure = { [weak self] in
            guard let self else { return }
            self.experiment.suspendImmediately()
            Task { await self.stop() }
        }
    }

    func start() {
        guard canStartSession, !isBusy, !isStopping, !hasDisplay else { return }
        errorMessage = nil
        isBusy = true
        operation = Task { [self] in
            defer { if !isStopping { isBusy = false } }
            guard !Task.isCancelled else { return }
            guard bridge.createDisplay() else {
                errorMessage = bridge.lastError ?? "Sanal ekran oluşturulamadı."
                return
            }
            displayID = bridge.displayID
            do {
                guard try await waitForDisplay(displayID, online: true),
                      try await extendDisplay(),
                      CGDisplayIsInMirrorSet(displayID) == 0,
                      CGDisplayPixelsWide(displayID) == 1920,
                      CGDisplayPixelsHigh(displayID) == 1080 else {
                    bridge.removeDisplay()
                    if try await waitForDisplay(displayID, online: false) { displayID = 0 }
                    errorMessage = "1920 × 1080 genişletilmiş ekran doğrulanamadı."
                    return
                }
            } catch is CancellationError {
                bridge.removeDisplay()
            } catch {
                bridge.removeDisplay()
                if (try? await waitForDisplay(displayID, online: false)) == true { displayID = 0 }
                errorMessage = "Ekran durumu okunamadı; ekran kaldırıldı veya kaldırılması bekleniyor."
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
        operation?.cancel()
        Task {
            await stop()
            errorMessage = "Sistem olayı nedeniyle oturum durduruldu. Devam etmek için yeniden başlatın."
        }
    }

    func handleDisplayChange() {
        guard hasDisplay, !isBusy, !isStopping else { return }
        let online = (try? isOnline(displayID)) == true
        guard !online || CGDisplayIsInMirrorSet(displayID) != 0 ||
                CGDisplayPixelsWide(displayID) != 1920 || CGDisplayPixelsHigh(displayID) != 1080 else { return }
        displayChangeStopCount += 1
        experiment.suspendImmediately()
        Task {
            await stop()
            errorMessage = "Sanal ekran yapılandırması değişti; oturum durduruldu."
        }
    }

    func stop() async {
        if let stopOperation { await stopOperation.value; return }
        isBusy = true
        let pending = operation
        operation = nil
        pending?.cancel()
        let cleanup = Task { [self] in
            defer { isBusy = false }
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
