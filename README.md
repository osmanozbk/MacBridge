# MacBridge

MacBook Air M4'ün masaüstünü, aynı yerel ağdaki Windows bilgisayarın monitörüne genişletmek için kişisel uygulama projesi.

Mac ana bilgisayardır. İkinci ekrandaki uygulamalar da Mac'te çalışır. Windows yalnızca görüntüyü alıp gösterir; Mac'in klavyesi ve trackpad'i kullanılmaya devam eder. Aynı yerel ağda Ethernet veya Wi-Fi kullanılabilir; Windows laptop ile Wi-Fi aktarımı da doğrulandı.

## Mac'i kurma

Mac 0.1.8'de kısa ilk açılış rehberi, kurulum/yardım ve kalıcı görünüm/FPS tercihleri bulunur. İmzalı yerel sürümü derleyip MacBridge'den çıktıktan sonra `python3 scripts/install-macos.py` ile `~/Applications` altına kurabilirsin. DMG/ZIP için `python3 scripts/package-macos.py` kullanılır. [Kurulum, doğrulama ve notarization sınırı](docs/macos-installation.md). Bu paket şu aşamada kişisel geliştirme/önizleme sürümüdür.

## Mevcut durum

Mac uygulaması küçük bir kontrol penceresi ve menü çubuğu kontrolleriyle çalışır. Windows aşaması başlatıldı; windows klasöründe sade .NET 10/WPF alıcı iskeleti var. Mac üzerinde çapraz derlendi; ilk Windows açılışı/tam ekran ve iki cihaz arasında tek taraflı TLS kullanıcı cihazında doğrulandı. Mac menüsünden 1920 × 1080 sanal ekran oluşturma, genişletilmiş masaüstüne alma ve kaldırma uygulanmıştır. Sanal ekranı ScreenCaptureKit ile yakalayıp VideoToolbox ile donanım H.264 kodlayan 30 saniyelik yerel deney eklendi. Kalıcı kimlik, manuel eşleştirme ve mTLS tanılaması eklendi; kayıtlı kimliklerle gerçek Mac → Windows laptop mTLS bağlantısı doğrulandı; yeniden başlatma/unutma senaryoları açık. 0.1.4 H.264 aktarım ve Windows Media Foundation/Direct3D 11 video deneyi eklendi; ilk gerçek Windows görüntüsü kullanıcı tarafından doğrulandı; uzun kullanım/netlik/enerji kabulü açık. İzinli gerçek akış, hareketli 30/60 FPS hedefleriyle otomatik denendi. 30 dakikalık karışık aktif/kilitli kaynak koşusu ve CPU/RSS örneklemesi tamamlandı; sürekli hareketli içerik ve kontrollü pil karşılaştırması henüz tamamlanmadı. Ölçüm sınırları doğrulama kaydındadır.

Öncelik sırası: güvenli ve doğru çalışma, düşük enerji tüketimi, sınırlı bellek kullanımı, okunaklı görüntü ve düşük gecikme. Bunların birbiriyle çatıştığı yerlerde ölçümle karar verilir. Güvenlik performans uğruna kapatılmaz.

## Yapı

```text
MacBridge/
├── README.md
├── AGENTS.md
├── docs/
│   ├── architecture.md
│   ├── performance.md
│   ├── security.md
│   ├── development.md
│   ├── roadmap.md
│   └── sources.md
├── pairing/                    # yalnızca ilk eşleştirme için native UKEY2 köprüsü
├── windows/                    # WPF alıcı
├── macOS/
│   ├── Package.swift
│   ├── Resources/Info.plist
│   ├── Sources/MacBridge/
│   ├── Sources/VirtualDisplayBridge/
│   └── Tests/VirtualDisplayTests/
└── scripts/
    ├── build-macos.sh
    └── measure-process.py
```

Mac gönderici ve ilk Windows alıcı iskeleti aynı depodadır. Windows tarafında eşleştirme, TLS ve native video decoder/gösterim kodu vardır; ilk gerçek görüntü doğrulandı, GPU kullanım ölçümü ve uzun kullanım açık. Şimdilik ortak kütüphane, sunucu projesi, paket yöneticisi bağımlılığı ve mimari katman şablonları yoktur. Gerçek ihtiyaç oluştuğunda ilgili uygulamanın içine sorumluluğu belli dosyalar eklenir.

## Başlatma

Komutlar bu klasörden çalıştırılır.

Mac'te Xcode, Swift 6.2+ ve CMake 3.25+ ile:

```sh
sh scripts/build-macos.sh
open build/MacBridge.app
```

CMake yoksa ilk geliştirme kurulumunda `python3 -m pip install --target build/pairing-tools cmake==4.1.2` kullanılabilir. Bu yalnızca derleme aracıdır; çalışan uygulama Python/CMake gerektirmez.

Uygulama açılışta kontrol penceresini gösterir; menüdeki “MacBridge’i aç…” ile yeniden öne getirilebilir. Sonuç, sıfır kare durumunda da pencerenin üstünde kalır; hata ayrıca gösterilir. “Ekran kaydı izni iste…” ile izin akışını kullanıcı başlatır. İzin sonrası gerekirse uygulamayı yeniden aç. “Sanal ekran oluştur” ikinci masaüstünü ana ekranın sağına yerleştirir; “Sanal ekranı kaldır” ekranı kapatır. “Ekran ayarlarını aç…” ile düzeni kontrol edebilirsin. “30 FPS yerel deneyi başlat” veya 60 FPS seçeneği, yalnızca sanal ekranı en fazla 30 saniye işler. Görüntü kaydedilmez/gönderilmez; menüde kodlanan/atlanan kare sayıları görünür. “Deneyi durdur” sanal ekranı açık bırakır; “Sanal ekranı kaldır” önce yakalamayı kapatır. Bu yerel deney başka cihaza görüntü göndermez. Ağdan gönderim için ayrı 0.1.4 video eylemi kullanılır. Derleme script’i varsa yerel Apple Development kimliğini kullanır; bu Mac’te yeniden derleme sonrası ekran izninin korunduğu doğrulandı. Kimlik yoksa ad-hoc imzaya döner ve uyarır. Sertifika/özel anahtar depoya konmaz; bu paket notarize edilmiş dağıtım sürümü değildir.

Windows kurulum/çalıştırma ve ilk cihaz kontrolleri: [Windows alıcısı](windows/README.md). WPF pencere/tam ekran ve ilk mTLS bağlantısı gerçek cihazda doğrulandı. Native video deneyi eklendi ve ilk sentetik görüntü Windows’ta görüldü; renk/netlik ve GPU kullanım ölçümü ayrıca kontrol edilecek.

Güncel çalışma sırası: [Altı adımlı kalan işler](docs/next-steps.md).

## Okuma sırası

1. [Mimari ve kapsam](docs/architecture.md)
2. [Optimizasyon ve ölçüm planı](docs/performance.md)
3. [Güvenlik gereksinimleri](docs/security.md)
4. [Geliştirme ve doğrulama](docs/development.md)
5. [Aşamalar ve tamamlanma koşulları](docs/roadmap.md)
6. [Kaynaklar ve teknik belirsizlikler](docs/sources.md)
7. [Yakalama/kodlama deneyi ve doğrulama sınırları](docs/capture-validation.md)
8. [Yaşam döngüsü ve uzun çalışma sonucu](docs/stability-validation.md)

Sanal ekran oluşturma/kaldırma, Sistem Ayarları’nda 1080p genişletilmiş ekran, hareketli test penceresi, normal deney sonucu ve çıkış/yeniden açılış doğrulandı. Kendi test penceresinin görünür ekrana dönüşü, ani süreç sonlandırmada ekran temizliği, süreç içi sistem bildirimi ve sanal ekran modu değişikliği de doğrulandı. Diğer uygulama pencereleri, gerçek kilitte tam kapanış, uyku/uyanma, sürekli hareketli uzun koşu ve enerji testleri açık kalıyor. [Sanal ekran kaydı](docs/virtual-display-validation.md) ve [medya kaydı](docs/capture-validation.md) gerçek sonuçları ayırır.

GitHub: [osmanozbk/MacBridge](https://github.com/osmanozbk/MacBridge) — private depo. Derleme çıktıları ve geçici deney dosyaları yüklenmez.


Windows 0.1.1 ve Mac geliştirici modunda sertifika parmak iziyle doğrulanan [TLS bağlantı deneyi](docs/tls-probe.md) vardır. Bu, karşılıklı eşleştirme veya görüntü aktarımı değildir.

Güncel iki cihaz akışı ve doğrulama sınırları: [Kalıcı eşleştirme / mTLS](docs/pairing.md).

0.1.4 profili, native Windows derleme gereksinimi ve kabul sınırları: [İlk video aktarımı](docs/video-stream.md).

0.1.5: Tam ekran artık yalnızca videoyu gösterir, eşleştirme ayarları katlanabilir ve varsayılan aktarım profili 60 FPS’tir. 30 seçeneği korunur; sabit 60 FPS/enerji kabulü ölçülmeden tamamlanmış sayılmaz. [Yöntem ve testler](docs/fullscreen-60fps.md).

0.1.6 aşama sayaçları, 508 onaylı kısa koşu ve ölçüm sınırları: [Video zamanlaması](docs/video-timing.md).

7 Kasım önceliği: bu aşamada 50–60 FPS yeterli; Mac CPU/RAM/enerji maliyeti ana hedef. [Kısa hareketli/statik kaynak kontrolü](docs/mac-resource-validation.md) ve [kullanıcı dostu ilk bağlantı önerisi](docs/easy-pairing.md). 0.1.7’de yerel cihaz keşfi ve iki tarafta kısa kod onayı eklendi; Mac/C# yerel testleri geçti, gerçek iki cihaz kabulü aşağıdaki kayıtta izlenir.

Günlük Mac → Windows aktarımı artık 30 saniyede kapanmaz. Kullanıcı durdurması, bağlantı hatası veya kilit/uyku gibi sistem olaylarıyla kapanır; otomatik yeniden başlamaz. Yerel ve ölçüm testleri süreli kalır. [Sürekli oturum ve doğrulama sınırları](docs/continuous-session.md).
