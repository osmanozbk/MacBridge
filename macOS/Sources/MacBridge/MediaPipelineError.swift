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
            "Önce ekran kaydı izni verin ve gerekiyorsa uygulamayı yeniden açın."
        case .invalidDisplay:
            "Yakalanabilir MacBridge sanal ekranı bulunamadı. Ana ekran yakalanmayacak."
        case .invalidFrameRate:
            "Deney yalnızca 30 veya 60 FPS ile çalışır."
        case .invalidDuration:
            "Deney süresi 1–1800 saniye arasında olmalı."
        case let .invalidValidationOptions(message):
            message
        case let .videoToolbox(step, code):
            "VideoToolbox \(step) işlemi başarısız (\(code))."
        case .hardwareUnavailable:
            "Donanım H.264 kodlayıcı doğrulanamadı; yazılım kodlamaya geçilmedi."
        }
    }
}
