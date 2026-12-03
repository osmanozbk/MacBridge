import SwiftUI

struct BrowserConnectionCard: View {
    let sharing: BrowserSharing
    let permissionGranted: Bool
    let requestPermission: () -> Void
    let showConnection: () -> Void
    var body: some View {
        VStack(spacing: 24) {
            DisplayArtwork()
            VStack(spacing: 10) {
                Text(sharing.session.isStreaming ? "İkinci ekranın bağlı" : "Tarayıcıyla bağlan")
                    .font(.system(.title, design: .rounded, weight: .semibold))
                Text("Diğer cihazına uygulama kurmadan, aynı ağdaki tarayıcısından bağlan.")
                    .font(.callout).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }.multilineTextAlignment(.center)
            Label("Uygulama ile bağlantı daha güvenlidir. Tarayıcı modunu yalnız güvendiğin yerel ağda kullan.", systemImage: "info.circle")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if !permissionGranted {
                Button(action: requestPermission) { Label("Ekran izni ver…", systemImage: "lock.open").frame(maxWidth: .infinity) }
                    .nativeActionStyle(prominent: true).controlSize(.large)
            } else if sharing.isActive {
                Button(action: showConnection) { Label("Bağlantıyı göster", systemImage: "link").frame(maxWidth: .infinity) }
                    .nativeActionStyle(prominent: true).controlSize(.large)
                Button("Bağlantıyı kes") { Task { await sharing.stop() } }.nativeActionStyle()
            } else {
                Button {
                    sharing.start(); showConnection()
                } label: { Label("Bağlantı oluştur", systemImage: "globe").frame(maxWidth: .infinity) }
                    .nativeActionStyle(prominent: true).controlSize(.large)
                    .disabled(sharing.isStarting || sharing.session.hasDisplay || sharing.session.isBusy || !sharing.session.canStartSession)
            }
        }.padding(.horizontal, 8)
    }
}
