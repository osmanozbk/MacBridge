# MacBridge

Mac masaüstünü aynı yerel ağdaki Windows bilgisayarın monitörüne genişleten native bir geliştirme/önizleme uygulaması. Ana hedef, Mac üzerinde düşük pil, CPU ve bellek maliyetidir.

Mac ana bilgisayardır; ikinci ekrandaki uygulamalar da Mac'te çalışır. Windows yalnızca görüntüyü alıp gösterir. Mac'in klavyesi ve trackpad'i kullanılır. Ethernet ve Wi-Fi ile gerçek cihaz aktarımı denendi.

## Kişisel kullanım sürümü

Mevcut işlevler kişisel günlük kullanım için sabitlendi. Kullanıcı kararıyla yeni uzun test kampanyası açılmayacak; somut sorunlar kullanım sırasında ele alınacak. Kurulum ve genel dağıtım sonraya bırakıldı. [Aç ve bağlan — kısa rehber](docs/personal-use.md).

## Mevcut durum

- Mac'te 1920 × 1080 sanal genişletilmiş ekran, ScreenCaptureKit yakalama ve donanım VideoToolbox H.264 kodlama uygulanmıştır.
- Windows'ta .NET 10/WPF arayüzü, Media Foundation/Direct3D 11 video ve F11/Esc tam ekran vardır. Gerçek görüntü ve Wi-Fi laptopta 30 dakikalık tek oturum doğrulandı; ortalama 47.5 FPS. GPU/netlik/gecikme ve bağlantı döngüsü kabulü açık.
- Yerel cihaz keşfi ve iki tarafta aynı kısa kodun onayıyla ilk eşleştirme çalışır. Kayıtlı cihaza normal bağlantıda IP veya parmak izi taşınmaz. Video hattı pin doğrulamalı karşılıklı TLS kullanır.
- Günlük aktarımda 30 dakika veya başka bir toplam süre kotası yoktur. Kullanıcı durdurması, bağlantı hatası veya kilit/uyku gibi olaylarda kapanır; kendiliğinden yeniden başlamaz. Gerçek kilit ve Ethernet kopması sınandı; gerçek uyku/uyanma ve izin geri çekme kabulü açık.
- Mac 0.1.8'de sade kontrol penceresi, menü çubuğu, ilk kullanım rehberi, yardım ve kalıcı görünüm tercihi vardır. Yerel kişisel installer ve DMG/ZIP hazırlanır; genel dağıtım/notarization tamamlanmamıştır.

Ana hedef Mac üzerinde düşük pil, CPU ve bellek maliyetidir. Bu aşamada 50–60 FPS yeterlidir; sabit 60 için ek kuyruk/yük oluşturulmaz. Kısa testlerde hedefe ulaşan ve altında kalan koşular vardır. Uzun enerji/pil ölçümü ve sayısal ürün bütçeleri henüz tamamlanmadı. Güvenlik performans uğruna kapatılmaz.

Güncel durum: **[kişisel kullanım planı ve ertelenen kontroller](docs/work-plan.md)**. Son aktarım sonucu: [3 Aralık Wi-Fi laptop, 30 dakika](docs/wifi-long-validation-20261203.md). [Kurulum öncesi ürün çalışması](docs/product-beta.md).

## Mac'i derleme ve kurma

Komutlar depo kökünde çalışır. Mevcut proje Swift tools 6.2+, Xcode ve CMake 3.25+ ister. Derleme hedefi macOS 14'tür; private sanal ekran API'si nedeniyle bu alt sınır bütün macOS sürümlerinde ürün desteği garantisi değildir. Gerçek test ortamları ilgili doğrulama belgelerinde kayıtlıdır.

```sh
sh scripts/build-macos.sh
```

Yeni bir Mac'te ilk eşleştirmeden önce cihazın TLS kimliği bir kez hazırlanmalıdır. Şu an bu geliştirme adımı **Mac'te de .NET 10 SDK** gerektirir; native ilk kullanım kurulumu henüz yoktur. Uygulama kapalıyken, yalnız kimliği henüz oluşturulmamış cihazda:

```sh
dotnet run --project tools/ProvisionMacIdentity -c Release -- "$PWD/build/MacBridge.app/Contents/MacOS/MacBridge"
```

Mevcut kimlik varsa aracı yeniden çalıştırma; eski kimliği değiştirmez ve hata verir. Yardımcı özel malzemeyi yalnız uygulamanın stdin'ine verir, Keychain'e kaydeder; normal uygulama .NET gerektirmez. [Kimlik kurulumu ve sınırları](docs/pairing.md#mac-için-tek-seferlik-geliştirme-kurulumu).

```sh
open build/MacBridge.app
```

CMake yoksa yalnız geliştirme aracı olarak `python3 -m pip install --target build/pairing-tools cmake==4.1.2` kullanılabilir. Çalışan uygulama Python veya CMake gerektirmez. İlk native eşleştirme derlemesi mevcut açık kaynak bileşenlerini indirebilir; kaynak/lisans kaydı [pairing/README.md](pairing/README.md) içindedir.

Kişisel kurulum ve paketleme:

```sh
# Önce açık MacBridge'den Çıkış seç.
python3 scripts/install-macos.py
python3 scripts/package-macos.py
```

Installer `~/Applications/MacBridge.app` altına kurar; DMG/ZIP `build/distribution` altında oluşur. İmza, izin kimliği, paket doğrulaması ve Developer ID/notarization sınırları: [Mac kurulum rehberi](docs/macos-installation.md). Gatekeeper veya sistem güvenlik izinleri script'lerle devre dışı bırakılmaz.

## İki cihazı bağlama

1. Windows alıcısını [Windows rehberine](windows/README.md) göre aç; iki cihaz aynı yerel ağda olsun.
2. MacBridge'de gerekiyorsa **Ekran izni ver…** ile macOS ekran kaydı iznini hazırla. Yerel ağ izni istenirse macOS üzerinden ver. Yeniden açılması gerekiyorsa uygulamayı kapat/aç.
3. İlk kullanımda Windows'ta **Mac ile eşleştir…**, Mac'te **Ekran ekle…** seç. Bilgisayarını bulup iki ekrandaki kısa kodu karşılaştır ve iki tarafta onayla.
4. Sonraki bağlantılarda Windows’ta **Bağlantıya hazır ol**'a basıp Mac'te kayıtlı bilgisayarını seç. Aynı kimlik korunuyorsa tekrar kod gerekmez.
5. Mac uygulamalarını ikinci masaüstüne taşı. Mac'te **Bağlantıyı kes** (menüde **Aktarımı durdur**) sanal ekranı da kaldırır. Kilit/uyku/kopma sonrası devam etmek için açıkça yeniden bağlan.

Mac kontrol penceresi kapansa da uygulama menü çubuğunda kalır; tamamen kapatmak için **Çıkış** kullanılır. Ekran ekleme dışında boşta sürekli cihaz taraması yapılmaz. Yeni Windows bilgisayar farklı kimliktir ve yeniden eşleştirme gerektirir.

## Tanılama ve testler

Mac ve Windows günlük arayüzleri geliştirme kontrollerini varsayılan gizler. Normal arayüz FPS seçimi/bilgisi sunmaz; günlük bağlantı 60 FPS üst sınırını kullanır, eski kayıtlı 30 tercihi okunmaz. **Araçlar ve tanılama** günlük pencerede ve menü çubuğunda gizlidir; kodu korunur ve yalnız `MACBRIDGE_DEVELOPER_TOOLS=1` ile açıkça etkinleştirilir. Bu modda manuel IP/parmak izi, sanal ekran ve 30/60 FPS yerel deneyleri bulunur. Yerel deney 30 saniyede durur, görüntüyü dosyaya yazmaz veya ağa göndermez. Günlük Windows aktarımından ayrıdır. Geliştirici doğrulama seçenekleriyle daha uzun süreli kontrollere izin verilir. [Günlük kullanım ve test limitleri denetimi](docs/continuous-session.md#3-aralık--günlük-kullanım-limitlerinin-denetimi).

```sh
swift test --package-path macOS --configuration release
```

Donanım, ekran ve birlikte çalışabilirlik testleri açık ortam değişkenleri gerektirir; varsayılan pakette atlanmaları bu özelliklerin doğrulandığı anlamına gelmez. Gerçek ekranı etkileyen testler ve komutlar: [geliştirme rehberi](docs/development.md). Mac üzerindeki .NET/localhost veya çapraz derleme, gerçek Windows arayüzü/GPU testi değildir.

## Sade proje yapısı

```text
macOS/       SwiftUI gönderici, medya hattı, ayrı Objective-C sanal ekran köprüsü
windows/     WPF alıcı ve native Media Foundation/Direct3D decoder
pairing/     Yalnız ilk eşleştirme için yerel UKEY2 köprüsü
tests/       Protokol, eşleştirme, kurulum ve ölçüm kontrolleri
scripts/     Derleme, paketleme ve yerel doğrulama araçları
docs/        Kararlar, güncel plan ve gerçek ölçüm kayıtları
```

Ek sunucu projesi, bulut, telemetri ve otomatik güncelleme yoktur. Derleme çıktıları, anahtarlar ve ham deney kayıtları repoya eklenmez.

## Belgeler

- [Güncel iş planı](docs/work-plan.md), [mimari](docs/architecture.md), [güvenlik](docs/security.md).
- [Performans yöntemi](docs/performance.md), [Mac kaynak ölçümleri](docs/mac-resource-validation.md), [enerji sınırları](docs/energy-validation.md).
- [Kolay eşleştirme](docs/easy-pairing.md), [kalıcı kimlik/mTLS](docs/pairing.md), [video protokolü](docs/video-stream.md).
- [Sürekli oturum](docs/continuous-session.md), [kopma](docs/disconnection-validation.md), [kilit/oturum olayları](docs/session-lifecycle.md).
- [Önceki altı adım](docs/next-steps.md) ve [aşamalar](docs/roadmap.md) tarihsel kayıtlardır; eski kutular güncel eksik listesi yerine kullanılmaz.

GitHub deposu: [osmanozbk/MacBridge](https://github.com/osmanozbk/MacBridge).

## Lisans ve katkı

Ana proje [MIT lisanslıdır](LICENSE). İlk eşleştirme bileşenlerinin ayrı lisansları [pairing/README.md](pairing/README.md) içinde kayıtlıdır ve `ThirdPartyNotices.txt` olarak paketlenir. Katkı için [CONTRIBUTING.md](CONTRIBUTING.md), güvenlik bildirimi için [SECURITY.md](SECURITY.md), yayın öncesi inceleme için [açık kaynak notu](docs/open-source.md).
