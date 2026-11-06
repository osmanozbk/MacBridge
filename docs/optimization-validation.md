# Profil tabanlı ilk optimizasyon — 6 Kasım 2026

3. adımın ilk küçük değişikliği. Kullanım limiti nedeniyle uzun koşu başlatılmadı. Değişiklik yalnızca geliştirici hareketli görüntü kaynağındadır; normal medya hattı değişmedi.

## Bulgu ve değişiklik

İmzalı Release uygulamanın gerçek yakalama deneyinde `sample` ile 8 saniye/1 ms çağrı yığını toplandı. DiagnosticPatternView Canvas callback'inde sabit başlığın GraphicsContext.draw → metin/yerelleştirme çözümlemesine girdiği görüldü. Callback altında 107, bunun metin çizimi altında 66 örnek vardı. Bunlar iç içe yığın örnekleri, CPU yüzdesi değildir; bekleyen thread örnekleri de bulunduğundan toplamdan CPU payı çıkarılmaz.

Sabit başlık TimelineView içindeki Canvas renderer'ından ayrı native SwiftUI Text overlay'ine taşındı. Hareketli çubuk ve zamanlaması korundu. Kare başına değişmeyen metin çözümleme kaldırıldı; cache, Task, paket veya üretim servisi eklenmedi. Profil, medya callback'lerine yeni karmaşıklık eklemeyi gerekçelendirmedi. Tahsis analizi yapılmadı.

## Kısa önce/sonra

Aynı M4/16 GiB/macOS 27.2, yeni süreçler, Release, Apple Development imzası, 1080p SDR NV12, hardware-required H.264, 30 FPS üst sınırı. Her deney 35 saniye; örnekleyici başlatıldıktan sonra 5 saniye bekleme ve yaklaşık 15 saniye CPU/RSS. CPU ölçümlerinde profiler bağlı değildi. İkisinde de Battery Power/%47 discharging; diğer işler/parlaklık sabitlenmedi, rastgele sıra veya tekrar yok.

| Ölçü | Önce | Sonra |
| --- | --- | --- |
| Uygulama CPU (%100 bir çekirdek) | %14,25 | %10,99 |
| Uygulama RSS tepe | 104,27 MiB | 101,28 MiB |
| Paylaşılan WindowServer CPU | %36,77 | %34,78 |
| 35 saniyede kodlanan | 1011 | 1010 |
| Atlanan / hatalı | 0 / 0 | 0 / 0 |
| İşlemde en fazla / kapanışta | 2 / 0 | 2 / 0 |
| En yüksek termal durum | nominal | nominal |

Yaklaşık 3,26 yüzde puan, göreli %23 CPU düşüşü kısa bir ön bulgudur. **Test animasyonu dahil süreçte görülmüştür; gerçek kullanıcı masaüstünü aktarmada aynı kazanç gösterilmedi.** Yeni test kaynağıyla sonuçlar eski kaynakla doğrudan üretim performans karşılaştırması sayılmaz. RSS farkından kalıcı bellek tasarrufu çıkarılmaz. WindowServer paylaşılandır; farkı yalnızca yamaya bağlanmaz. GPU/medya motoru, enerji ve pil ölçülmedi.

## Doğrulama ve kaynak

Release derleme ve codesign --verify --strict geçti. İki gerçek yakalama koşusu da süresini tamamladı, passed=true, sistem kesintisi yok ve ekran kümesi geri döndü. Başlık piksel yerleşimi görsel olarak karşılaştırılmadı; yalnızca geliştirici fixture'ı değişti. Normal kontrol penceresi değişmedi. UI'ı taklit eden yeni test eklenmedi.

6 Kasım 2026'da [Apple Canvas](https://developer.apple.com/documentation/swiftui/canvas) Markdown/DocC metni okundu: Canvas immediate-mode çizim sağlar. Metni ayrı native View yapmak yerel profil bulgusuna dayalı karardır; Apple bir yüzde kazanç vaat etmez. Canvas macOS 12+, projenin macOS 14 alt sınırı değişmedi. Xcode 27.2/Swift 6.4.2 korundu; stable/beta yayın kanalı ayrıca doğrulanmadı.

İlk sandbox xctrace sorgusu cache izninden başarısız oldu; yetkili şablon sorgusu başarılıydı. Asıl profil sample ile alındı; Instruments Time Profiler/Allocations çalıştırılmış sayılmaz. Ham kayıtlar yerel çalışma klasöründe kaldı, Git'e eklenmedi.

Tahsis kaynakları, sabit 30/60 FPS, gerçek metin netliği, uzun bellek ve enerji bütçeleri açık kalır. Statik içerikte iş azalması önceki kısa ölçümde görüldü; üretim kabulü tamamlanmış sayılmaz.
