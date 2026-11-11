# Yerel yakalama metadata optimizasyonu — 11 Kasım 2026

## Sonuç

Windows olmadan, imzalı Release uygulamada yerel ScreenCaptureKit → donanım VideoToolbox H.264 yolu profillendi. Kare durumunu okumak için yapılan bütün metadata dizisi/sözlüğü Swift dönüşümü kaldırıldı; aynı CoreMedia koleksiyonundan Foundation üzerinden yalnızca `status` okunur. Piksel kopyası, encoder profili, kuyruk, FPS veya ağ/ACK sınırı değiştirilmedi; bağımlılık ve kare başına görev eklenmedi.

Bu küçük bir sıcak yol sadeleştirmesidir. **Toplam CPU, kalıcı RAM veya pil kazancı doğrulanmadı.** Kısa CPU koşuları tutarlı değil, kare sayıları farklıdır; olumlu tek koşu seçilerek yüzde kazanç verilmez. Gerçek Windows aktarımı veya metin netliği kabulü yapılmadı.

## Profil bulgusu

M4 Air / 16 GiB / macOS 27.2, Xcode 27.2 / Swift 6.4.2, macOS 14 minimum hedef. 1080p/60 üst sınırı, SDR NV12, hardware-required H.264 ve hareketli sentetik çubuk; çizim maliyeti de uygulama CPU'suna dahildir. Ölçüm sırasında AC bağlı / %80 not charging gözlendi; güç/parlaklık/diğer işler deney boyunca kontrollü sabitlenmedi. Enerji/pil ölçümü değildir.

Normal paketin imzası/entitlement'ı değiştirilmeden ayrı `MacBridge-Profile.app` hazırlandı; sadece bu yerel kopyada `get-task-allow` kullanıldı. 75 saniyelik koşularda önce 12 sn Time Profiler, sonra ayrı 10 sn Allocations kaydı alındı. Profiler bağlı koşular CPU/RSS karşılaştırma tablosuna katılmaz.

| Time Profiler, 12 sn kayıt | Önce | Sonra |
| --- | ---: | ---: |
| Bütün örneklerin ağırlığı | 2142 ms | 2423 ms |
| CaptureOutput.process içeren yığınlar | 56 ms | 44 ms |
| Bu yığınlarda bütün koleksiyonun conditional bridge dönüşümü | 24 ms | örneklenmedi |

Yığın ağırlıkları iç içedir; satırlar toplanmaz. Kısa örneklemden bütün uygulamada yüzde iyileşme çıkarılmaz; “örneklenmedi” bütün koşullarda sıfır CPU garantisi değildir. `swift_dynamicCast` yakalama yığınında 25→4 ms örneklendi. Yeni yolun başka Foundation çağrıları olabilir; iddia kaldırılan toplu koleksiyon dönüşümüyle sınırlıdır.

Allocations'ta `Call Trees → Created & Destroyed → Involves Symbol: CaptureOutput.process` filtresiyle önce 1023.88 KB / 8782 geçici tahsis, sonra 1.14 MB / 8065 tahsis görüldü (UI birimleri aynen kaydedildi). Sonraki kayıtta encoder altında pthread/VT tahsisleri arttı; **toplam geçici bayt azaldı iddiası yoktur**. Eski kaydın en ağır yığınında callback 1023.88 KB iken HardwareEncoder dalı 576.62 KB idi; güncel kayıtta callback/encoder yuvarlanmış değerleri ikisi de 1.14 MB gösterdi. Bu sonuç, CPU izindeki toplu metadata dönüşümü dalının kalkmasıyla birlikte değerlendirilir; kesin kare başına tahsis yüzdesi değildir.

İlk “sonra” Allocations kaydı hedef süreç kapanışına denk geldi ve karşılaştırmadan çıkarıldı. Yalnız tahsis için yeni 40 sn koşuda tam 10 sn kayıt tekrarlandı; log `Reached specified time limit` ile tamamlandı. Bu koşu 2089 kodlanan, kapanışta 0 işlemde ve ekran geri alımıyla geçti.

## Profiler olmadan kısa CPU/RSS koşuları

Hepsi yeni süreç, 45 sn yerel koşu, 60 üst sınırı. İlk keşif ölçümünde yaklaşık ilk 10 sn sonrasında 20 sn örnek alındı. Ardışık yeni/eski/yeni tekrarlarında ilk capture-progress kaydından 5 sn sonra aynı 20 sn örnekleyici çalıştı. Derleyici/xctrace bu CPU pencerelerinde çalıştırılmadı; Instruments açık bir önceki kaydı gösteriyordu. Sıralama ve diğer işler tam kontrollü/rastgele değildir.

| Koşu | CPU ort (%100=bir çekirdek) | RSS örnek tepe MiB | 45 sn kodlanan | Atlanan |
| --- | ---: | ---: | ---: | ---: |
| Eski, ilk keşif | 20.238 | 106.08 | 2552 | 2 |
| Yeni 1 | 18.491 | 104.17 | 2388 | 1 |
| Eski 2 | 14.842 | 102.34 | 2436 | 2 |
| Yeni 2 | 14.940 | 100.34 | 1785 | 0 |

Dört koşu da süresini tamamladı, `passed=true`, `restoredDisplays=true`, kapanışta `inFlight=0`. Kare sayıları aynı olmadığından bu tablo eş iş miktarıyla performans kabulü sayılmaz. Son yeni koşuda SCK complete-frame sayısı daha azdı (1785 complete / 2201 received, 416 ignored); bu değişiklikle FPS iyileşmesi iddia edilmez ve düşük hareket kadansı açık kalır. RSS physical footprint değildir; yeni/sızıntısız bellek bütçesi veya sistem toplamı maliyeti çıkarılmaz.

## İşlev doğrulaması

- Donanım encoder testleri 30/60 profil, geçersiz boyut/zaman, tekrarlı shutdown, senkron pause ve Annex B sınırlarını kontrol eder.
- Yeni gerçek CMSampleBuffer metadata testi: eksik/yanlış tür `status` kodlanmaz; bilinmeyen sayısal durum ve idle atlanır; complete kodlanır; blank kabul kapısını kapatır ve sonraki örnek işlenmez. Kapanışta encoder kuyruğu boştur. Beş hardware testi geçti.
- Normal Mac test paketi geçti (36 kayıtlı test; opt-in donanım/ekran testleri bu pakette devre dışı, beş hardware testi ayrıca açıkça çalıştırıldı). Sekiz yerel medya/hata senaryosu beklenen sonuçları verdi: 60/30 FPS, sabit içerik, geciken ACK, yanlış ACK, ACK gelmemesi, kopma ve yanlış hazır yanıtı; her koşuda ekranlar geri döndü. Sonuç klasörü `build/video-check-kb5romit`. Yerel .NET alıcı gerçek Windows GPU/decoder değildir.
- Ayrı profil ve eski normal baseline kopyaları kaldırıldı. Normal uygulamada `get-task-allow=false` ve `codesign --verify --deep --strict` doğrulandı. Instruments da kapatıldı; test yakalaması/encoder açık bırakılmadı. Raw .trace/XML/JSON git dışında build altında kalır; süreç ortamı içerebilen ham kayıtlar paylaşılmaz.

## API kararları ve kaynaklar

11 Kasım 2026 UTC'de resmi belgeler okundu. [CoreMedia sample attachments](https://developer.apple.com/documentation/coremedia/cmsamplebuffergetsampleattachmentsarray(_:createifnecessary:)) immutable CFArray içinde mutable attachment dictionary'leri döndürür; callback içinde kısa süreli okunur, ayrıca saklanmaz. [SCStreamFrameInfo](https://developer.apple.com/documentation/screencapturekit/scstreamframeinfo) metadata anahtarlarını tanımlar; `status.rawValue` ile mevcut Foundation anahtarı okunur. [Apple toll-free bridging tablosu](https://developer.apple.com/library/archive/documentation/General/Conceptual/CocoaEncyclopedia/Toll-FreeBridgin/Toll-FreeBridgin.html) CFArray/NSArray ve CFDictionary/NSDictionary eşleşmesini belgeler (arşiv kaynak, modern API sözleşmesi yerine geçmez). Minimum hedef ve SDK değiştirilmedi.

Yerel ham kanıtlar: `build/local-capture-cpu-20261111.trace`, `build/local-capture-cpu-after-20261111.trace`, ilgili `*-profile.xml`, `build/local-capture-allocations-20261111.trace`, `build/local-capture-allocations-after-repeat-20261111.trace`, `build/local-metadata-{after1,before2,after2}*`, `build/local-profile-*`. Sonraki aşama aynı gerçek içerikle kontrollü tekrar, fiziksel footprint ve Windows erişimi olduğunda ağ/gerçek alıcı kontrolüdür.
