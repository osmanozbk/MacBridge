import SwiftUI

struct SetupView: View {
    let permissionGranted: Bool
    let requestPermission: () -> Void
    let chooseScreen: () -> Void
    let canChooseScreen: Bool
    @AppStorage("appearancePreference") private var appearancePreference = "system"
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("İkinci ekranın üç adımda hazır").font(.title2.weight(.semibold))
                    Text(AppInfo.versionLabel).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "display.2").font(.largeTitle).foregroundStyle(.tint).accessibilityHidden(true)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    step(
                        title: "1. Mac’te ekran iznini hazırla",
                        text:
                            "MacBridge yalnızca oluşturduğu sanal ekranı paylaşır. Fiziksel ekranını kaydetmez veya görüntüyü dosyaya yazmaz."
                    )
                    if permissionGranted {
                        Label("Ekran kaydı izni hazır", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.secondary)
                    } else {
                        Button("Ekran izni ver…", action: requestPermission)
                        Text("İzni verdikten sonra macOS uygulamayı yeniden açmanı isteyebilir.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Divider()
                    step(
                        title: "2. Windows alıcısını aç",
                        text: "İki bilgisayarı aynı yerel ağa bağla. İlk kullanımda Windows’ta “Mac ile eşleştir…”i seç.")
                    step(
                        title: "3. Ekranını ekle",
                        text:
                            "Mac’te “Ekran ekle…”yi seç ve bilgisayarına tıkla. İlk bağlantıda iki ekrandaki kısa kodu karşılaştırıp onayla. Sonraki bağlantıda kod gerekmez."
                    )
                    Divider()
                    Picker("Görünüm", selection: $appearancePreference) {
                        Text("Sistem").tag("system")
                        Text("Açık").tag("light")
                        Text("Koyu").tag("dark")
                    }.pickerStyle(.segmented)
                    Label("Bağlantı bulunamıyorsa", systemImage: "wifi.exclamationmark").font(.headline)
                    Text(
                        "Windows alıcısının açık olduğunu ve iki bilgisayarın aynı ağda olduğunu kontrol et. macOS yerel ağ erişimi isterse MacBridge’e izin ver; ardından yeniden ara."
                    )
                    .foregroundStyle(.secondary)
                    Text(
                        "Aktarımı durdurduğunda sanal ekran kaldırılır. Kilit, uyku veya kopma sonrasında devam etmek için yeniden “Ekran ekle…”yi seç."
                    )
                    .foregroundStyle(.secondary)
                    Text("Pencereyi kapatsan da MacBridge menü çubuğunda kalır. Tamamen kapatmak için menüden Çıkış’ı seç.")
                        .foregroundStyle(.secondary)
                }.frame(maxWidth: .infinity, alignment: .leading)
            }
            HStack {
                Text("Görüntü yalnızca eşleştirdiğin alıcıya gönderilir.")
                    .font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button("Kapat") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Ekran ekle…", action: chooseScreen)
                    .nativeActionStyle(prominent: true)
                    .disabled(!permissionGranted || !canChooseScreen)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .preferredColorScheme(appearancePreference == "light" ? .light : appearancePreference == "dark" ? .dark : nil)
        .padding(24)
        .frame(minWidth: 420, idealWidth: 480, maxWidth: 600, minHeight: 420, idealHeight: 560)
    }

    private func step(title: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.headline)
            Text(text).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }
}
