# Mac kurulumu

## Hazır uygulama

0.1.9 Apple Silicon DMG/ZIP paketleri Developer ID ile imzalanmış ve Apple noter onayından geçmiştir. Herkese açık binary Release yayını henüz yoktur. Bu Mac’te Gatekeeper kabulü doğrulandı; başka temiz Mac üzerinde ilk kurulum ve izin akışı ayrıca denenmelidir.

- **DMG:** açıp MacBridge’i Applications klasörüne sürükle.
- **ZIP:** tamamını çıkarıp `MacBridge.app` dosyasını Applications’a taşı. Yönetici yetkisi olmadan kişisel kurulum için `~/Applications` kullanılabilir.
- **Güncelleme:** açık MacBridge’in menüsünden **Çıkış** seç, sonra uygulamayı aynı konumda değiştir.

Kimlikler ve eşleştirme Keychain’de kalır. İmza veya kurulum konumu değiştiğinde macOS yeniden izin isteyebilir; izinlerin bütün cihazlarda korunacağı garanti edilmez. Gatekeeper veya ekran kaydı güvenlik ayarlarını devre dışı bırakmak kurulum adımı değildir.

## İlk açılış

MacBridge menü çubuğunda çalışır; kontrol penceresini kapatmak uygulamadan çıkmaz. **Ekran izni ver…** ile ekran kaydı iznini macOS üzerinden ver. Yerel ağ izni istenirse onayla. Sistem isterse yalnız uygulamayı yeniden aç.

Windows’ta ilk kullanımda **Mac ile eşleştir…**, Mac’te **Ekran ekle…** seç. İki ekrandaki kodu karşılaştırıp iki tarafta onayla. Cihaz kimliği uygulama içinde oluşturulur; son kullanıcı .NET kurmaz, CSR veya sertifika dosyası taşımaz. Geliştiricinin Developer ID sertifikası bu cihaz eşleştirmesinden ayrıdır.

## Kaynaktan kişisel kurulum

Xcode, Swift tools 6.2+ ve CMake 3.25+ ile depo kökünde:

```sh
sh scripts/build-macos.sh
# Kurulu MacBridge açıksa menüsünden Çıkış seç.
python3 scripts/install-macos.py
```

Derleme kopyası `build/macos.noindex/MacBridge.app`, kurulu kopya `~/Applications/MacBridge.app` olur. Installer kaynak/hedef bundle kimliğini ve imzayı doğrular; açık uygulamaya veya başka bir uygulamaya yazmaz. Geçici kopyayı doğruladıktan sonra değiştirir, hata halinde eski bundle’ı geri koyar. Keychain’e veya izin veritabanına dokunmaz.

`.noindex` geliştirme kopyasının Spotlight’ta ikinci bir uygulama olarak görünmesini önler. Installer yalnız kendi eski `build/MacBridge.app` çıktısını doğrulayarak kaldırır ve Launch Services kaydını kurulu kopyaya yönlendirir; bütün arama indeksini sıfırlamaz.

## Paketleme

```sh
python3 scripts/package-macos.py
```

Bu komut mevcut imzalı derlemeden DMG/ZIP ve SHA-256/boyut manifesti üretir. Tek başına imzalama veya notarization yapmaz. Çıktılar `build/distribution` içindedir. Developer ID/noter hesabı, dağıtım komutları ve gerçek doğrulama sonuçları [paket kaydında](installation-release.md).

[Bağlantı yardımı](personal-use.md), [geliştirme ve testler](development.md), [0.1.8 tarihçesi](macos-installation-history.md).
