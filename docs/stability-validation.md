# Yaşam döngüsü ve uzun çalışma doğrulaması — 6 Kasım 2026

Bu kayıt Mac tarafındaki yerel yakalama/kodlama aşamasını değerlendirir. Windows, ağ aktarımı, gerçek alıcı görüntüsü ve uçtan uca gecikme kapsamda değildir. Önceki kısa deneyler [medya kaydındadır](capture-validation.md).

## Yapılan değişiklik

- Eşzamanlı oturum durdurma çağrıları aynı temizleme görevini bekler; kaynaklar bırakılmadan yeni başlatma kabul edilmez.
- Uyku/ekran uyuması/oturum pasifleşmesi bildirimlerinde yeni kare kabulü senkron kapanır. Sonraki asenkron temizleme ScreenCaptureKit, VideoToolbox ve sanal ekranı bırakır.
- Kendi sanal ekranımızın kaybolması, yansıtılması veya 1080p boyutundan çıkması olay güdümlü algılanır; oturum durur. Sürekli ekran taraması eklenmedi.
- Media kuyruğunun autorelease havuzu her iş sonunda boşaltılır. Kare başına ek Task, piksel kopyası veya UI güncellemesi eklenmedi.
- Geliştirici test süresi açık seçenekle 1–1800 saniyedir; normal arayüz deneyi 30 saniye olarak kalır. Yanlış süre ve erken biten uzun deney başarılı sayılmaz.

## Ortam ve yöntem

MacBook Air M4, 16 GiB RAM, macOS 27.2 (26B123), Xcode 27.2 (27B52), Swift 6.4.2. Release .app aynı yerel Apple Development kimliğiyle imzalandı; ekran kaydı izni hazırdı. Minimum derleme hedefi macOS 14, gerçek doğrulama yalnızca bu cihazdadır.

Kaynak uygulamanın kendi sanal ekranındaki hareketli Canvas'tır: 1920 × 1080, 1×, SDR/Rec.709 NV12, H.264 donanımı zorunlu oturum, 30 FPS üst sınırı, geçici 12 Mbit/s hedefi. SCK queueDepth 3, işlemde en fazla 2 encoder karesi. Kodlanmış bitstream yalnızca sayılıp bırakıldı; görüntü kaydedilmedi veya gönderilmedi. Kaynak Canvas çizim maliyeti uygulama CPU/RSS değerine dahildir.

Başlangıç güç çıktısı `AC Power` ve %55 `discharging` olarak raporlandı; bu değerler uygulamaya özgü enerji hesabına dönüştürülmedi. Bitişte sistem `Battery Power`, %51 `discharging` raporladı; güç kaynağı koşu boyunca sabit değildi. AC profilinde Low Power Mode kapalıydı. Pil yüzdesi farkı MacBridge tüketimi olarak alınmadı. Ekran parlaklığı, ortam sıcaklığı ve diğer uygulamaların iş yükü deney için sabitlenmedi; kontrollü pil karşılaştırması değildir. Bu ayrıntılar nedeniyle ölçülen CPU maliyetinden ürün pil bütçesi çıkarılmaz.

Uzun çalışma boyunca ayrı ve süreli `caffeinate -i -w PID -t 1860` yalnızca boşta sistem uykusunu engelledi. Kalıcı güç ayarı, ekran uykusu veya kilit ayarı değiştirilmedi. Bu geliştirme aracıdır, uygulamanın çalışma zamanı özelliği değildir.

`measure-process.py` ps üzerinden yaklaşık saniyede bir CPU zamanı/RSS örnekledi. MacBridge ile paylaşılan WindowServer ayrı PID'lerle izlendi. CPU %100 bir çekirdeğe karşılık gelir; bütün M4'ün kullanım yüzdesi değildir. RSS physical footprint veya toplam unified memory değildir; paylaşılan bellek nedeniyle süreç RSS'leri doğrudan toplanmaz. GPU/medya motoru, yardımcı süreçler ve watt ölçülmedi. Tek koşudur; üç tekrarlı ürün kabul ölçümünün yerine geçmez.

## Yaşam döngüsü sonuçları

| Deney | Gözlenen sonuç | Sınır |
| --- | --- | --- |
| Swift Testing | 13 test geçti; 20 ekran döngüsü dahil | Donanım/ekran testleri açıkça etkinleştirildi |
| Eşzamanlı durdurma | İki çağrı da ekran kaldırma ve bekleyen işi temizleme sonrasına döndü | Bu cihazdaki uygulama oturumu |
| Oluşturma sırasında sistem olayı | Bekleyen oluşturma iptal edildi, ekran kalmadı | Programatik test |
| Senkron kare kapısı | Kapatıldıktan sonraki 100 örnek işlenmedi | Sentetik CMSampleBuffer, gerçek encoder |
| Süreç içi uyku bildirimi | 5. saniyede bildirim; 145 kare kodlandı, 0 atlandı, son işlemde 0, ekranlar geri döndü | Mac gerçekten uyutulmadı; tam uyanma akışı sınanmadı |
| Sanal ekran modu değişikliği | 5. saniyede yalnızca kendi ekranımız 1280 × 720 yapıldı; olay algılandı, 148 kodlanan, 0 atlanan, 0 işlemde, ekranlar geri döndü | Fiziksel ekran, kullanıcı penceresi veya başka uygulama değiştirilmedi |
| Ani süreç sonlandırma | Gerçek yakalama başladıktan sonra yalnızca tanılama MacBridge PID'sine SIGKILL; sanal ekran gitti | Başlangıç/son fiziksel ekran ID, boyut, konum ve yansıtma bilgileri aynı; bütün çökme türlerinin ispatı değil |

Bildirim ve mod değişikliği testlerinde uygulamaya ait test penceresi ekran kaldırıldıktan sonra kalan görünür ekranla kesişti. Başka uygulamaların pencereleri denenmedi; tüm pencerelerin geri döneceği garanti edilmez. Ani sonlandırmada süreçle birlikte kendi pencere de kapanır; bu testte pencere geri dönüşü sonucu çıkarılmaz.

## Kilit sırasında gözlenen sınır

Uzun koşunun yaklaşık 10. dakikasında kodlanan kare sayısı artmayı bıraktı. Daha sonra CUA arayüz gözlemi Mac'in kilitli olduğunu bildirdi; kilidi açma işlemi yapılmadı. Buna rağmen süreç içindeki sayaçlı deney süresi ilerlemeye devam etti. NSWorkspace uyku/oturum bildirimlerini işlemek, bu gerçek kilit durumunda oturumun tamamen kapanmasını sağlamadı. ScreenCaptureKit'in yeni complete kare vermemesi ile uygulamanın kaynaklarını tamamen bırakması aynı şey değildir. Sonraki örneklerde kodlama yeniden ilerlediği için kalan bölüm bütünüyle statik olarak sınıflandırılmaz.

Bu koşu **30 dakika kesintisiz hareketli içerik testi değildir**. Karışık aktif/kilitli kaynak davranışı ve bellek kararlılığı olarak değerlendirilir. Kilitte anında tam durdurma ve kilit sonrası kontrollü yeniden başlatma açık kabul koşuludur. Korunan ekranda ne gösterildiği yalnızca sayaçlardan çıkarılmadı; görüntü kaydedilmedi. Gerçek kilidi otomatik açma veya güvenlik ayarı değiştirme yapılmadı.

## Uzun çalışma sonucu

İstenen ve tamamlanan süre: **1800 saniye**. Son rapor `passed=true`, ekran kümesi geri döndü; test penceresi kalan görünür ekranla kesişti. Bu sonuç test sözleşmesinin geçtiğini gösterir; kaynak kilit sırasında değiştiği için sürekli hareketli 30 FPS kabulü değildir.

| Ölçü | Sonuç |
| --- | --- |
| Gelen / kodlanan / atlanan | 46579 / 45544 / 0 |
| Hatalı / complete olmayan | 0 / 1035 |
| İşlemde son / en yüksek | 0 / 2 |
| Toplam kodlanan bayt | 41071701 (dosyaya yazılmadı) |
| Submit → callback ortalama / en yüksek | 7.79 / 59.94 ms |
| En yüksek termal durum | 0 (0 = nominal) |

Submit → callback encoder'a verme ile callback arasındaki süredir; yakalama, ağ, decode ve sunum dahil uçtan uca gecikme değildir. Kodlanan kareyi 1800'e bölmek bu karışık koşunun ortalamasıdır; hareketli içerikte sürdürülebilir FPS olarak yorumlanmaz.

Kilit etkisinden önceki 120–540 saniyelik bölümde uygulamanın saniyelik CPU örnekleri ortalaması %15.11, paylaşılan WindowServer için %37.11 idi. İlk 544 saniyelik uygulama ilerleme raporunda 15632 kare kodlandı, 0 atlandı (yaklaşık 28,7 kare/sn). Bu bölüm de üç tekrarlı ürün bütçesi değildir.

İlk 120 saniye ısınma kabul edildi. RSS karşılaştırması 120–420 saniye ile son 300 saniyenin ortancalarıdır. CPU p95 saniyelik örnekler üzerinden ısınma sonrası hesaplandı; tam koşu ortalaması zaman farkıyla ağırlıklıdır.

| Süreç | Süre / örnek | Tam koşu ortalama CPU | RSS başlangıç / tepe / son | İlk → son 5 dk RSS ortancası (ısınma sonrası) | Isınma sonrası CPU p95 |
| --- | --- | --- | --- | --- | --- |
| MacBridge (test Canvas dahil) | 1781.2 sn / 1760 | %14.72 | 104.34 / 111.19 / 104.31 MiB | 104.50 → 102.36 MiB | %16.86 |
| WindowServer (paylaşılan) | 1800.0 sn / 1779 | %30.93 | 365.59 / 449.97 / 236.52 MiB | 365.55 → 248.38 MiB | %42.31 |

MacBridge RSS ilk bölümde yaklaşık 104,5 MiB düzeyindeydi; daha sonra yaklaşık 111,2 MiB tepeye yükseldi ve 25. dakikada yaklaşık 104,1 MiB’ye geri indi. Bu dalgalanma başlangıç/tepe/son ve pencere ortancalarında korunmuştur. Tahsis kaynağı Allocations/Leaks ile ayrıştırılmadı; bu koşu sızıntısızlık veya sabit bellek garantisi değildir. WindowServer'daki değişimler bütün grafik oturumunu ve kilit ekranını içerir; MacBridge'in tek başına maliyeti olarak alınmaz. Kilit sonrası düşük CPU bölümü hareketli içerik tüketiminden ayrı tutulmalıdır.

App örnekleyicisi uygulama başladıktan sonra bağlandı; başlangıç/kapanış bölümlerinin tamamını kapsamaz. App örnekleyicisinin kapanış durumu `process_unavailable`; uygulama test sonunda normal çıktığından son örnek rapor süresinden önce kalabilir. WindowServer örnekleyicisi `completed`. Saniyelik aralıklar mutlak eşit değildir. Ham JSON/ekran listeleri yerel çalışma klasöründe tutuldu, Git'e eklenmedi.


## Karar ve açık kalanlar

Yaşam döngüsü düzeltmeleri küçük mevcut sınıflarda tutuldu; ek servis, paket veya soyutlama katmanı kurulmadı. Bellek/CPU sayıları bu yerel test kaynağının maliyetidir. Gerçek kilit/uyku/uyanma, izin geri çekme, diğer uygulama pencereleri, tekrarlı enerji karşılaştırması ve Instruments Allocations/Leaks ayrı kalır. Ağ/alıcı yokken aktarım ve 20 bağlantı döngüsü tamamlanmış sayılmaz. Sabit 60 FPS veya pil optimizasyonunun tamamlandığı iddia edilmez.

Uzun koşu sonrası public ekran listesi başlangıçtaki fiziksel ekran ID/boyut/konum/yansıtma bilgileriyle eşleşti. Süreli caffeinate işlemi bitti ve ona ait güç assertion’ı kalmadı. `codesign --verify --strict` geçti. Normal uygulama yeniden açıldı; kontrol penceresinde “İzin hazır”, sanal ekran “Kapalı” görsel olarak doğrulandı.


## 27 Kasım — kesintisiz yerel hareketli tekrar

`c25cc22` üretim koduyla 1080p/60 üst sınırında 1800 sn yerel koşu tamamlandı: 80560 kodlanan, 6 atlanan, kapanışta 0 işlemde, başlangıç ekranları geri döndü. CPU/RSS ve üç physical footprint örneği alındı. Bu sefer eski karışık kilitli koşu değil kesintisiz yerel yakalamadır; Windows/ağ ve kontrollü enerji kabulü değildir. UI etkileşimi ve ölçüm sınırları dahil ayrıntılar [27 Kasım Mac kaydındadır](mac-only-validation.md).
