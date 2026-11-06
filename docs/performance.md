# Mac optimizasyonu ve ölçüm planı

Bu projenin temel kalite belgesidir. Hedef MacBook Air M4'te düşük ek enerji tüketimi, düşük CPU yükü ve sınırlı, kararlı bellektir. Kablolu ekranla aynı pil tüketimi veya sıfır gecikme taahhüt edilmez. Henüz performans ölçümü yapılmadı.

## Önce ölçülebilir davranış

Uygulamanın CPU yüzdesi tek başına yeterli değildir. Sanal masaüstü WindowServer yükünü, uygulamaların çizim maliyetini, GPU/medya donanımını ve Wi-Fi kullanımını artırabilir. Uygulama ve sistem etkisi birlikte raporlanır.

İki karşılaştırma yapılır: uygulama kapalı normal kullanım ile tam aktarım arasındaki toplam fark; ardından yalnızca sanal ekran ile yakalama/kodlama/aktarım aşamaları arasındaki fark. Farklı masaüstü yerleşimlerinin birebir aynı iş yükü olmadığı rapora yazılır.

## Uygulama kuralları

1. VideoToolbox donanım encoder seçimi doğrulanır. Yazılım encoder'a sessiz geçiş yapılmaz; desteklenmeyen yapılandırmada kullanıcıya hata gösterilir.
2. ScreenCaptureKit tamponları mümkün olduğunca doğrudan encoder'a verilir. Kare başına PNG/JPEG, NSImage, CGImage veya büyük Data dönüşümleri yapılmaz. Tamamen sıfır kopya garanti edilmez; gerekli dönüşümler ölçülür.
3. CVPixelBuffer/IOSurface yaşam süresi açıkça yönetilir. Encoder tamamlanmadan tampon geri kullanılmaz, iş bitince tutulmaz. Havuz ve çözünürlük sabitken gereksiz tahsis yapılmaz.
4. Ham görüntü için NV12 gibi encoder'ın kabul ettiği biçim değerlendirilir. Renk/ölçek dönüşümü zincirleri biriktirilmez. Son karar destek ve netlik deneyine bağlıdır.
5. UI ana thread'i yalnızca arayüz ve hafif durum güncellemelerini işler. Her karede UI gözlemi, Task üretimi veya log yazımı yapılmaz.
6. Statik masaüstünde yeni görüntü üretimi yoksa gereksiz kodlama/gönderim azaltılır. İmleç, yeni alıcı, yeniden bağlantı ve gerekli anahtar kareler ayrıca ele alınır; yalnızca piksel değişmedi diye görünür güncelleme kaybedilmez.
7. İstemci yokken ekran yakalama, encoder ve video aktarımı çalışmaz. Bağlantı için sürekli tarama/polling ve sık zamanlayıcılar kullanılmaz.
8. Yerel önizleme sürekli açık tutulmaz. Tanılama istatistikleri gerekiyorsa düşük sıklıkta örneklenir ve kapatılabilir olur.
9. Kopmada işler iptal edilir; socket, stream, encoder, tampon ve sanal ekran kaynakları temizlenir. Gereksiz wake lock veya sistem uyumasını süresiz engelleme eklenmez.

Mevcut sanal ekran sürümünde sürekli timer, görüntü yakalama, encoder, ağ servisi veya otomatik tarama yoktur. Yalnızca oluşturma/kaldırma geçişlerinde en fazla 60 denemeli durum kontrolü ve gerekirse CoreGraphics eşitlemesi vardır; denemeler arasında 50 ms asenkron beklenir. Sistem API çağrılarının kendi süresi eklenebileceği için bu değer kesin 3 saniyelik duvar saati garantisi değildir. Programatik 20 döngü testi kaynak temizliğinin ekran listesi tarafını sınar; bellek sızıntısı veya pil tasarrufu ölçümünün yerine geçmez.

## Kuyruk ve gecikme bütçesi

İlk deney için yakalama queueDepth değeri 3 ile başlatılır; yüzey kullanımına ve kare kaybına göre değerlendirilir. Apple'ın belgelenmiş üst sınırı aşılmaz. Capture havuzu, encoder'ın tuttuğu tamponlar ve uygulama kuyruğu ayrı ayrı sayılır; tek sayıyla toplam bellek gizlenmez. [Apple queueDepth](https://developer.apple.com/documentation/screencapturekit/scstreamconfiguration/queuedepth)

Encoder öncesi en fazla bir bekleyen güncel ham kare hedeflenir. Tüketici yetişmezse eski bekleyen ham kare atılır. Kodlanmış H.264 verisi bağımlı kareler içerdiğinden rastgele paket/kare atılmaz. Tıkanmada üretim azaltılır; gerekirse oturum yeniden eşitlenip anahtar kareyle başlatılır.

Gönderim kuyruğuna hem bayt hem bekleme süresi sınırı konur. İlk mühendislik önerisi 4 MiB ve 100 ms'dir; bunlar doğrulanmış ürün değerleri değildir. Sınırı aşan tek bir frame de sınırsız tahsise yol açamaz. Boyut limiti, bitrate ve anahtar kare boyutuyla birlikte ayarlanır. OS socket tamponları ve Windows decode kuyruğu da izlenir. TCP'ye teslim edilmiş veri geri alınamaz; baştan üretim ve yazma hızı denetlenir.

## İlk görüntü profili

| Özellik | Başlangıç kararı |
| --- | --- |
| Çözünürlük | 1920 × 1080 çıkış; 1× ölçekle ilk deney |
| Renk | SDR, H.264 |
| Akıcılık | Önce sabit 30 FPS ile ölçüm, ardından 60 FPS karşılaştırması |
| Ürün hedefi | Harekette 60 FPS'e kadar, durgun içerikte gereksiz işi azaltma |
| Pil tercihi | 30 FPS seçeneği; otomatik geçiş sonraki adım |
| Bitrate | Netlik/ağ ölçümünden sonra belirlenecek; şimdilik sonuç yok |

Uyarlanabilir çalışma ilk iskelette mevcut değildir. Başta sabit profil, sonra tek değişkenli karşılaştırma kullanılır. Sürekli çözünürlük veya encoder oturumu değiştirerek ek maliyet yaratılmaz. 4K, HDR, HEVC ve yüksek Retina ölçekleri ilk hedef değildir.

## Ölçüm yöntemi

- Release derleme kullan; debugger ve Instruments etkisini enerji deneylerinden ayır.
- OS/build, donanım/RAM, Windows GPU/decoder, monitör, çözünürlük/ölçek/FPS/bitrate, ağ bandı/sinyali ve sürüm kimliğini kaydet.
- Ekran parlaklığı, Low Power Mode, açık uygulamalar, oda sıcaklığı ve güç kaynağını sabit tut. Güncelleme/indexleme gibi arka plan işlerini not et.
- İki dakika ısınma sonrası senaryo başına en az 10 dakika ölç. İlk karşılaştırmayı üç kez tekrarla; ortanca ve aralığı raporla. Bu, her küçük değişiklikte tüm deneyleri tekrarlama zorunluluğu değildir.
- Pil karşılaştırmasında daha uzun, örneğin 30–60 dakikalık eş koşullar kullan. Kısa sürede pil yüzdesi değişimini kesin watt ölçümü sayma. Activity Monitor Energy Impact değerini watt olarak yorumlama.
- CPU ortalaması ve yüksek yüzdelik değerleri, bellek footprint/tepe/trend, encoder süresi, kare kaybı, kuyruğun yaşı, ağ trafiği ve termal durumu izle.
- Instruments Time Profiler, Allocations ve desteklenen enerji araçlarını kullan. Gerekirse sistemin powermetrics aracıyla ayrı oturumda ölç; araç etkisini belirt.
- Mac→Windows saatleri eşitlenmeden zaman damgalarının farkına uçtan uca gecikme deme. İlk deneyde iki ekranı birlikte gören yüksek kare hızlı kamera veya doğrulanmış saat eşleme yöntemi kullan.

## Senaryolar ve kabul koşulları

| Senaryo | Kabul edilecek davranış |
| --- | --- |
| Açık, bağlantısız | Yakalama/encoder/video trafiği yok; uygulama kaynaklı sürekli polling yok |
| Sabit terminal/doküman | Hareketli içeriğe göre kodlanan kare ve trafik belirgin azalır; görüntü korunur |
| Yazı yazma/kaydırma | Okunaklı metin, ölçülmüş gecikme; sürekli kuyruk birikimi yok |
| Video/animasyon | FPS, tüketim ve termal davranış kayıtlı; düşüşler görünür |
| Yavaş veya kesilen ağ | Bellek sınırlı; eski görüntü saniyeler boyunca birikmez |
| 30 dakika kullanım | Isınma sonrası bellekte sürekli yükseliş yok; belirlenen kuyruk sınırları korunur |
| 20 bağlantı/kopma döngüsü | Kaynak/ekran sızıntısı ve döngü başına artan bellek yok |
| Uyku/uyanma/çıkış | Yakalama ve ağ durumu tutarlı; güvenli kaynak temizliği |

CPU, toplam MiB ve pil farkı için sayısal ürün bütçeleri ilk gerçek prototipten sonra belirlenecek. Bu değerleri ölçmeden garanti etmiyoruz. Ölçümde artış varsa mimariyi büyütmeden önce izden sıcak nokta bulunur.

## Sonuç kaydı

Her önemli deney için docs altında tarihli kısa bir Markdown kaydı yeterlidir. Yeni raporlama servisi kurulmaz.

```text
Tarih / commit / derleme:
Mac / OS / RAM / Windows GPU ve sürücü:
Ağ / güç / parlaklık / Low Power Mode:
Senaryo / süre / tekrar:
Çözünürlük / ölçek / FPS / codec / bitrate:
Encoder ve decoder donanım doğrulaması:
CPU (uygulama + WindowServer) / bellek başlangıç-tepe-son:
Enerji yöntemi ve sonuç / termal durum:
Gecikme yöntemi ve p50-p95 / kare kaybı / maksimum kuyruk:
Önceki sürüm farkı / karar / sınırlamalar:
```
