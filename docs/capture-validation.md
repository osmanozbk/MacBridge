# Yerel yakalama ve kodlama doğrulaması — 6 Kasım 2026

## Sonuç

Gerçek sanal ekran → ScreenCaptureKit → donanımı zorunlu kılan VideoToolbox H.264 yolu çalıştı. İki hareketli kaynak testi 30 saniyede otomatik tamamlandı; ikisinde de hata yoktu, encoder kapanışında işlemdeki kare sayısı 0 oldu ve başlangıç ekran kümesi geri geldi. Windows/ağ aktarımı henüz yoktur. Görüntü/bitstream dosyaya yazılmadı veya gönderilmedi.

Ortam: Apple M4, 16 GiB RAM, arm64 macOS 27.2 (26B123), Xcode 27.2 / Swift 6.4.2, Release; 1920 × 1080, 1×, SDR/Rec.709, NV12 video-range, queueDepth 3, encoder sınırı 2. Bitrate hedefi geçici 12 Mbit/s. Hareketli kaynak aynı uygulamanın sanal ekrandaki Canvas penceresidir; TimelineView çizim hızı ayrıca sabit FPS garantisi vermez.

| Profil üst sınırı | Süre | Gelen bildirim | Kodlanan kare | Kapasite/encoder nedeniyle atlanan | İşlemdeki tepe | Son ekran kümesi |
| --- | --- | --- | --- | --- | --- | --- |
| 30 FPS | 30 sn | 881 | 873 | 0 | 2 | Başlangıca döndü |
| 60 FPS | 30 sn | 1706 | 1654 | 1 | 2 | Başlangıca döndü |

Kodlanan/süre oranı sırasıyla yaklaşık 29,1 ve 55,1 kare/sn. Özellikle 60 hedefinde sabit 60 elde edildiği söylenmez. Gelen ile kodlanan farkı tamamen düşen kare değildir: complete dışı idle/başlangıç vb. bildirimler de bu sayıya dahildir. İlk profilde 8, ikinci profilde 51 bildirim bu nedenle kodlamaya alınmadı. İki profilde de geçersiz kare veya VideoToolbox hata kodu yoktu.

Submit→output callback ortalaması 30 profilde 9,27 ms, 60 profilde 8,88 ms; tekil üst değerler 59,19 ve 60,42 ms. Bu süre buffer tesliminden callback'e kadardır; capture başlangıcı, input, ağ veya Windows gösterimi içermez. Uçtan uca gecikme diye yorumlanmaz. Tek kısa koşu olduğundan yüzdelik/kararlı performans sonucu verilmez.

## Durgun içerik ve görünür sonuç

Kullanıcının önceki sürümden paylaştığı ekran görüntüsünde 297 kodlanan, 1 atlanan kare görüldü. Bu kullanıcı gözlemidir; o koşulda kontrollü kaynak veya süreç ölçümü yoktur.

Son sürümün normal kontrol penceresinden yapılan 30 saniyelik durgun masaüstü deneyinde 874 bildirim, 48 kodlanan ve 1 atlanan kare görüldü; hata yoktu. Bu, complete olmayan/değişmeyen içerik bildirimlerinin gereksiz kodlamaya dönüşmediğini gösterir; belli bir pil tasarrufu yüzdesini kanıtlamaz.

İlk menü sürümünde sonuç satırı yalnızca submittedFrames > 0 olduğunda gösteriliyordu. Yeni sonuç özeti test bitince pencerenin üstünde kalır; sıfır kare ve hata da görünür. Kontrol penceresi, tamamlanmış sonuç, ekran ayarları, kaldırma, normal Cmd+Q ve yeniden açılış erişilebilirlik ağacı ve ekran görüntüsüyle incelendi. Açık/koyu görünüm ve kapsamlı VoiceOver testi henüz yapılmadı.

## Kısa CPU/RSS ön örnekleri

Bu değerler kabul benchmark'ı değildir: ısınma, uzun süre, üç tekrar veya eş süre koşulları sağlanmadı. Aktif profiller kendi hareketli kaynak çizimini ve kontrol penceresini de içerir. Yalnızca uygulama süreci ölçüldü; WindowServer, medya yardımcı süreçleri, GPU ve pil gücü dahil değildir. RSS fiziksel footprint değildir.

| Koşul | Kullanılabilir örnek aralığı | CPU ortalaması (%100 = bir çekirdek) | Başlangıç / son RSS | Örneklenmiş RSS tepe |
| --- | --- | --- | --- | --- |
| Açık pencere, sanal ekran/deney kapalı | 18,015 sn | 0,000% (ps çözünürlüğünde) | 102992 / 102992 KiB | 102992 KiB (~100,6 MiB) |
| 30 hedefli hareketli test | 21,250 sn | 15,012% | 112656 / 112704 KiB | 112720 KiB (~110,1 MiB) |
| 60 hedefli hareketli test | 7,080 sn | 24,295% | 112640 / 112864 KiB | 113024 KiB (~110,4 MiB) |

Aktif testler kendiliğinden kapanınca sampler process_unavailable ile durdu; tablodaki kullanılabilir son örnek aralıkları bunlardır. Eş süre olmadıkları için 30→60 enerji/CPU oranı çıkarılmaz. Kısa aralıktaki kararlı RSS sızıntısızlık ispatı değildir. Boşta 0,000% ölçümü de fiziksel olarak sıfır işlem/güç tüketimi garantisi değildir.

## Donanım ve bellek sahipliği

Donanım zorunlu oluşturma anahtarı açıktır; donanım mümkün değilse Apple sözleşmesine göre oturum oluşturma başarısız olmalıdır. Yazılım fallback yoktur. Bu makinenin düşük gecikmeli encoder'ı isteğe bağlı UsingHardwareAcceleratedVideoEncoder özelliğine -12900 (desteklenmiyor) döndürdü. Bu nedenle ek Boolean rapor alınamadı; donanım dayanağı explicit require anahtarıyla başarılı oluşturma ve gerçek kodlamadır. Özellik desteklenip false dönerse veya başka hata olursa oturum reddedilir.

En fazla iki frame ticket/zaman damgası tutulur; pixel buffer VideoToolbox tarafından gerektiği kadar retain edilir. Uygulama pikselleri değiştirmez veya PNG/NSImage kopyaları üretmez. CompleteFrames sonrası invalidate çağrılır. Senkron ret/drop ile asenkron callback aynı ticket'ı iki kez tamamlayamaz. Sistem içinde tamamen sıfır kopya iddia edilmez.

## İzin/imza ve testler

Ad-hoc sürüm değiştiğinde System Settings kaydı on görünürken yeni süreçte preflight false oldu. Kullanıcı Touch ID doğrulamasını tamamladı; yalnızca MacBridge izin kaydı System Settings üzerinden doğru .app paketiyle yenilendi. Veritabanı/güvenlik koruması bypass edilmedi. Mevcut yerel Apple Development sertifikasıyla imzalandıktan sonra yeniden derleme ve açılışta “İzin hazır” durumu korundu. Başka makinelerde bu kimlik yoksa script ad-hoc fallback uyarır.

Son toplu koşuda 8 Swift Testing testi geçti: 20 ekran döngüsü, anında iptal, normal oturum, ana/boş ekran reddi, 128 eşzamanlı istekte 2 kare sınırı, hata/çift completion, gerçek donanım kodlama ve hatalı boyut/zaman damgası reddi. Donanım testleri ekran döngüleriyle paralel çalışınca kare atlama sayıları değişti; bu koşu FPS benchmark'ı sayılmadı. Hareketli gerçek uygulama koşuları yukarıda ayrı verilmiştir.

## Açık kabul koşulları

Sabit 60 FPS'i uygun ölçümle doğrulama, uzun/tekrarlı CPU–WindowServer–enerji karşılaştırması, 30 dakika bellek, kilit/uyku/izin iptali, başka uygulama pencerelerinin geri dönüşü ve çökme testleri bekliyor. Windows çözme/gösterme, metin netliği ve uçtan uca gecikme henüz yoktur. Bu sonuç yerel prototipin işlev doğrulamasıdır; üretim kabulü değildir.


## Sonraki doğrulama

Bu kaydın kısa deneylerinden sonra yaşam döngüsü düzeltmeleri, 13 test, sanal ekran modu değişikliği, ani sonlandırma ve karışık 30 dakika CPU/RSS koşusu yapıldı. Güncel sonuçlar ve gerçek kilitte gözlenen eksik [kararlılık kaydındadır](stability-validation.md). Buradaki kısa ölçümler tarihsel olarak korunur.
