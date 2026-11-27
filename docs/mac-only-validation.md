# Windows olmadan Mac doğrulaması — 27 Kasım 2026

Kaynak başlangıcı `c25cc22`. Bu çalışmada üretim medya/bağlantı kodu, kuyruklar, bitrate, FPS üst sınırı ve güven kayıtları değiştirilmedi. Amaç mevcut Mac kontrollerini yeniden çalıştırmak ve güncel kalan işleri Windows bağımlılığına göre ayırmaktır. Windows uygulaması veya gerçek decoder çalıştırılmadı.

## Ortam

MacBook Air M4 / arm64, macOS 27.2.1 (26B131), Xcode 27.2 (27B52), Swift 6.4.2, .NET 10.0.301. Proje minimumu macOS 14; başka macOS sürümü kabulü değildir. Güç kaydı AC bağlı / %80, şarj olmuyor. Parlaklık, Low Power Mode, diğer uygulamalar ve ortam sıcaklığı kontrollü sabitlenmedi. Bu çalışma pil/enerji veya sürümler arası performans karşılaştırması değildir.

## Yeniden geçen kontroller

| Kontrol | Gerçek sonuç / sınır |
| --- | --- |
| İmzalı Release uygulama | `sh scripts/build-macos.sh` geçti; kaynak bağımlılıkların önceden indirilmiş yerel kopyaları kullanıldı. Mevcut Protobuf CMake policy deprecation uyarısı derlemeyi durdurmadı. |
| Normal Swift test paketi | 36 kayıtlı test; 15 opt-in test atlandı, kalanlar geçti. XCTest'in 0 test satırı tek başına sonuç değildir; Swift Testing özeti esas alınır. |
| HardwareEncoderTests | Opt-in 5 test ayrıca geçti. 30 profilinde 30, 60 profilinde 60 sentetik kare kodlandı; tepe encoder kapasitesi 2. Hatalı girdi, senkron pause, Annex B ve frame metadata kontrolleri geçti. Bu kısa encoder girdisi gerçek ekran FPS ölçümü değildir. |
| Sanal ekran/oturum testleri | Opt-in seçili grup 10 test geçti. 20 oluşturma-kaldırma, tekrar durdurma, iptal, sentetik kilit ve public API ile sanal konum/çözünürlük/yansıtma kontrolleri. Fiziksel uyku veya gerçek izin iptali yapılmadı. |
| Yerel video senaryoları | 60/30, sabit içerik, geciken/yanlış/eksik ACK, kopma, yanlış ready: 8 senaryo beklenen sonuçlarla geçti; ekranlar geri kaldırıldı. Localhost .NET ayrıştırıcı/onay alıcısıdır; Windows GPU veya gerçek ağ değildir. Ham kayıt `build/video-check-l9nsc75a`. |
| C# protokolü | Parçalı okuma, temiz/kısmi EOF, tahsis öncesi boyut, sıra/zaman, SPS/PPS/IDR ve NAL kontrolleri geçti. |
| C# dinleyicisi | TCP keepalive seçenekleri, mTLS sonrası iptal, görev/handler kapanışı ve portun bırakılması geçti. Native Windows decoder iddiası yoktur. |
| Native UKEY2 | 20 geçici oturumda agreement/onay/şifreli kimlik/replay/girdi sınırları geçti. Kasıtlı replay denemelerinde hata satırı beklenir; testin PASS özetiyle birlikte yorumlanır. |
| C# eşleştirme | Native köprü, onay, şifreli kimlik, replay, uzunluk/truncation ve iptal geçti. |
| Swift–C# interop | Opt-in test aynı kısa kodu ve şifreli kimlik sonucunu doğruladı. Kullanıcının kalıcı kimliği veya güven deposuna yazmadı. |
| Güç özeti aracı | İki Python testi geçti; birim/zaman penceresi/çift GPU saymama ve geçersiz koşuyu reddetme. Yeni güç ölçümü yapılmadı. |
| Kişisel installer | İmzalı gerçek bundle ile iki test geçti: geçici hedefe kur/tekrar kur; yabancı bundle'ı koru. Kurulu kullanıcı uygulamasının üzerine yazılmadı. |
| ZIP/DMG | Yeniden üretildi; ZIP çıkarma, salt okunur DMG mount/detach, executable/plist/simge/native dylib/lisans byte eşliği, nested imza, debug entitlement olmaması ve manifest SHA-256 doğrulandı. ZIP 1,796,685 bayt; DMG 1,815,040 bayt. Notarization yapılmadı. |

## Kısa Mac arayüz kontrolü

Devam eden yerel deneyde yardım düğmesi ve ana kontroller AX ağacında etiketleriyle görüldü. Yardımda sürüm 0.1.8 (8), izin/bağlantı açıklamaları ve Sistem/Açık/Koyu tercihleri görüldü; Return ile Tamam varsayılan eylemi çalıştı ve ana pencereye dönüldü. Tercihler değiştirilmedi. Bu yaklaşık 332–341 sn aralığındaki kısa UI etkileşimi kaynak koşusuna dahildir. Tam klavye navigasyonu, VoiceOver, farklı boyutlar ve diğer uygulamalar/Spaces kabulü değildir.

## Safari tam ekran / aktif kaldırma kontrolü

Uzun ölçüm bittikten sonra normal uygulamada ayrı sanal ekran oluşturuldu. Safari’de yalnız test için yeni pencere açılıp yerel `scripts/fixtures/text-scroll.html` yüklendi; Window → Move to MacBridge ve View → Enter Full Screen seçildi. Sonraki menüde Exit Full Screen görülerek mod geçişi doğrulandı. MacBridge 60 üst sınırlı yerel deneyi başlattı ve kare üretti. Aktif deney sırasında Kaldır ile ekran kapandı, arayüz Bağlantıya hazır / Kapalı oldu; son kodlanan 674, gelen/atlanan 723/1 görüldü. Gelen callback sayısı kodlanan kare sayısıyla aynı sayaç değildir.

Safari’nin sanal ekran üzerinde ekran görüntüsü aracı çıktı veremedi. Ekran kaldırıldıktan sonraki pencerede odak/kullanıcı arayüzü değiştiği için fiziksel ekrana dönüş ve tam ekran Spaces kabulü kesinleştirilemedi. Kullanıcının diğer Safari sekmeleri kapatılmadı veya yeniden kullanılmadı. Bu kontrol başka uygulamanın normal/tam ekran penceresine geçiş ve aktif yakalamada kaldırmanın işlev kaydıdır; alıcı görüntüsü/netlik veya bütün Spaces senaryolarının kabulü değildir. MacBridge araçlar kapalı, Sistem görünümü, 60 FPS tercihi ve yakalama/sanal ekran kapalı bırakıldı.

## Uzun yerel yakalama — tamamlandı

İmzalı Release uygulama kendi hareketli sentetik sanal ekranını **1800 saniye** işledi. `passed=true`, `restoredDisplays=true`, kapanışta `inFlight=0`, tepe işlemdeki encoder karesi **2**. Test penceresinin görünür ekrana dönüşü `true`. Sistem olayı/uyku taklidi kullanılmadı; test süre sonunda temizlendi. Maksimum termal durum kodu 0 (0: nominal).

| Yerel sonuç | Değer |
| --- | ---: |
| Kodlanan | 80560 |
| Alınan / complete durumlu yakalama callback'i | 94196 / 80566 |
| Complete olmayan durum nedeniyle atlanan callback | 13630 |
| Atlanan | 6 |
| Hatalı girdi | 0 |
| Uygulamanın 1800 sn sayacına göre kodlanan ortalama | 44.76 FPS |
| Dış süreç örnekleme süresi / bu pencereye göre yaklaşık kadans | 1810.9 sn / 44.49 FPS |
| Encoder çağrısı-tamamlama ortalaması | 9.09 ms |
| Encoder maks | 145.43 ms |
| İlk 120 sn sonrası örnek süresi | 1691.0 sn |
| Uygulama CPU ortalaması, 100%=bir çekirdek | %18.52 |
| İlk 120 sn sonrası RSS başlangıç / tepe / son | 95.84 / 116.12 / 103.06 MiB |
| 120 sn sonrası ilk 5 dk RSS ortalaması | 98.74 MiB |
| Son 5 dk RSS ortalaması | 102.75 MiB |
| 600 sn sonrası ilk 5 dk RSS ortalaması | 110.02 MiB |

Physical footprint ayrı ölçüldü; RSS ile aynı değer değildir:

| Yaklaşık an | Physical footprint |
| --- | ---: |
| 120 sn | 115.97 MiB |
| 900 sn | 124.88 MiB |
| 1740 sn | 130.97 MiB |

Dış örnekleyici 1810,9 sn gözledi; uygulamanın geçen süre sayacı 1800 sn raporladı. Başlangıç/kapanış ve zamanlayıcı sapmasının payları ayrı ölçülmedi. Bu nedenle 44,76 değeri hassas capture-span FPS olarak sunulmaz; sonuç yaklaşık 44–45 FPS ve 50–60 hedefinin altındadır.

Bu 30 dakikalık koşu **kesintisiz yerel yakalama/kodlama ve süre sonu temizliğini** doğrular. Ortalama FPS, encoder'ın kapasite sınırı veya gerçek Windows aktarım FPS'i değildir. Bu desendeki düşük kadansın ağ olmadan da görülebildiği gözlemi, önceki gerçek ağ/ACK hatasının kök nedenini açıklamaz; kaynak çizimi, yakalama ve kodlama etkileri ayrı ölçülmeden neden seçilmez. Sabit 60 için kapasite/kuyruk artırılmadı. RSS'teki dalgalanma, özellikle 332–341 sn'deki yardım etkileşimi, toplam işlem ömrünün parçasıdır; değişimin tamamı capture hattına atfedilmez. 600 sn sonrası ilk 5 dk değeri bu etkileşimden sonraki eğilime ek bakıştır; önceden tanımlanmış eş koşullu A/B kabulünün yerine geçmez. Tek koşu sızıntısızlık garantisi veya ürün bellek bütçesi vermez.

Yöntem: 1080p/60 üst sınırı, SDR NV12, hardware-required H.264, 12 Mbit/s hedef; SCK queueDepth 3 / encoder kapasitesi 2. Ağ ve alıcı yoktur; kodlanmış veri sayılıp bırakılır. Piksel dosyası oluşturulmadı. CPU/RSS saniyede bir dış araçla örneklendi; ilk 120 sn ayrıldı. Canvas test kaynağı çizimi CPU'ya dahildir. İlk aşamada diğer test/paket işleri, 332–341 sn'de kısa yardım kontrolü yürütüldü. Üç footprint çağrısının etkisi sıfır sayılmaz. Parlaklık/arka plan kontrollü sabitlenmedi. Enerji/pil veya sürümler arası performans karşılaştırması değildir.

Yalnız geliştirici koşusunda `caffeinate -i -w PID -t 1850` boşta sistem uykusunu geçici engelledi; ekran kilidi, ekran uyuması ve kalıcı güç ayarları değiştirilmedi. Koşu sonunda bu süreç de sonlandırıldı. Ham sayısal kayıt, kaynak örnekleri, footprint raporları ve orkestrasyon script'i ignored `build/mac-only-20261127` içindedir.

## Tekrarlama

Komutlar depo kökünde çalışır. Ekran testleri masaüstü düzenini geçici etkileyebilir; mevcut sanal ekran kapalı olmalı. Ekran ve kaynak testleri aynı anda çalıştırılmaz.

```sh
sh scripts/build-macos.sh
swift test --package-path macOS --configuration release
MACBRIDGE_MEDIA_TEST=1 swift test --package-path macOS --configuration release --filter HardwareEncoderTests
MACBRIDGE_DISPLAY_TEST=1 swift test --package-path macOS --configuration release --filter 'VirtualDisplayLifecycleTests|DisplaySessionTests|DisplayUsageTests'
python3 -B scripts/check-video-stream.py
MACBRIDGE_INSTALL_TEST=1 python3 -B -m unittest discover -s tests -p test_macos_install.py
python3 -B -m unittest discover -s tests -p test_power_summary.py
MACBRIDGE_PAIRING_TEST=1 swift test --package-path macOS --configuration release --filter EasyPairingInteropTests
python3 -B scripts/package-macos.py
```

Interop testi için önce `dotnet build tests/ReceiverProbeChecks -c Release` ve native pairing build'i gerekir; mevcut yerel video script'i bunlardan .NET build'ini yapar. C# kontrolleri `dotnet tests/ReceiverProbeChecks/bin/Release/net10.0/ReceiverProbeChecks.dll --video-protocol` / `--video-listener` / `--easy-pairing` ile seçilir. Sonuncuda `MACBRIDGE_PAIRING_LIBRARY` mevcut yerel dylib yoluna ayarlanır. Native sınırlar `build/pairing-native/PairingBoundaryChecks` ile çalışır.

Uzun koşunun uygulama komutu (ayrı, boşta bir test oturumunda):

```sh
open -n -W -a "$PWD/build/MacBridge.app" --stdout /tmp/macbridge-long.jsonl --stderr /tmp/macbridge-long.stderr --args --validate-capture --fps=60 --duration=1800
```

CPU/RSS için mevcut `scripts/measure-process.py` kullanılabilir. Bu çalışmanın ham örnekleri/footprint raporları ve kullanılan dış orkestrasyon script'i ignored `build/mac-only-20261127` altında tutulur; repoya ham sistem kaydı eklenmez. Uzun koşunun ilk iki başlatma denemesi Desktop altındaki çıktı yolu ile Launch Services -10810 hatası verdi ve ölçüme alınmadı; geçici çıktı klasörüyle kısa 3 sn açılış doğrulandıktan sonra yeni uzun koşu başlatıldı. Hata için doğrulanmış bir sistem kök nedeni iddia edilmez.

## Açık kalan Mac kabulü

Özellikle physical footprint 115,97 → 124,88 → 130,97 MiB arttı. Son beş dakika RSS ortalaması 102,75 MiB olsa da bu, footprint artışını geçersiz kılmaz. İlk sonraki otomatik Mac işi; kullanıcı arayüzü etkileşimi olmayan aynı kaynakla tekrarlı ölçüm ve gerekirse Allocations ile tutulan tahsisleri ayırmaktır. Sızıntı veya beklenen cache olduğu doğrulanmadan kod değişikliği yapılmadı.


Kullanıcı gerçek uyku/uyanma ve izin değiştirme adımlarını sonraya bıraktı. Diğer uygulamalar/Spaces ve aktif yakalamada Sistem Ayarları düzen değişimi; tam VoiceOver/klavye kabulü; kontrollü uzun A/B enerji ve pil koşulları; Developer ID/notarization ve başka temiz Mac Gatekeeper kontrolü tamamlanmış değildir. 27 Kasım yerel imza sorgusunda Developer ID Application kimliği sayısı 0 bulundu. [Güncel iki gruplu plan](work-plan.md) bu sınırları korur. Başarılı localhost veya sentetik bildirim testi bu satırları kapatmaz.
