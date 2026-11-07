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
