import SwiftUI

struct ConnectionCard: View {
    let session: DisplaySession
    let permissionGranted: Bool
    let receiverName: String?
    let requestPermission: () -> Void
    let addScreen: () -> Void
    var canAddScreen = true

    private var title: String {
        if session.isBusy { return "Birazdan hazır" }
        if session.isStreaming { return "Çalışma alanın genişledi" }
        if session.experiment.isRunning { return "Yerel deney çalışıyor" }
        if !permissionGranted { return "Mac’ini hazırlayalım" }
        return "İkinci ekranına bağlan"
    }

    private var detail: String {
        if session.isBusy { return "Bağlantı ve ekran kaynakları düzenleniyor." }
        if session.isStreaming { return "Pencerelerini ikinci ekrana taşı. Geri kalanı Mac’inde alıştığın gibi." }
        if session.experiment.isRunning { return "Bu deney Windows’a görüntü göndermez." }
        if !permissionGranted { return "İkinci ekranı paylaşabilmek için macOS ekran kaydı izni gerekiyor." }
        return "Diğer cihazını Mac’inin ikinci ekranı olarak kullan. Aynı ağda, yanında."
    }

    var body: some View {
        VStack(spacing: 24) {
            DisplayArtwork()
            VStack(spacing: 10) {
                Text(title).font(.system(.title, design: .rounded, weight: .semibold))
                    .fixedSize(horizontal: false, vertical: true)
                Text(detail).font(.callout).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(.center)

            if session.isStreaming {
                HStack(spacing: 10) {
                    Image(systemName: "desktopcomputer").foregroundStyle(.blue).accessibilityHidden(true)
                    Text(receiverName ?? "Windows bilgisayarı").font(.callout.weight(.medium))
                    Spacer(minLength: 8)
                    Label("Bağlı", systemImage: "checkmark.circle.fill")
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
                        Button("Vazgeç") { Task { await session.stop() } }.nativeActionStyle()
                    }
                } else if session.isStreaming {
                    Button {
                        Task { await session.stop() }
                    } label: {
                        Label("Bağlantıyı kes", systemImage: "stop.fill").frame(maxWidth: .infinity)
                    }
                    .nativeActionStyle().controlSize(.large)
                } else if session.experiment.isRunning || session.experiment.isTransitioning {
                    Button("Yerel deneyi durdur") { Task { await session.stopExperiment() } }
                        .nativeActionStyle()
                        .disabled(session.experiment.isTransitioning)
                } else if !permissionGranted {
                    Button(action: requestPermission) {
                        Label("Ekran izni ver…", systemImage: "lock.open").frame(maxWidth: .infinity)
                    }
                    .nativeActionStyle(prominent: true).controlSize(.large)
                } else {
                    Button(action: addScreen) {
                        Label("Ekran ekle…", systemImage: "plus").frame(maxWidth: .infinity)
                    }
                    .nativeActionStyle(prominent: true).controlSize(.large)
                    .disabled(!session.canStartSession || !canAddScreen)
                }
            }
        }
        .padding(.horizontal, 8)
    }
}
