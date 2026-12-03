import SwiftUI

/// Presentation only. No discovery, video buffers, timers or trust records live here.
struct ConnectionCard: View {
    let session: DisplaySession
    let permissionGranted: Bool
    let receiverName: String?
    let requestPermission: () -> Void
    let addScreen: () -> Void

    private var title: String {
        if session.isBusy { return "İşlem sürüyor" }
        if session.isStreaming { return receiverName ?? "İkinci ekranın bağlı" }
        if session.experiment.isRunning { return "Yerel deney çalışıyor" }
        if !permissionGranted { return "İkinci ekran için ilk adım" }
        return "Çalışma alanını genişlet"
    }

    private var detail: String {
        if session.isBusy { return "Bağlantı ve ekran kaynakları düzenleniyor. İşlem tamamlanana kadar bekle veya vazgeç." }
        if session.isStreaming { return "Mac’teki pencerelerini ikinci ekrana taşı. Klavye ve trackpad’ini kullanmaya devam et." }
        if session.experiment.isRunning { return "Bu yerel deney Windows’a görüntü göndermez." }
        if !permissionGranted { return "MacBridge’in oluşturduğu ekranı paylaşabilmesi için macOS ekran kaydı izni gerekiyor." }
        return "Aynı ağdaki Windows bilgisayarını Mac’ine ikinci ekran olarak bağla."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Label(
                    session.isStreaming ? "BAĞLI" : "İKİNCİ EKRAN", systemImage: session.isStreaming ? "checkmark.circle.fill" : "display.2"
                )
                .font(.caption.weight(.semibold))
                .foregroundStyle(session.isStreaming ? Color.green : Color.secondary)
                Spacer()
                Text("1080p").font(.caption).foregroundStyle(.secondary)
            }
            Image(systemName: session.isStreaming ? "display.2" : "desktopcomputer")
                .font(.system(size: 42, weight: .light))
                .foregroundStyle(.tint).padding(.vertical, 4).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 8) {
                Text(title).font(.title2.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
                Text(detail).font(.callout).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if session.isBusy {
                HStack {
                    ProgressView().controlSize(.small).accessibilityLabel("Bağlantı işlemi sürüyor")
                    Spacer()
                    Button("Vazgeç") { Task { await session.stop() } }
                }
            } else if session.isStreaming {
                Button("Aktarımı durdur", systemImage: "stop.fill") { Task { await session.stop() } }
                    .controlSize(.large)
            } else if session.experiment.isRunning || session.experiment.isTransitioning {
                Button("Yerel deneyi durdur") { Task { await session.stopExperiment() } }
                    .disabled(session.experiment.isTransitioning)
            } else if !permissionGranted {
                Button("Ekran izni ver…", systemImage: "lock.open", action: requestPermission)
                    .buttonStyle(.borderedProminent).controlSize(.large)
            } else {
                Button("Ekran ekle…", systemImage: "plus", action: addScreen)
                    .buttonStyle(.borderedProminent).controlSize(.large)
                    .disabled(!session.canStartSession)
            }
            if session.isStreaming {
                Label("Bağlantı kesilirse paylaşım durur.", systemImage: "lock.shield")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(nsColor: .controlBackgroundColor), in: .rect(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.separator.opacity(0.5)))
    }
}
