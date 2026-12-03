import CoreGraphics
import Observation
import ScreenCaptureKit

@MainActor
@Observable
final class CaptureExperiment {
    private(set) var isRunning = false
    private(set) var hasFinished = false
    private(set) var isTransitioning = false
    private(set) var frameRate = 30
    private(set) var elapsedSeconds = 0
    private(set) var durationSeconds: Int? = 30
    private(set) var statistics = EncodingStatistics()
    private(set) var errorMessage: String?
    @ObservationIgnored var onStopped: (@MainActor () -> Void)?
    @ObservationIgnored var onRuntimeFailure: (@MainActor () -> Void)?
    @ObservationIgnored private var stream: SCStream?
    @ObservationIgnored private var output: CaptureOutput?
    @ObservationIgnored private var monitor: Task<Void, Never>?
    @ObservationIgnored private var stopOperation: Task<Void, Never>?
    // Required by SCStream's callback API. No new dispatch job or Task per frame.
    @ObservationIgnored private let mediaQueue = DispatchQueue(label: "local.macbridge.media", qos: .userInitiated, autoreleaseFrequency: .workItem)

    func start(displayID: CGDirectDisplayID, frameRate: Int, durationSeconds: Int? = 30,
               videoLink: (any VideoFrameSink)? = nil,
               externalFailure: (@Sendable () -> String?)? = nil) async {
        guard !isRunning, !isTransitioning else { return }
        isTransitioning = true
        errorMessage = nil
        hasFinished = false
        statistics = EncodingStatistics()
        elapsedSeconds = 0
        self.frameRate = frameRate
        defer { isTransitioning = false }
        do {
            if let durationSeconds {
                guard (1...1800).contains(durationSeconds) else { throw MediaPipelineError.invalidDuration }
            } else if videoLink == nil {
                throw MediaPipelineError.invalidDuration
            }
            self.durationSeconds = durationSeconds
            guard frameRate == 30 || frameRate == 60 else { throw MediaPipelineError.invalidFrameRate }
            guard displayID != 0, displayID != CGMainDisplayID(),
                  CGDisplayIsInMirrorSet(displayID) == 0 else { throw MediaPipelineError.invalidDisplay }
            guard CGPreflightScreenCaptureAccess() else { throw MediaPipelineError.permissionRequired }
            let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
            try Task.checkCancellation()
            guard let display = content.displays.first(where: { $0.displayID == displayID }) else {
                throw MediaPipelineError.invalidDisplay
            }
            let encoder = try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<HardwareEncoder, any Error>) in
                mediaQueue.async {
                    do { continuation.resume(returning: try HardwareEncoder(frameRate: frameRate, videoLink: videoLink)) }
                    catch { continuation.resume(throwing: error) }
                }
            }
            try Task.checkCancellation()
            let newOutput = CaptureOutput(encoder: encoder)
            let deliveryQueue = mediaQueue
            videoLink?.setCreditHandler { [weak newOutput] in newOutput?.resumePending(on: deliveryQueue) }
            let configuration = SCStreamConfiguration()
            configuration.width = 1920
            configuration.height = 1080
            configuration.pixelFormat = kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange
            configuration.colorSpaceName = CGColorSpace.itur_709
            configuration.colorMatrix = kCVImageBufferYCbCrMatrix_ITU_R_709_2
            configuration.minimumFrameInterval = CMTime(value: 1, timescale: Int32(frameRate))
            configuration.queueDepth = 3
            configuration.capturesAudio = false
            configuration.showsCursor = true
            let filter = SCContentFilter(display: display, excludingWindows: [])
            let candidate = SCStream(filter: filter, configuration: configuration, delegate: newOutput)
            output = newOutput
            stream = candidate
            try candidate.addStreamOutput(newOutput, type: .screen, sampleHandlerQueue: mediaQueue)
            try await candidate.startCapture()
            try Task.checkCancellation()
            isRunning = true
            monitor = Task { [weak self] in
                while !Task.isCancelled {
                    do { try await Task.sleep(for: .seconds(1)) }
                    catch { return }
                    guard let self, self.isRunning else { return }
                    self.elapsedSeconds += 1
                    self.statistics = newOutput.encoder.counters.snapshot()
                    if !CGPreflightScreenCaptureAccess() {
                        newOutput.suspend()
                        self.errorMessage = MediaPipelineError.permissionRequired.localizedDescription
                        break
                    }
                    if let failure = externalFailure?() ?? newOutput.failureMessage {
                        self.errorMessage = failure
                        break
                    }
                    if let status = self.statistics.failureCode {
                        self.errorMessage = MediaPipelineError.videoToolbox("kodlama", status).localizedDescription
                        break
                    }
                    if self.statistics.invalidFrames > 0 {
                        self.errorMessage = "Beklenmeyen görüntü biçimi alındı; deney durduruldu."
                        break
                    }
                    if let durationSeconds, self.elapsedSeconds >= durationSeconds { break }
                }
                if let self, self.errorMessage != nil { self.onRuntimeFailure?() }
                await self?.stop()
            }
        } catch {
            if !(error is CancellationError) { errorMessage = error.localizedDescription }
            await stop()
        }
    }

    func suspendImmediately() { output?.suspend() }

    func stop() async {
        if let stopOperation { await stopOperation.value; return }
        isTransitioning = true
        monitor?.cancel()
        monitor = nil
        let pendingStream = stream
        let pendingOutput = output
        pendingOutput?.suspend()
        stream = nil
        output = nil
        isRunning = false
        let operation = Task { [self] in
            if let pendingStream {
                do { try await pendingStream.stopCapture() }
                catch { if errorMessage == nil { errorMessage = "Ekran yakalama durdurulamadı: \(error.localizedDescription)" } }
            }
            if let pendingOutput {
                statistics = await withCheckedContinuation { continuation in
                    mediaQueue.async {
                        pendingOutput.encoder.shutdown()
                        continuation.resume(returning: pendingOutput.encoder.counters.snapshot())
                    }
                }
            }
        }
        stopOperation = operation
        await operation.value
        stopOperation = nil
        if pendingOutput != nil {
            hasFinished = true
            if statistics.encodedFrames == 0 && errorMessage == nil {
                errorMessage = "Hiç kare kodlanmadı. İzni ve sanal ekranı kontrol edin."
            }
        }
        isTransitioning = false
        if pendingOutput != nil { onStopped?() }
    }
}
