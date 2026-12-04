import Foundation

enum MediaPipelineError: LocalizedError {
    case permissionRequired
    case invalidDisplay
    case invalidFrameRate
    case invalidDuration
    case invalidValidationOptions(String)
    case videoToolbox(String, Int32)
    case hardwareUnavailable

    var errorDescription: String? {
        switch self {
        case .permissionRequired:
            L10n.s("Allow screen recording first, then reopen the app if needed.")
        case .invalidDisplay:
            L10n.s("No capturable MacBridge virtual display was found. The main display will not be captured.")
        case .invalidFrameRate:
            L10n.s("The experiment only supports 30 or 60 FPS.")
        case .invalidDuration:
            L10n.s("The experiment duration must be between 1 and 1800 seconds.")
        case let .invalidValidationOptions(message):
            message
        case let .videoToolbox(step, code):
            L10n.s("VideoToolbox \(step) failed (\(code)).")
        case .hardwareUnavailable:
            L10n.s("Could not verify a hardware H.264 encoder; software encoding was not used.")
        }
    }
}
