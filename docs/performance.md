# Mac optimizasyonu ve ölçüm planı

Bu projenin temel kalite belgesidir. Hedef MacBook Air M4'te düşük ek enerji tüketimi, düşük CPU yükü ve sınırlı, kararlı bellektir. Kablolu ekranla aynı pil tüketimi veya sıfır gecikme taahhüt edilmez. Kısa CPU/RSS ön örnekleri ve gerçek kare sayıları alındı. 30 dakikalık karışık aktif/kilitli koşunun kaynak örnekleri de alındı; sürekli hareketli içerik, standart koşullu tekrar ve enerji kabulü henüz tamamlanmadı. Sonuçlar [medya](capture-validation.md) ve [kararlılık](stability-validation.md) kayıtlarında ayrıdır.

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
7. Üretim kullanımında istemci yokken ekran yakalama, encoder ve video aktarımı çalışmaz. Kullanıcının açıkça başlattığı süreli yerel tanılama deneyi bu kuralın geliştirme istisnasıdır. Bağlantı için sürekli tarama/polling ve sık zamanlayıcılar kullanılmaz.
8. Yerel önizleme sürekli açık tutulmaz. Tanılama istatistikleri gerekiyorsa düşük sıklıkta örneklenir ve kapatılabilir olur.
9. Kopmada işler iptal edilir; socket, stream, encoder, tampon ve sanal ekran kaynakları temizlenir. Gereksiz wake lock veya sistem uyumasını süresiz engelleme eklenmez.

Uygulama boşta beklerken timer, görüntü yakalama, encoder, ağ servisi veya otomatik tarama çalışmaz. Kullanıcının açıkça başlattığı 30 saniyelik yerel medya deneyi sırasında yakalama/encoder çalışır ve UI saniyede bir özetlenir. Yalnızca oluşturma/kaldırma geçişlerinde en fazla 60 denemeli durum kontrolü ve gerekirse CoreGraphics eşitlemesi vardır; denemeler arasında 50 ms asenkron beklenir. Sistem API çağrılarının kendi süresi eklenebileceği için bu değer kesin 3 saniyelik duvar saati garantisi değildir. Programatik 20 döngü testi kaynak temizliğinin ekran listesi tarafını sınar; bellek sızıntısı veya pil tasarrufu ölçümünün yerine geçmez.

## Kuyruk ve gecikme bütçesi

İlk deney için yakalama queueDepth değeri 3 ile başlatılır; yüzey kullanımına ve kare kaybına göre değerlendirilir. Apple'ın belgelenmiş üst sınırı aşılmaz. Capture havuzu, encoder'ın tuttuğu tamponlar ve uygulama kuyruğu ayrı ayrı sayılır; tek sayıyla toplam bellek gizlenmez. [Apple queueDepth](https://developer.apple.com/documentation/screencapturekit/scstreamconfiguration/queuedepth)

İleride encoder öncesi en fazla bir bekleyen güncel ham kare hedeflenir. Mevcut deneyde ayrı ham kare kuyruğu yoktur; encoder işlemindeki kare sayısı ikiyle sınırlandırılır ve kapasite doluysa yeni kare atlanır. Tüketici yetişmezse eski bekleyen ham kare atılır. Kodlanmış H.264 verisi bağımlı kareler içerdiğinden rastgele paket/kare atılmaz. Tıkanmada üretim azaltılır; gerekirse oturum yeniden eşitlenip anahtar kareyle başlatılır.

Gönderim kuyruğuna hem bayt hem bekleme süresi sınırı konur. İlk mühendislik önerisi 4 MiB ve 100 ms'dir; bunlar doğrulanmış ürün değerleri değildir. Sınırı aşan tek bir frame de sınırsız tahsise yol açamaz. Boyut limiti, bitrate ve anahtar kare boyutuyla birlikte ayarlanır. OS socket tamponları ve Windows decode kuyruğu da izlenir. TCP'ye teslim edilmiş veri geri alınamaz; baştan üretim ve yazma hızı denetlenir.

## İlk görüntü profili

| Özellik | Başlangıç kararı |
| --- | --- |
| Çözünürlük | 1920 × 1080 çıkış; 1× ölçekle ilk deney |
| Renk | SDR, H.264 |
| Akıcılık | Önce sabit 30 FPS ile ölçüm, ardından 60 FPS karşılaştırması |
| Ürün hedefi | Harekette 60 FPS'e kadar, durgun içerikte gereksiz işi azaltma |
| Pil tercihi | 30 FPS seçeneği; otomatik geçiş sonraki adım |
| Bitrate | Yerel deney için geçici 12 Mbit/s hedef; netlik/ağ ölçümüyle doğrulanmadı |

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


## Uygulamaya yük eklemeden CPU/RSS örnekleme

Uygulama PID'sini Activity Monitor'dan veya `pgrep -x MacBridge` ile öğren. Aşağıdaki 12345 örnek PID'dir. Aynı koşullarda boşta, yalnızca sanal ekran açıkken ve aktif 30/60 deneyleri sırasında ayrı kayıtlar al:

```sh
python3 scripts/measure-process.py --pid 12345 --seconds 30 --output build/metrics-idle.json
```

Süre 1–3600 saniye arasında seçilebilir. Varsayılan örnekleme aralığı yaklaşık 1 saniyedir. build altındaki ham kayıtlar Git'e girmez. Ortalama CPU iki örnek arasındaki süreç CPU zamanından hesaplanır; %100 bir CPU çekirdeğine karşılık gelir. RSS KiB olarak kaydedilir; physical footprint, toplam unified memory veya gerçek bellek sızıntısı ölçümü değildir. Kısa örnekleme tepe tahsislerini kaçırabilir.

Bu araç GPU, medya donanımı, VideoToolbox yardımcı süreçleri, WindowServer veya pil gücünü ölçmez. Toplam enerji için yukarıdaki Instruments/powermetrics karşılaştırması ayrıca gerekir. Gerçek ekran ve kısa kaynak örnekleri alındı; eş süre/ısınma/tekrar sağlanmadan bunlardan kararlı aktarım maliyeti veya pil bütçesi çıkarılmaz. Sayaçlar sadece donanım işlev testi ve kuyruk sınırını gösterir; hedef 60 FPS'in sürekli korunduğunu veya pil optimizasyonunun tamamlandığını kanıtlamaz.

--validate-capture modundaki Canvas yalnızca test kaynağı üretmek için 30/60 hedefiyle çizilir; bu çizim CPU/RSS örneğine dahildir. Normal uygulamada bu kaynak ve onun çizim zamanlaması yoktur. Uygulama boşta açıkken 18 saniyelik örnekte ps çözünürlüğünde %0 CPU ve kararlı ~100,6 MiB RSS görüldü; bu kısa örnek sıfır enerji veya sızıntısızlık garantisi değildir.


## 30 dakikalık yerel koşu

6 Kasım 2026: karışık aktif/kilitli kaynak koşusunda MacBridge RSS tepe 111.19 MiB, son 104.31 MiB; işlemde en fazla 2 kare ve kapanışta 0 kare görüldü. İlk 10 dakika hareketliydi; sonrasında Mac kilitli gözlendi ve kare üretimi kesintili oldu. Bu nedenle tüm koşunun CPU ortalamasından hareketli içerik bütçesi veya 30 dakika sürekli akıcılık sonucu çıkarılmaz. Süreç içi bildirim ile gerçek kilit davranışı arasındaki eksik de kayda alındı. Ayrıntılı CPU, WindowServer, ısınma sonrası RSS pencereleri ve sınırlamalar [kararlılık kaydındadır](stability-validation.md).


## Kullanım limiti gözetilerek kısa ön karşılaştırma

6 Kasım 2026 tarihinde kullanıcı uzun koşuyu erteledi. Boşta, yalnızca ekran, statik ve hareketli senaryolarında yaklaşık 15 saniyelik karşılaştırma pencereleri alındı. Bu süre yukarıdaki standart kabulün yerine geçmez. [Sonuçlar ve güç/WindowServer sınırları](performance-short-validation.md).


## Test kaynağındaki profil düzeltmesi

Hareketli fixture’ın sabit metni kare başına Canvas renderer’ından çıkarıldı. [Kısa önce/sonra kaydı](optimization-validation.md). Yeni test kaynağının CPU sonuçlarını eski fixture ile doğrudan ürün kazancı sayma.

## 0.1.4 video deneyindeki somut sınırlar

Aktarımda tek kredi vardır: Windows decoder girdisini onaylamadan yeni ham kare kodlanmaz. Kodlanmış kare atılmaz; ham kare atlama sayaçta görünür. SCK yüzey kuyruğu 3 olarak korundu; encoder’ın yerel iki işlem sınırına ek olarak streaming kredisi aynı anda bir kareyi geçirir. UI piksel taşımadan native GPU yüzeyini sunar. İlk karede 2 sn, devamında 250 ms onay deadline’ı kullanılır; bunlar henüz gerçek Windows/Wi-Fi performans kabulüyle seçilmiş nihai değerler değildir. 5 saniyelik yerel sentetik koşuda 142 onay, başarı/ret/kopma temizliğini gösterir; pil, sürekli 30 FPS ve uçtan uca gecikme ölçümü değildir. [Ayrıntılar](video-stream.md).

Kredi doluyken son statik güncellemenin kaybolmaması için tek en güncel ham yüzey tutulur; bu ek yüzey toplam bellek hesabına dahildir. Bekleyen eski ham yüzey yenisiyle değiştirilir. Kredi gelince yalnızca alan doluysa bir media işi planlanır; sağlıklı akışta her kare için ayrı Task/Dispatch işi eklenmez. İki uçta TCP_NODELAY, küçük decoder onaylarının Nagle beklemesine takılmasını önler.

0.1.5’te 60 FPS kullanıcı isteğiyle varsayılan profil oldu; düşük enerji/karşılaştırma için 30 korunur. Tek kredi ve mevcut byte/yüzey sınırları büyütülmedi. Gerçek Wi-Fi’da 60’a ulaşılıp ulaşılmadığı, metin netliği ve CPU/pil karşılaştırması henüz kabul edilmedi. [İlk testler ve koşul sınırları](fullscreen-60fps.md).

0.1.6 aşama sayaçları, 508 onaylı kısa koşu ve ölçüm sınırları: [Video zamanlaması](video-timing.md).

7 Kasım 2026 kısa 60 hedefli statik/hareketli ve gerçek Windows kaynak ölçümü: [Mac kaynak kaydı](mac-resource-validation.md). Statik içerik üreten CLI karşılaştırması eklendi; tablo üretim kodunda önce/sonra optimizasyon kazancı veya pil ömrü ölçümü değildir.

## Desen maliyetini ayıran yerel ölçüm

`--validate-capture --desktop-content` geliştirme seçeneği kendi sanal ekranımızda test Canvas’ı oluşturmadan yakalama/kodlamayı çalıştırır. TextEdit gibi ayrı uygulamayla kısa ilk kontrol ve ayrı profil kopyası yöntemi [kaynak kaydındadır](mac-resource-validation.md). Bu ölçüm modunun eklenmesi üretim CPU/RAM kazancı değildir.

10 Kasım 2026: [aynı metin/kaydırma içeriğinde üç aşamalı kısa karşılaştırma](three-stage-resource-validation.md) tamamlandı. Yerel örnek ~%9 CPU; gerçek Windows koşusu 190 onay / 30 saniye ile düşük iş miktarında kaldığından düşük CPU değeri aktarım optimizasyonu kazancı sayılmadı. Enerji kabulü açık.

10 Kasım devamı: [56.21 FPS gerçek aktarımda aktif CPU/RSS/footprint kontrolü](mac-resource-validation.md#10-kasım-devamı-56-fps-gerçek-aktarımda-kaynak-kontrolü): MacBridge ~%14.54 tek çekirdek CPU, örneklenen RSS tepe 105.55 MiB. Dış araç başlangıç/aktif pencereleri aynı süreçte işaretle doğruladı; watt/pil ve sistem toplamı kabulü değildir.

10 Kasım kısa [CPU/GPU/ANE güç ön kontrolü](energy-validation.md) tamamlandı. Bir geçerli 52.93 FPS koşusunda sistem raylarının ortalama farkı negatif çıktı; değişken başlangıç yükü ve kısa içerik pencereleri nedeniyle izole ek güç veya pil bütçesi çıkarılmadı. Kontrollü uzun/tekrarlı enerji kabulü açık kalır.


## 3 Aralık — tarayıcı WebRTC önizlemesi

WebRTC yolu mevcut ScreenCaptureKit/NV12 ve donanım VideoToolbox H.264'ünü kullanır; ikinci kodlama veya browser canvas piksel kopyası yoktur. Tek bekleyen kodlanmış kare + mevcut en güncel tek ham yüzey korunur. Browser compositor ACK'inde 5 saniyelik tolerans vardır; bu bir toplam oturum veya kuyruk büyütme ayarı değildir. Libdatachannel iki worker, 64 KiB SCTP gönderme/alma tamponu, 128 SCTP chunk ve 256 RTP NACK paketi ile yapılandırılmıştır. Peer kapanışında rtcCleanup çağrılır; kod image'i lazy yükleme sonrasında eşlenmiş kalır.

İlk aynı-Mac kısa koşuları kaynak kazancı kanıtı değildir. Son 20 saniyelik ara prototipte 456 encoded/455 ACK yaklaşık 22,8 onay/saniye verdi; 50–60 hedefinin altındadır. Bunun Windows tarayıcısı sonucu olduğu veya yeni 5 saniyelik ACK politikasının bütün kopmaları çözdüğü iddia edilmez. FPS için kredi penceresi büyütülmedi. Karşılaştırma yapılırken aynı çözünürlük/bitrate, hareketli ve sabit içerik, aynı güç/termal koşulları ve ayrı alıcı cihaz kullanılmalıdır. Baseline/Main profil farkı ve browser'ın render zamanlaması da kayda alınır. Bu turda karşılaştırmalı CPU/RAM/pil veya gerçek browser decoder GPU ölçümü yapılmadı; genel yöntem yukarıdaki gibidir.
