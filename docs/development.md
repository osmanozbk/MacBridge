# Geliştirme ve doğrulama

## Ortam

6 Kasım 2026 tarihinde yerel komut çıktıları: Xcode 27.2 (27B52), Swift 6.4.2, arm64 macOS 27.2 hedefi, .NET SDK 10.0.301. Bunlar bu makinede gözlenen değerlerdir; tümü için ayrıca stable/beta yayın kanalı doğrulanmadı. Proje herhangi bir beta özelliği gerektirecek şekilde tasarlanmadı.

Mac uygulaması Swift tools 6.2 ve macOS 14+ derleme hedefi kullanır; Observation nedeniyle ilk iskeletin 13.0 alt sınırı yükseltildi. Full ürün desteği private sanal ekran deneyi sonrası kesinleşecek. Windows aşaması kullanıcı tarafından başlatıldı; windows klasöründeki WPF projesi .NET 10 SDK kullanır. Windows sürümü, GPU modeli/sürücüsü ve monitör bilgisi alıcı aşamasında kaydedilecek.

## Mac

Proje kökünde:

```sh
swift build --package-path macOS --configuration release
sh scripts/build-macos.sh
open build/MacBridge.app
```

Swift paketi Xcode'da macOS/Package.swift ile de açılabilir. Script, Release binary’sini basit bir .app içine koyar. Yerel Apple Development kimliği varsa onunla, yoksa uyarı vererek ad-hoc imzalar. Günlük arayüz Ekran ekle ile bağlantıyı yönetir; menü çubuğu durum, durdurma ve çıkış eylemlerini sunar. Ekran ana ekranın sağına yerleştirilir; çıkış oturumu durdurur. Sanal ekran ve 30/60 FPS süreli yerel kodlama deneyleri yalnız `MACBRIDGE_DEVELOPER_TOOLS=1` ile görünür. Güncel sürümde kullanıcı Ekran ekle penceresini açınca yerel cihaz keşfi ve kısa kodla eşleştirme çalışır; boşta sürekli keşif yapılmaz.

Info.plist uygulama kimliği/sürümü, simge, menü uygulaması davranışı, yerel ağ kullanım açıklaması ve _macbridge._tcp Bonjour servis türünü içerir. Bundle kimliği local.macbridge.sender olarak sabittir. Script’in seçtiği yerel Apple Development imzası bu makinede kullanıldı; aynı kimlikle yeniden derleme sonrasında izin korundu. Yakalama izni menüde kullanıcı tarafından başlatılır. İmza kimliği değişirse veya ad-hoc fallback kullanılırsa macOS yeniden izin isteyebilir. Birden çok kimlikte seçimi sabitlemek için MACBRIDGE_SIGNING_IDENTITY ortam değişkeniyle yerel kimlik adı veya SHA-1 verilebilir. Özel anahtar Keychain içinde kalır; dağıtım/notarization yapılmadı. SwiftPM iskeleti dağıtım paketi veya kalıcı izin yönetimi çözümü olarak sunulmaz. Gerektiğinde sade bir Xcode app target'a geçilir; proje üretim aracı bağımlılığı sırf bu amaçla eklenmez.

## Windows alıcısı

windows/MacBridge.Receiver.csproj .NET 10/WPF alıcısını içerir. Kalıcı kimlik/mTLS, kısa kodlu ilk eşleştirme, DNS-SD, native Media Foundation/Direct3D 11 video ve tam ekran uygulanmıştır. İlk gerçek görüntü ve 180 saniye aktarım doğrulandı; uzun GPU/netlik/enerji kabulü açık kalır. Kurulum ve çalıştırma [Windows rehberinde](../windows/README.md). Mac üzerinde win-x64 Release çapraz build/publish geçti. WPF, TLS ve donanım decoder entegrasyonunun gerçek çalıştırma testi Windows bilgisayarda yapılır. Bu Mac üzerinde Windows uygulamasını çalıştırabildiğimiz varsayılmaz.

İlk Mac deneyleri için Windows gerekmez: ikinci ekran oluşturma/kaldırma, pencere taşıma, yakalama, donanım encoder seçimi ve yerel kaynak tüketimi burada sınanabilir. Windows olmadan uçtan uca gecikme, alıcıdaki netlik ve toplam sistem davranışı doğrulanmış sayılmaz.

## Çalışma biçimi

Küçük, tek amaca yönelik değişiklikler yap. İlgili platformun derlemesini al. Basit UI için ek mimari katman ekleme. Önemli iş mantığı UI dışına çıktığında dosya bazında ayır; gerçekten gerekmeden generic arayüz, servis container veya ortak modül oluşturma.

Testleri riskli davranışlara yönelt: kısmi paket okuma, aşırı boyut, kimlik reddi, timeout, kesilen oturum, tekrar durdurma ve kaynak temizliği. Sanal ekran köprüsü ve oturum yaşam döngüsü için odaklı Swift Testing testleri eklendi. Gerçek ekranı değiştirdikleri için açıkça etkinleştirilir ve aynı test grubunda sırayla çalışırlar.

```sh
MACBRIDGE_DISPLAY_TEST=1 swift test --package-path macOS --configuration release
```

Test 20 kez ekran oluşturup kaldırır; masaüstü kısa süreli yeniden düzenlenebilir. Varsayılan `swift test` bu donanım testlerini atlar; atlanmış test başarılı donanım doğrulaması sayılmaz. Test çalışırken uygulamadaki sanal ekran kapalı olmalı, başka ekran takılıp çıkarılmamalı.

## Doğrulama sınırları

İlk iskeletin derlenmesi, sanal ekranın veya aktarımın çalıştığı anlamına gelmez. Performans testi ancak gerçek pipeline olduğunda anlamlıdır. Başlangıç doğrulaması sonuçları docs/sources.md içinde tutulur. UI açma, VoiceOver ve karanlık/açık görünüm kontrolü yapılmadıysa açıkça belirtilir.

Geliştirme derlemesinin .build ve build çıktıları .gitignore kapsamındadır. Kaynak arşivi paylaşılırken bunlar eklenmez. Eşleştirme anahtarları, ekran görüntüleri ve Instruments izleri repoya konmaz; gerekiyorsa anonimleştirilmiş ölçüm özeti eklenir.


## Medya testleri ve ölçüm

```sh
MACBRIDGE_MEDIA_TEST=1 swift test --package-path macOS --configuration release
```

Sentetik NV12 görüntüleri gerçek donanım encoder'a verir; ekran kaydı izni istemez ve ekrandaki içerikleri okumaz. Varsayılan testlerde sayaç kapasitesi, hatalı hedef ekran ve iptal gibi izinsiz kontroller çalışır; donanım/ekran testleri opt-in'dir. Tüm kontroller için iki env değişkeni birlikte verilebilir. Performans ölçerken ekran döngüsü testleriyle encoder testlerini birlikte çalıştırma; birbirlerinin yükünü etkilerler.

Gerçek yakalama için build/MacBridge.app içindeki menüden ekran kaydı izni verilir. İzin sonrası macOS yeniden başlatma isterse yalnızca MacBridge'i kapat/aç. Sanal ekranı oluştur, 30 FPS deneyi başlat, 30 saniye sonunda sayaç ve hatayı kontrol et. Aynı koşullarda 60 FPS ile tekrar et. Bu aşamada deney sonucu uygulama kapanınca tutulmaz; kareler hiçbir zaman dosyaya yazılmaz.

scripts/measure-process.py yalnızca geliştirme aracıdır, uygulamanın runtime bağımlılığı değildir. Python 3 ve macOS ps kullanır. Komut/ekran içeriğini okumaz; hedef sürecin CPU zamanı ve RSS'ini örnekler. [Optimizasyon belgesindeki](performance.md) yöntemi ve sınırları dikkate al.


## Gerçek uygulama üzerinden otomatik yakalama testi

Uygulamanın kendi TCC kimliği kullanılsın diye xctest yerine paket Launch Services ile başlatılır. Ekran kaydı izninin kullanıcı tarafından verilmiş olması gerekir. Başka bir MacBridge örneği kapalı olmalı. Komutu proje kökünde çalıştır:

```sh
open -W -n -a "$PWD/build/MacBridge.app" --stdout "$PWD/build/capture-30.jsonl" --stderr "$PWD/build/capture-30.stderr" --args --validate-capture --fps=30
```

60 profili için dosya adları ve --fps=60 kullanılır. stdout append edilebilir; her koşunun son JSON satırını değerlendir veya her koşu için yeni dosya adı seç. Bu mod kendi sanal ekranını ve hareketli test penceresini oluşturur, gerçek akışı varsayılan 30 saniye çalıştırır, temizler, JSON raporlar ve uygulamadan çıkar. Fiziksel ekran ya da kullanıcı penceresi sürüklenmez. Normal çalışma sırasında bu test modu etkin değildir.

stdout içindeki `type=progress` satırları ara bilgidir; sonucu `type=result` satırından oku. `passed=true`, hata olmaması, en az bir kare kodlanması, istenen sürenin tamamlanması (veya seçilmiş kesinti olayının gözlenmesi) ve ekran kümesinin geri dönmesi anlamına gelir. `fixtureRecoveredToVisibleScreen` ayrıca raporlanır; başka uygulama pencerelerinin dönüşünü kanıtlamaz. Sabit 30/60 FPS, metin netliği, pil ömrü veya sızıntısızlık sertifikası değildir. Rapor yalnızca sayılar ve hata bilgisi içerir; görüntü dosyası oluşturulmaz.


### Uzun çalışma ve kesinti senaryoları

Normal arayüz deneyleri 30 saniyede kalır. Geliştirici modu `--duration=1…1800` ile sınırlı süre kabul eder. Geçersiz, yinelenen sayısal veya bilinmeyen seçenekler deneyi başlatmadan hata verir; yanlış yazılmış süre sessizce 30 saniyeye dönmez.

```sh
open -W -n -a "$PWD/build/MacBridge.app" --stdout "$PWD/build/long-30.jsonl" --stderr "$PWD/build/long-30.stderr" --args --validate-capture --fps=30 --duration=1800
```

`--interrupt-after=5` eklenirse uygulamanın kendi sürecine `NSWorkspace.willSleepNotification` gönderilir. Bu, bildirim işleyicisi ve kaynak temizliğini sınar; bilgisayarı uyutmaz veya kilitlemez. Buna `--change-display-mode` de eklenirse uyku bildirimi yerine yalnızca uygulamanın oluşturduğu sanal ekran public CoreGraphics ile 1280 × 720'ye geçirilir. Oturumun değişikliği algılayıp durması beklenir; fiziksel ekran değiştirilmez. Kesinti zamanı süreden kısa olmalıdır.

Kaynak örnekleyicide `--progress-every=60` dakikalık sayısal özet basar. Tam örnekler `--output` dosyasına yalnızca ölçüm sonunda yazılır. Aynı sürecin kapanışıyla `status=process_unavailable` oluşabilir; başarılı uygulama raporuyla birlikte yorumla. PID yeniden kullanımı kontrol edilir. Örnekleyici uygulamaya debugger bağlamaz ve kare okumaz.

30 dakikalık deney sırasında sistemin boşta uyumasını engellemek gerekiyorsa, ayrı geliştirme oturumunda `caffeinate -i -w UYGULAMA_PID -t 1860` kullanılabilir. Bu uygulamanın üretim davranışı değildir; süreç veya süre bitince bırakılır. Ekran kilidi ve ekran uyuması engellenmez, kalıcı güç ayarı yazılmaz. Gerçek uyku/kilit testi ayrı kullanıcı oturumunda yapılmalıdır.


### Kullanıcı tarafından oluşturulan gerçek kilit testi

`--validate-capture --fps=30 --duration=120 --expect-system-pause` kendi başına kilit/uyku oluşturmaz. Başlangıç `type=progress` satırı geldikten sonra kullanıcı Mac’i kilitler; sistem olayı temizliği tetiklerse rapor erken başarıyla biter. Olay sürede gelmezse başarısız olur. Bu seçenek sentetik kesinti/mod değişikliğiyle birleştirilmez. Kimlik doğrulamasını yalnızca kullanıcı macOS üzerinde tamamlar. Sonuç ve API sınırları [yaşam döngüsü kaydında](session-lifecycle.md).


## İki platform için güncel iş akışı

Kullanıcının kararıyla Mac ve Windows kaynakları bu Mac çalışma kopyasında geliştirilir, commit/push yapılır. Windows bilgisayar/laptop aynı depodan git pull --ff-only alıp uygulamayı çalıştırır. Windows agent kullanma zorunluluğu yoktur. Günlük bağlantıda Ekran ekle ile yerel keşif ve ilk seferde iki tarafta aynı kısa kod onayı kullanılır; IP/parmak izi taşımak normal akış değildir. Kimlik kaydı korunur, güncel adres keşiften bulunur. Manuel IP/parmak izi yalnızca tanılamadır. Kopma sonrası kullanıcı eylemi olmadan görüntü aktarımı yeniden başlamaz. Yerel derleme/loopback kontrolleri gerçek Windows UI veya Schannel doğrulaması sayılmaz.
