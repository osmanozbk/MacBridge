# Video aşamalarının ölçümü — 0.1.6

7 Kasım 2026. Amaç, 60 FPS hedefindeki eksik karelerin hangi aşamadan kaynaklandığını ayırmaktır. Aktarım kredisi hâlâ birdir; protokol, kuyruk sınırları ve zaman aşımı politikası değiştirilmedi.

## Sayaçların anlamı

Mac CLI video doğrulaması sabit boyutlu toplam/ortalama/maksimum süre tutar. Kare başına log, geçmiş listesi veya yeni Task yoktur. Normal GUI aktarımında ayrıntılı Mac zamanlaması kapalıdır.

- `packetPreparation`: kodlanmış örneğin sınırlı Annex B paketine çevrilmesi.
- `acknowledgementRoundTrip`: paket hazır olduktan onay gelene kadar; TLS, iki ağ yönü, Windows planlama, decoder ve sunum çağrısını birlikte içerir. Saf ağ RTT veya optik gecikme değildir.
- `reservationCycle`: ham karenin kodlamaya kabulünden onaya kadar. İlk örnek ayrıca tutulur; `steadyAverageMilliseconds` ilk örnek hariç ortalamadır, kararlı durum garantisi değildir.
- `activeSeconds`: ilk kabulden son onaya süre; `acknowledgedFramesPerSecond` bu süredeki onay hızıdır. `mediaFramesPerSecond`, ilk ve son onaylı medya zamanları arasındaki aralıkları kullanır.
- `completeCaptureFrames`: geçerli tam yakalama kareleri. `networkGateRejections` yeniden denemeleri de içerir, benzersiz kayıp kare sayısı değildir. `pendingRawReplacements`, bekleyen ham karenin daha yenisiyle değiştirilmesidir.
- Encoder süresi, gönderim/paketleme öncesindeki VideoToolbox callback girişinde biter; önceki sürümlerin callback içindeki ek işlemleri de içeren sayılarıyla birebir karşılaştırılmaz.

Windows oturum sonunda decoder çağrısı ortalama/maksimumunu, decoder kuyruğu ortalamasını ve TLS onay yazma süresini gösterir. Decoder çağrısı native decode + GPU/sunum işini teslim etme süresidir; GPU tamamlanma veya ekrandaki piksel gecikmesini ölçmez. TLS yazma süresi de ağ RTT değildir. Sonuç metni Esc ile tam ekrandan çıkınca seçilip kopyalanabilir. Windows ölçümü yalnızca aktif alıcı oturumunda çalışır.

## Kısa gerçek cihaz koşusu

MacBook Air M4, 16 GB, macOS 27.2, Release; Windows laptop Wi-Fi. Mac AC gücünde, Low Power Mode kapalı. 1920 × 1080 SDR H.264, 60 FPS hedefi, hareketli doğrulama deseni, yaklaşık 10 saniye. Isınma ve eş koşullu tekrar yapılmadı; sonuçlar ön ölçümdür.

| Ölçüm | Sonuç |
| --- | --- |
| Kodlanan / onaylanan | 508 / 508 |
| İlk kabul → son onay | 10,031 sn |
| Onay hızı | 50,64 kare/sn |
| Encoder ortalama / maksimum | 7,86 / 37,23 ms |
| Paket hazırlama ortalama / maksimum | 0,079 / 0,157 ms |
| Onay çevrimi ortalama / maksimum | 7,23 / 74,98 ms |
| İlk örnek hariç onay çevrimi ortalama | 7,10 ms |
| Kabul → onay ortalama | 15,18 ms |
| Tam yakalama kareleri | 513 |
| Ham kare değiştirme | 5 |
| Temiz kapanış / ekran geri alma | Geçti |

Bu koşuda Windows eski sürümdü; Windows decoder/kuyruk süreleri ve kullanıcı tarafından okunan gösterim sayısı henüz yoktur. 508, decoder girdisi onayıdır. Önceki 398/398 koşusuna göre artış, tek ve kontrolsüz koşudan dolayı optimizasyon kazancı sayılmaz.

Ayrı 10 saniyelik ağsız kontrol aynı 60 hedefli desenle 561 kare kodladı; atlanan sıfır, encoder ortalaması 8,17 ms, maksimum 28,64 ms, en yüksek eşzamanlı kare iki, termal durum nominaldi. Bu kontrol de sabit 60 sağlamadı. Kaynak çizimi/WindowServer/yakalama zamanlaması ile ağ/alıcı etkisini birlikte incelemek gerekiyor. Sadece ağ kuyruğunu büyütmek için yeterli kanıt yok.

CPU, RAM, enerji, GPU motor kullanımı veya optik gecikme bu koşuda ölçülmedi. Uzun süreli kabul açık kalır.

## Doğrulama ve sıradaki kontrol

Süre toplamı/ilk örnek ayrımı ve sayaç anlamı testleri, gerçek donanım encoder 30/60 ve hatalı girdi/pause/paket sınırları geçti (8 test). Yerel mTLS aktarım testleri doğru 30/60 profilini, gecikmeli/yanlış onayı, tıkanmayı, kopmayı ve yanlış hazır yanıtını sınar. Bunlar fiziksel Windows decoder testi değildir. Windows derleme/yerleşim CI sonucu ayrıca kaydedilir.

Sonraki kısa koşu: Windows 0.1.6 alıcısını aç, görüntü alıcısını başlat, Mac’ten 60 hedefli 10 saniye aktar; Esc sonrası bütün sonuç metnini al. Bu sonuçtan sonra tek değişkenli bir iyileştirme seçilir.

Kaynaklar: [Apple monoton saat](https://developer.apple.com/documentation/dispatch/dispatchtime/uptimenanoseconds), [Microsoft Stopwatch](https://learn.microsoft.com/en-us/dotnet/api/system.diagnostics.stopwatch.gettimestamp?view=net-10.0), [WPF salt okunur metin](https://learn.microsoft.com/en-us/dotnet/api/system.windows.controls.primitives.textboxbase.isreadonly?view=windowsdesktop-10.0). Mac saati uyku süresini içermez; kilit/uyku yaşam döngüsü aktarımı ayrıca durdurur. İki cihazın saatleri birbirinden çıkarılmaz. macOS 14 / .NET 10 hedefleri korunur.

## Windows CI kabulü

[42361706325](https://github.com/osmanozbk/MacBridge/actions/runs/42361706325) koşusu `2162bb1` için başarılı: protokol kontrolleri, MSVC/native + WPF publish, gerçek Windows WPF tam ekran geometri/F11/Esc testi ve native hatalı pencere/FPS sınırları geçti. [0.1.6 win-x64 paketi](https://github.com/osmanozbk/MacBridge/actions/runs/42361706325/artifacts/13570027416) üretildi; paket 7 gün tutulur. İndirilen EXE/native DLL x64 ve yerel ZIP bütünlüğü doğrulandı. Bu CI, fiziksel laptop GPU performans ölçümü değildir.

## 0.1.6 ile gerçek laptop tekrarı

7 Kasım 2026, kullanıcı güncel alıcıyı başlattığını bildirdikten sonra aynı kayıtlı cihaza 60 hedefli 10 saniyelik sentetik aktarım yapıldı. Kod `2162bb1`, belge HEAD `c870402`. Mac sonucu başarılı, stderr boş ve sanal ekran geri alındı.

- Kodlanan/onaylanan: 542/542; aktif süre 10.044 sn, onay hızı 53.96 kare/sn.
- Encoder ortalama/maksimum: 8.11/32.13 ms.
- Paket hazırlama ortalama/maksimum: 0.077/0.199 ms.
- Onay çevrimi ortalama/maksimum: 7.40/80.24 ms; ilk örnek hariç 7.27 ms.
- Kabul → onay ortalama: 15.60 ms. Tam yakalama 547, ham kare değiştirme 5, eşzamanlı kodlama tepe 1.

Kullanıcı aynı koşunun Windows sonucunu bildirdi: Gelen 542, Gösterilen 542; decoder çağrısı ortalama 1,89 ms / maksimum 68,00 ms; decoder kuyruğu ortalama 0,09 ms; TLS onay yazımı ortalama 0,40 ms. Böylece bu kısa koşuda tüm gelen karelerin sunum sayacına geçtiği doğrulandı. Bu sayaç optik gösterim zamanı veya GPU motor kullanım ölçümü değildir.

Alıcı kuyruk ortalaması düşük; sürekli alıcı kuyruk birikimi lehine bulgu yok. Mac encoder ortalaması 8,12 ms ile paket sonrası onay çevrimi 7,40 ms birlikte yaklaşık 15,52 ms tutuyor; tek krediyle 16,67 ms kare bütçesine yakın. Jitter ve kaynak yakalama zamanlaması için pay dar. Windows decoder maksimumunun ilk kareye ait olup olmadığı bu özetle bilinmiyor. Mac onay çevriminden Windows ortalamalarını çıkarmak saf Wi-Fi RTT ölçümü sayılmaz.

Sabit 60 FPS kabulü değildir; önceki 508 koşusuyla fark kontrollü optimizasyon kazancı sayılamaz. Bir sonraki aday deney, kodlama ile onay beklemeyi sınırlı biçimde örtüştürmenin etkisini ölçmektir; mevcut sürüm hâlâ tek kredi kullanır. Böyle bir değişiklikte kodlanmış kare sırası, toplam bekleyen kare/bayt ve en eski onay süresi sınırları korunmalı; tıkanma/kopma/yanlış onay testleri yeniden geçmelidir. Kaynak tarafındaki 547 tam yakalama karesi de ayrı sınırdır; yalnızca aktarım penceresi değişikliğiyle sabit 60 garanti edilemez.


## 10 Kasım 2026: aynı metinle ayrıntılı tanılama

Önceki [üç aşamalı kaynak koşusunun](three-stage-resource-validation.md) Windows ekran görüntüsü 190/190 ve düşük decoder kuyruğunu doğruladı. 190/30 ≈ 6.3 FPS nedenini ayırmak için mevcut Mac sayaçlarına yalnızca açık tanılama modunda `sendProcessing` eklendi: `send` çağrısından `contentProcessed` callback’ine kadar yerel stack işleme süresi. Bu, verinin kablodan çıktığı, Windows’a ulaştığı veya gösterildiği an değildir. Sayaç sabit boyutlu toplam/tepe/ilk örnek tutar, yeni kare kuyruğu veya Task eklemez. Üretim GUI’de `collectTimings=false` korunur; ek saat okuması/toplama yapılmaz.

Aynı gerçek masaüstü içeriğiyle rapor almak için `--stream-paired --desktop-content --prepare-seconds=45` geliştirici seçeneği eklendi. Kendi sanal ekranı oluşturulur; kullanıcı/CUA yalnızca test penceresini taşıdıktan sonra kayıtlı alıcıya mevcut pinli mTLS ile bağlanılır. Hazırlık 0–120 saniye, aktarım mevcut 1–30 saniye sınırındadır. `--validate-video` veya `--static-pattern` ile masaüstü seçimi birleştirilemez; tanılama fingerprint kapsamı genişlemez. Varsayılan sentetik video kontrolleri korunur. Yeni parser bu sınırları ayrı testlerde doğrular. Uyku/kilit hazırlık ekranını kaldırırsa deney hata verir, kendiliğinden devam etmez. Görüntü dosyası alınmaz.

### Yöntem ve gerçek sonuç

10 Kasım, aynı M4 Air / 16 GiB / macOS 27.2, Xcode 27.2 / Swift 6.4.2 / macOS 14 hedefi. Kaynak sürüm `5f127dd` üzerine bu tanılama değişikliği, imzalı Release. Windows kullanıcı tarafından yeniden dinlemeye alındı; mevcut `192.168.1.4` cihaz kimliği korundu. [Aynı test belgesi](../scripts/fixtures/text-scroll.html) Safari’de ayrı pencereye alındı, 1920 × 1080 sanal ekrana taşındı ve Fill ile dolduruldu. Hazırlık 45 sn; 60 FPS üst sınırıyla aktarım 30 sn. Önceki GUI kaynak koşusundan farklı olarak ayrı CLI süreci ve ayrıntılı zamanlama açık; CPU/pil kıyaslaması yapılmadı.

| Mac ölçümü | Sonuç |
| --- | ---: |
| Kodlanan / Windows onayı | 1683 / 1683 |
| Aktif süre / onay hızı | 30.091 sn / 55.93 kare/sn |
| Tam kaynak kare / yakalama aralığı | 1703 / 30.075 sn ≈ 56.63 kare/sn |
| Encoder ortalama / maksimum | 8.747 / 38.611 ms |
| Paket hazırlama ortalama / maksimum | 0.081 / 0.376 ms |
| Yerel send-processing ortalama / maksimum | 0.272 / 1.888 ms |
| Gönderim → onay ortalama / ilk örnek hariç | 7.749 / 7.580 ms |
| Gönderim → onay ilk / maksimum | 292.663 / 292.663 ms |
| Ham kare kabulü → onay ortalama / ilk hariç | 16.582 / 16.395 ms |
| Kodlanmış H.264 / çerçeveli aktarım verisi | 13,216,782 / 13,271,150 bayt |

Kullanıcı aynı koşunun Windows sonucunu doğruladı: Gelen/Gösterilen 1683/1683; decoder ortalama 1.76 ms / maksimum 259.84 ms; decoder kuyruğu 0.08 ms; TLS onay yazımı 0.33 ms. Windows maksimumunun Mac’teki ilk onay örneğiyle aynı kare olduğu ayrı izlenmedi; olası başlangıç maliyetidir, eşleşmiş örnek diye sunulmaz. Önceki 190 karelik koşunun Windows süreleri bu koşuyla karıştırılmaz.

Mac sonucu `passed=true`, stderr boş, invalid 0, encoder en fazla 1 işlemde kare ve kapanışta 0; sanal ekran kaldırıldı. 785 network-gate reddi, 765 bekleyen ham kare tekrar gönderimi ve 20 ham kare değiştirmesi görüldü. Gate reddi her seferinde kaybolan/gönderilmiş video karesi demek değildir; tek en güncel ham kare kredi boşalınca tekrar denenir. 1703 complete kareye karşı 1683 kodlanan kare vardı. Ağdan gönderilen 1683 kare alıcı tarafından onaylandı. Test Safari penceresi kapatıldı, diğer kullanıcı sekmeleri korundu.

### Yorum / karar

Bu koşu kullanıcının şimdilik yeterli gördüğü 50–60 aralığındadır; sabit 60 veya her çalışma koşulunda aynı hız garantisi değildir. Yerel stack işleme ve paket hazırlama küçük kaldı; kodlama ile onay çevrimi birlikte tek kredinin zaman bütçesini tüketiyor. İlk örnek hariç kabul→onay yaklaşık 16.4 ms; 60 FPS’in 16.67 ms aralığına yakındır. Kaynak da yaklaşık 56.6 complete/sn üretmiştir. Bunlar iki cihaz saati farkı veya optik gecikme değildir; ACK süresinden decoder ortalamasını çıkarıp saf Wi-Fi RTT hesaplanmaz.

**Önceki 6.3 FPS durumu tekrar üretilmedi ve nedeni kanıtlanmadı.** Bu işte protokol, bitrate, encoder profili, kredi/kuyruk sayısı veya Windows kodu değiştirilmedi. Bu sonuç performans düzeltmesinin kazancı olarak gösterilmez. Ayrı süreç, tanılama açık/kapalı durumu, cihaz/ağ zamanlaması ve başlangıç koşulları farklı olabilir; bunlardan biri neden seçilmez. Şu an sabit 60 uğruna ek kuyruk/maliyet eklemek yerine bu bounded akış korunur. Yavaşlık yeniden görülürse aynı ayrıntılı rapor alınarak bu normal koşuyla karşılaştırılır; uzun kaynak/enerji kabulü ayrıca açık kalır.

### Doğrulama ve kaynak kararı

- Dört Swift testi: süre/seçenek sınırları, masaüstü modunun loopback tanılama trust kapsamını genişletememesi ve mevcut sabit boyutlu zamanlama toplamları geçti.
- Gerçek Mac encoder → yerel mTLS ayrıştırıcı sekiz senaryo geçti: 30/60, statik, gecikmeli/yanlış onay, tıkanma, kopma, yanlış hazır yanıtı; hepsinde ekran geri alındı. Bu harness Windows decoder değildir.
- Loopback gecikmeli onay kontrolü: yerel stack işleme ortalama 0.151 ms, onay çevrimi 81.631 ms. Normal loopback 0.182 / 0.498 ms. Bu kontrol yeni sayacın onay gecikmesini yerel stack süresine karıştırmadığını gösterir; gerçek ağ sonucu olarak sunulmaz.
- [Apple NWConnection.SendCompletion](https://developer.apple.com/documentation/network/nwconnection/sendcompletion) tam Markdown/DocC metni 10 Kasım 2026 UTC okundu; `contentProcessed` stack işleme callback’idir, alıcı teslim onayı değildir. API macOS 10.14+; mevcut macOS 14 hedefi/SDK değişmedi. Ölçüm adı ve yorum bu sözleşmeye göre seçildi, Release derlemesi/imza geçti.

Yeniden çalıştırma (hazır ve kayıtlı alıcı gerekir):

```sh
open -n -W build/MacBridge.app --stdout /tmp/macbridge-timing.jsonl --args --stream-paired --host=WINDOWS_IP --fps=60 --seconds=30 --desktop-content --prepare-seconds=45
```

`desktop-ready` satırı sonrası yalnızca kendi test penceresini sanal ekrana taşı. Hazırlık ve sonuç satırları ayrıdır; sonuç `video-result` satırından okunur. Ham yerel rapor `build/timing-desktop-2026-11-10/`, sekiz kontrol `build/video-check-09ajkooj/` altında ignored kaldı. Yeni ölçüm pikselleri veya kimlik anahtarlarını kaydetmez.
