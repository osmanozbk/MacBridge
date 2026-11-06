# Kısa performans ön ölçümü — 6 Kasım 2026

Kullanıcı, süre ve ChatGPT kullanım limiti nedeniyle yaklaşık bir saatlik koşu yerine kısa ön ölçüm istedi. Bu kayıt [2. adımı](next-steps.md) başlatır; uzun süreli/tekrarlı performans ve pil kabulünü tamamlamaz. Kaynak kodu değiştirilmedi; imzalı Release sürüm `89df12c` ölçüldü.

## Yöntem

MacBook Air M4, 16 GiB RAM, macOS 27.2. Native kontrol uygulaması ve geliştirici hareketli test modu kullanıldı. 1920 × 1080, 1×, SDR/NV12, donanım zorunlu H.264, 30 FPS üst sınırı, queueDepth 3 ve en fazla 2 encoder karesi. Görüntü kaydedilmedi veya gönderilmedi.

Her senaryoda örnekleyici 5 saniye bekledi; sonra yaklaşık saniyede bir tek `ps` çağrısıyla MacBridge ve WindowServer CPU zamanı/RSS alındı. Karşılaştırma pencereleri yaklaşık 15 saniyedir. Boşta koşu 30 saniye toplandı, tablo için ilk yaklaşık 15 saniyesi alındı. Bu 5 saniye, ürün ölçüm planındaki 2 dakikalık ısınmanın yerine geçmez. Tek tekrar, kısa örnekleme; p95/uzun bellek trendi/pil sonucu çıkarılmaz.

CPU %100 bir çekirdektir. `ps` CPU zamanı çözünürlüğünde %0, sıfır enerji anlamına gelmez. RSS physical footprint veya toplam unified memory değildir. Paylaşılan WindowServer diğer açık uygulamaları, kullanıcı etkileşimini ve bu sohbetin arayüzünü de içerir; buradaki toplam/delta değerleri uygulamanın tek başına maliyeti sayılmaz. GPU, medya motoru ve yardımcı süreçlerin toplam enerjisi ölçülmedi.

Boşta/sanal ekran/statik senaryoları önceki deneyleri çalıştırmış aynı açık süreçte, hareketli senaryo yeni tanılama sürecinde ölçüldü. RSS farkları yakalamanın belleği azalttığı veya artırdığı şeklinde nedensel yorumlanamaz; temiz başlangıçlı eş koşullu tekrarlar gerekir. Statik kaynak sanal masaüstüdür; hareketli kaynak uygulamanın kendi Canvas animasyonudur, çizim maliyeti uygulama CPU değerine dahildir. Normal kontrol penceresi ana ekrandadır; görüntü/sayaç değişimi WindowServer örneğine katkı verebilir.

## Sonuç

| Senaryo | CPU/RSS penceresi | Uygulama CPU (tek çekirdek) | Uygulama RSS başlangıç / tepe / son (MiB) | Paylaşılan WindowServer CPU |
| --- | --- | --- | --- | --- |
| Uygulama boşta, ekran kapalı | 15.20 sn | %0.00 | 116.78 / 116.78 / 116.73 | %41.05 |
| Yalnızca sanal ekran açık | 15.01 sn | %0.00 | 117.02 / 117.05 / 117.05 | %44.90 |
| Statik masaüstü yakalama, 30 FPS üst sınırı | 15.01 sn | %1.60 | 119.48 / 119.48 / 119.47 | %39.17 |
| Hareketli test kaynağı, 30 FPS üst sınırı | 15.01 sn | %14.52 | 103.89 / 103.98 / 103.98 | %36.97 |

Bu kısa örnekte boşta ve yalnızca sanal ekran durumlarında uygulama CPU zamanı ps çözünürlüğünde ilerlemedi. Statik yakalamadaki yaklaşık %1,6 ile hareketli testteki yaklaşık %14,5 arasında belirgin fark görüldü. Statik senaryoda işin azalması olumlu bir ön bulgu; farklı kaynak çizimi ve kısa süre nedeniyle tam pipeline kazancı veya nihai tüketim bütçesi değildir. Önceki hareketli örneklerle benzer büyüklük elde edildi.

WindowServer değeri statik örnekte hareketliden yüksek çıkabildi; kontrol edilmemiş arka plan işlerinin etkisi nedeniyle bu sıralama ürün sonucu olarak kullanılmaz. Uygulama kapalı ayrı sistem tabanı alınmadı. Böyle bir taban olmadan toplam sistem ek yükü hesaplanmaz.

## Güç ve enerji sınırı

İlk durum sorgusu AC Power, %48 discharging; ölçüm örneklerinin başlangıç/son sorguları Battery Power, %48 discharging gösterdi. Ön hazırlık ile örnekleme arasında güç koşulu değişti. Parlaklık ve diğer işler sabitlenmedi. Pil yüzdesinden watt, saat veya uygulamaya özgü pil kaybı hesaplanmadı.

Kurulu Apple `powermetrics(1)` man sayfası okundu: SoC güç değerleri tahmindir ve cihazlar arası karşılaştırmaya uygun değildir. `sudo -n powermetrics --samplers cpu_power,gpu_power -i 1000 -n 1` salt okunur denemesi parola gerektiği için ölçüm üretemedi; root enerji erişimi varmış gibi raporlanmadı. Kullanıcı parolası istenmedi veya alınmadı.

## Kalan kabul

- Temiz süreç başlangıçları, 2 dakika ısınma, en az 10 dakika örnek ve üç tekrar.
- Uygulama kapalı sistem tabanı ve yalnızca sanal ekranın toplam etkisi.
- Kesintisiz uzun hareketli koşu; kilit/uyku veya erken duruşta koşu geçersiz olmalı.
- Sabit güç/parlaklık/arka plan koşullarında ayrı enerji ve pil karşılaştırması.
- Footprint ve tahsis kaynağı için ayrı Instruments ölçümü.

Ham sayısal kayıtlar yerel çalışma klasöründe kaldı; repo yalnızca bu ölçüm özetini içerir. Uygulamada yeni zamanlayıcı, bağımlılık veya üretim optimizasyonu eklenmedi.

Hareketli tanılama koşusu 45 saniyeyi tamamladı: 1294 kodlanan, 0 atlanan/hatalı kare, 28 complete olmayan bildirim, en fazla 2 işlemde ve kapanışta 0. Sistem kesintisi gözlenmedi, termal durum nominal, ekran kümesi geri döndü. Kodlama ortalaması yaklaşık 28,76 kare/sn; CPU/RSS tablosu bunun içindeki yaklaşık 15 saniyelik pencereyi kapsar. Bu 45 saniye uzun koşu kabulü değildir.
