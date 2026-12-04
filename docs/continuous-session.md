# Sürekli görüntü oturumu — 11 Kasım 2026

## Davranış

Mac arayüzünden başlatılan günlük aktarım süre sınırı olmadan sürer. Mac yakalamasının 30 saniyelik ve Windows decoder oturumunun 35 saniyelik kapanışı bu yoldan ayrıldı. Windows görüntü dinleyicisi de 15 dakikada kapanmaz; Durdur, pencere kapanışı veya hata ile sonlanır. Günlük video dinleyicisinde toplam bağlantı denemesi kotası yoktur; yetkisiz denemeler bekleyen alıcıyı kapatmaz. TLS tanılaması ayrı olarak 16 toplam denemeyle sınırlıdır. TLS tanılaması 15 dakika, yerel yakalama ve standart ağ ölçümleri kendi sınırlı süreleriyle çalışmaya devam eder.

Mac’te durdurma; yakalama, encoder, ağ bağlantısı ve sanal ekranı mevcut temizleme yoluyla kapatır. Kilit/uyku/oturum ve ekran yapılandırması olaylarının durdurma yolu değişmedi. Otomatik yeniden bağlanma veya kendiliğinden yakalama eklenmedi. Windows alıcısı bir oturum bitince başka kullanıcı başlatmalı bağlantıyı bekleyebilir.

## Mac yükünü sınırlama

ScreenCaptureKit kuyruk derinliği 3, encoder kapasitesi 2, ağdaki tek kare kredisi, son ham kare yuvası ve Windows decoder kanal kapasitesi 2 korunur. Kare başına Task, daha büyük kuyruk veya yeni periyodik iş eklenmez. Aktif oturumun mevcut 1 Hz durum kontrolü kullanılır; durunca iptal edilir. Sabit içerikte sürekli yeni kare üretimi zorlanmaz.

TCP keepalive yalnızca video bağlantılarında etkinleştirilir: 10 saniye boşta bekleme, 5 saniye yoklama aralığı, 3 başarısız yoklama. Bu uygulama düzeyinde heartbeat değildir; işletim sistemi yönetir. Sessiz ağ kaybında kapanış anlık veya kesin 25 saniye garantili değildir. Aktif kare onayı için mevcut ilk kare 2 saniye / sonraki kare 250 ms sınırları sürer. Soket ayarı desteklenmiyorsa bağlantı açık bir hatayla durur.

Kimlik doğrulama, pin doğrulaması, 5 saniyelik TLS el sıkışması, video önsöz süresi, paket boyutu ve decoder kuyruk yaşı sınırları korunur. Fiziksel ağ değişikliği veya yeni bilgisayar mevcut güveni otomatik taşımaz; yeni Windows kimliği normal iki taraflı eşleştirme gerektirir.

## Doğrulama

- Mac Release derlemesi ve birim testleri geçti. Yeni kontroller: yerel yakalama süresiz başlatılamaz; standart ölçüm 30 saniyeyi aşamaz; sürekli oturum kontrolü yalnızca kayıtlı alıcıyla ve en fazla 1800 saniyelik otomatik durdurmayla kullanılabilir; tanılama piniyle birleştirilemez.
- Yerel .NET video dinleyicisi testinde mTLS sonrası iptal, alıcı görevinin bitmesi, portun serbest kalması ve TCP seçeneklerinin işletim sisteminden geri okunması geçti.
- Video protokolü testleri ve Mac üzerinde WPF çapraz derlemesi geçti. Gerçek sanal ekranla beş oluşturma/durdurma/kilit olayı testi geçti; sentetik kilit bildirimi yeni bir fiziksel kilit/uyku kabulü sayılmaz.
- İmzalı Mac ile sekiz yerel medya/hata senaryosu geçti: 60/30 FPS, sabit içerik, geciken ACK, yanlış ACK, ACK gelmemesi, kopma ve yanlış hazır yanıtı. Tümünde sanal ekran geri kaldırıldı; başarısız senaryolar beklenen hatayı verdi. Ham yerel sonuçlar: `build/video-check-w5yhlsl5` (git dışında).
- Windows CI bütün adımlarıyla geçti: [74fd861 çalıştırması](https://github.com/osmanozbk/MacBridge/actions/runs/42986184771). Windows üzerinde soket seçenekleri, iptal/port bırakma, native decoder + WPF derlemesi, eşleştirme, tam ekran geometrisi ve native sınır kontrolleri başarılı. İlk CI denemesinde test kimliklerinin geçici anahtarları Schannel tarafından kullanılamadı; yalnızca test kimlikleri PFX üzerinden yeniden yüklendi, gerçek kullanıcı kimliği yolu değiştirilmedi.

Geliştirici kontrolü: kayıtlı alıcıyla `--stream-paired --host=YEREL_IP --continuous-test --seconds=45` aynı süresiz yakalama yolunu kullanır ve 45 saniye sonra açıkça durdurur. Rapor `continuousTest`, `manualStopRequested` ve `restoredDisplay` alanlarını içerir. Standart kaynak ölçüm aracı 30 saniyelik yöntemini korur.

Yeni uzun kullanımda CPU/RSS eğilimi ve gerçek pil maliyeti henüz ölçülmedi; kısa testler uzun oturum/enerji kabulü yerine geçmez. Native decoder içindeki sürücü çağrısını zorla kesme garantisi eklenmedi.

## API kaynakları

- [Apple TCP keepalive](https://developer.apple.com/documentation/network/nwprotocoltcp/options/enablekeepalive)
- [Apple keepaliveIdle](https://developer.apple.com/documentation/network/nwprotocoltcp/options/keepaliveidle)
- [Apple keepaliveInterval](https://developer.apple.com/documentation/network/nwprotocoltcp/options/keepaliveinterval)
- [Apple keepaliveCount](https://developer.apple.com/documentation/network/nwprotocoltcp/options/keepalivecount)
- [Microsoft TCP socket seçenekleri](https://learn.microsoft.com/en-us/windows/win32/winsock/ipproto-tcp-socket-options)
- [.NET SocketOptionName](https://learn.microsoft.com/en-us/dotnet/api/system.net.sockets.socketoptionname?view=net-10.0)

## Ethernet masaüstünde gerçek kontrol

11 Kasımda `MacBridge-DESKTOP-V6L85SV`, ilan ettiği `192.168.1.3` adresinde iki taraflı kısa kodla kullanıcı tarafından onaylandı. Önceki laptop kaydının yerini alacağı açıklandı ve kullanıcı onayı alındı.

- İlk normal arayüz oturumu 49. saniyede hâlâ aktifti; 54. saniyede mevcut kare onayı süresi aşıldı. Arayüz 809 kodlanan kare ve açık hata gösterdi; ekran kaldırıldı. Bu koşu kesintisiz kullanım kabulü değildir. Aktif/kapanmış dönemleri karıştıran 30 saniyelik süreç örneği kaynak sonucu olarak kullanılmadı.
- Yeniden bağlantıda süresiz yakalama yolunu kullanan 45 saniyelik geliştirici kontrolü başarıyla açıkça durduruldu: 1920 kodlanan, 1919 onaylanan; Windows kullanıcı sonucu 1919 gelen / 1919 gösterilen. Son anda kodlanan bir karenin onayı durdurulmadan önce alınmadı; eşit kodlanan/onaylanan sayısı iddia edilmez.
- Rapor: `continuousTest=true`, `manualStopRequested=true`, `restoredDisplay=true`, `inFlight=0`, `peakInFlight=1`; yakalama aralığı 45.046 sn. Ortalama onaylanan hız 42.60 FPS; 50–60 hedefinin altında. Bu işte hız sınırlarını gevşeterek veya kuyruğu büyüterek telafi edilmedi.
- Mac ACK ortalaması 3.06 ms, maks 37.98 ms; Windows decoder 0.40 ms ort / 33.97 ms maks, decoder kuyruğu 0.04 ms, TLS onay yazımı 0.03 ms. Sonuçlar tek koşuya aittir; tam uçtan uca gecikme veya düşük FPS'nin kesin nedeni değildir.
- Bu hareketli şerit koşusunun 20.013 saniyelik süreç örneği: ortalama CPU %18.188 (100%=bir çekirdek), RSS başlangıç/son 103.38 MiB, örneklenen tepe 103.64 MiB. Baz çizgi, physical footprint, GPU/medya motoru/WindowServer ve pil ölçümü yoktur. Önceki başka içerik ve laptop koşularıyla optimizasyon kazancı karşılaştırması yapılmaz; uzun bellek eğilimi kabulü değildir.
- Son normal arayüz bağlantısı kayıtlı masaüstüyle yeniden kısa kod istemeden kuruldu. 37. saniyede aktif görüldü; 41. saniyede “Aktarımı durdur” düğmesiyle hatasız kapatıldı (47 kodlanan kare, çoğunlukla sabit masaüstü; FPS deneyi değildir). Arayüz bağlantıya hazır duruma döndü. Sonraki 10.010 saniyelik süreç örneğinde CPU zaman sayacı artmadı (%0.0 ölçüm çözünürlüğünde); RSS 113.12→112.94 MiB. Bu kısa boşta kontrol pil veya uzun bellek kabulü değildir.
- Ham yerel dosyalar git dışında: `build/continuous-desktop-after-stop-process.json`, `build/continuous-desktop-pattern-process.json`, `build/continuous-desktop-static-process.json` (karma pencere, geçersiz aktif ölçüm); raporlu video çıktısı `build/continuous-desktop-45.jsonl`.

Açık kabul: ilk 54 saniyelik onay gecikmesinin nedeni, daha uzun kararlı oturum/bellek eğilimi, tekrarlı ağ kablosu çekme ve fiziksel kilit/uyku sonrası yeniden başlatma. Süre sınırının kaldırılması ve tek 45 saniyelik koşu bu başlıkların tamamlandığı anlamına gelmez.

## Üç dakikalık tekrar ve kalan zaman sınırı düzeltmesi

Sonraki gerçek masaüstü denemesi, hedeflenen 180 saniye yerine yaklaşık 120.66 saniyede `Kare zamanı geçersiz` hatasıyla durdu. Rapor: 4386 kodlanan / 4385 onaylanan, `manualStopRequested=false`, `restoredDisplay=true`, `inFlight=0`; bu koşu başarısızdır. 120 saniyeye kadar ACK maks 31.40 ms idi; önceki 54 saniyelik ACK hatası bu koşuda tekrarlanmadı. CPU/RSS örnekleyicisi süreç kapandığı için 103.115 saniyede `process_unavailable` döndü; tamamlanmış iki dakikalık ölçüm sayılmaz. Yakalanan bölümde RSS tepe 106.81 MiB; bu kesik koşudan kararlılık kabulü çıkarılmaz.

Neden: önceki sürekli oturum değişikliği, `VideoPacket`, `VideoProtocol` ve native `VideoDecoder` içindeki 120 saniyelik paket zaman damgası sınırını kapsamamıştı. Üçü birlikte düzeltildi. Birim mikrosaniye olarak kalır; üst sınır Windows Media Foundation'ın imzalı 100 ns zamanına taşmasız çevrilebilen `Int64.max / 10` değeridir. Başlangıç sıfır ve sonraki karelerde artan zaman şartı, paket/kuyruk sınırları ve ACK süresi korunur. Kareye ek görev veya tahsis eklenmez. Windows native DLL de değiştiği için eski çalışan alıcı kapatılıp güncel kod derlenmelidir.

Yeni sınır testleri 120 saniyenin hemen sonrasını, bir saati ve taşmasız en büyük değeri kabul eder; negatif/geçersiz/nonnumeric ve dönüşümde taşacak zamanı reddeder. Windows ayrıştırıcısının sıra/artış ve boyut kontrolleri korunur. Güncel derlemeyle gerçek tekrar sonuçları aşağıda kayıtlıdır.

API karar kaydı (11 Kasım 2026 UTC): [Apple CMTimeConvertScale](https://developer.apple.com/documentation/coremedia/cmtimeconvertscale(_:timescale:method:)) nonnumeric girdinin nonnumeric kalacağını belirtir (macOS 10.7+); mevcut mikrosaniye dönüşümü ve açık sayısal kontrol korunur. [Microsoft SetSampleTime](https://learn.microsoft.com/en-us/windows/win32/api/mfobjects/nf-mfobjects-imfsample-setsampletime) imzalı `LONGLONG` ve 100 ns birimi ister; çarpım öncesi taşma sınırı bu nedenle üç dilde aynı seçildi. Xcode 27.2 / Swift 6.4.2 / macOS 14 minimum hedefi değişmedi; yeni API veya SDK benimsemesi yok. İlk yalın Apple URL araması 404 döndü; tam sembol URL'si resmi aramayla bulunup tamamı okunarak doğrulandı.

Düzeltme doğrulaması: `fdc8fdf` için Mac Release derlemesi, Mac test paketi ve sekiz imzalı yerel medya/hata senaryosu geçti (`build/video-check-ehggmyjy`). Gerçek Windows CI bütün adımlarıyla başarılı: [42988332598](https://github.com/osmanozbk/MacBridge/actions/runs/42988332598). Bu çalıştırma native DLL derlemesini, protokolün uzun zaman/taşma testlerini ve mevcut sınır/arayüz kontrollerini içerir. Fiziksel Windows GPU'da 120 saniye sonrası görüntü kabulü CI yerine geçmez. Kullanıcı eski Windows uygulamasını kapatıp pull/run ile yeni native DLL dahil güncel alıcıyı açtı; aynı eşleştirmeyle aşağıdaki gerçek tekrar yapıldı. Güncel Mac arayüzü boşta, bağlantıya hazır bırakıldı.

## Düzeltme sonrası gerçek 180 saniye tekrarı

- Aynı Ethernet masaüstü, aynı 1080p/60 üst sınırı ve hareketli sentetik şerit; `fdc8fdf` kodu, macOS 27.2 / Xcode 27.2 / Swift 6.4.2, AC bağlı, Low Power Mode kapalı. Güç/parlaklık ve arka plan işleri kontrollü eş koşula alınmadı; enerji karşılaştırması değildir. Sadece süreli geliştirici `caffeinate -i -w PID -t 200` ile boşta sistem uykusu engellendi, kalıcı ayar değişmedi.
- 180.076 sn yakalama başarıyla açıkça durduruldu: 8491 kodlanan / 8490 onaylanan. Windows kullanıcı sonucu **8490 gelen / 8490 gösterilen**. 120 saniye sonrası da gerçek native decoder üzerinden görüntü aktarıldı. Durdurma anında son kodlanan karenin onayı alınmadan bağlantı kapanmış olabilir; eşit kodlanan/onaylanan sayısı iddia edilmez.
- `passed=true`, `manualStopRequested=true`, `restoredDisplay=true`, `inFlight=0`, `peakInFlight=1`; ACK ort 3.04 ms / maks 40.84 ms. Windows decoder 0.38 ms ort / 35.32 ms maks, kuyruk 0.04 ms, TLS onay yazımı 0.03 ms. Önceki 54 sn ACK hatası bu koşuda tekrarlanmadı; kök nedeninin giderildiği iddia edilmez.
- Ortalama 47.15 onaylanan FPS; 50–60 hedefine ulaşılmadı. Kuyruk veya zaman aşımı genişletilmedi. Bu işte sabit 60 için ek yük eklenmedi.
- Akış içindeki 120.011 sn süreç örneği tamamlandı: CPU ort %19.44 (100%=bir çekirdek), RSS başlangıç 103.70 MiB / tepe 109.45 MiB / son 101.69 MiB. İlk 30 sn RSS ort 103.46 MiB, son 30 sn 102.10 MiB. Bu örnekte sürekli yükseliş görünmedi; 30 dakikalık bellek veya enerji/pil kabulü değildir. Canvas test kaynağı da uygulama CPU maliyetine dahildir; boşta baz çizgi, physical footprint ve sistem toplamı maliyeti ölçülmedi.
- Yerel ham kanıtlar git dışında: `build/continuous-desktop-180-fixed.jsonl`, `build/continuous-desktop-180-fixed-process.json`. Başarısız önceki tekrar ayrıca `build/continuous-desktop-180.jsonl` ve `build/continuous-desktop-180-process.json` olarak korunur.

## Sabit görüntüde 60 saniyelik kontrol

Aynı güncel kod ve Ethernet alıcısıyla `--continuous-test --seconds=60 --static-pattern` tamamlandı: 69 kodlanan / 69 onaylanan; `manualStopRequested=true`, `restoredDisplay=true`, `inFlight=0`, `peakInFlight=1`. Son değişen karenin zaman aralığı 50.64 sn; bu alan statik içerikte oturumun duvar süresi değildir. 60 saniye geliştirici açık durdurma süresidir. Akış sağlıklı kaldı; kare sayısı sıfıra zorlanmadı (ilk kareler, menü/imleç/sistem güncellemeleri de yakalanabilir). Keepalive paketlerinin gerçekten ne zaman çıktığı bu deneyde paket yakalamayla ölçülmedi.

Akış içindeki 40.012 sn süreç örneği: CPU ort %1.175 (bir çekirdek=100), RSS başlangıç/tepe 104.00 MiB, son 102.98 MiB. Ham raporlar git dışında `build/continuous-desktop-static-60.jsonl` ve `build/continuous-desktop-static-60-process.json`. Hareketli şerit koşusuna göre içerik farklıdır; bu bir sürüm öncesi/sonrası optimizasyon karşılaştırması veya pil kazancı değildir. Sabit içerikte sürekli 60 kare üretiminin zorlanmadığını ve uygulama CPU yükünün düşük kaldığını gösteren kısa işlev kontrolüdür. Windows kullanıcı sonucu 69 gelen / 69 gösterilen, decoder 0.84 ms ort / 28.35 ms maks, kuyruk 0.04 ms, TLS onay yazımı 0.03 ms olarak eşleşti. Kullanıcı test boyunca ekrana bakamadığını belirtti; görüntünün 60 saniye boyunca görünür kaldığına dair insan gözlemi doğrulanmadı.

Güncel açık işler: ilk 54 sn ACK hatasının kök nedenini yeniden üretmek, tekrarlı kopma ve gerçek kilit/uyku akışları, standart koşullu uzun bellek ve enerji/pil kabulü. Başarılı üç dakika ve bir dakika statik koşular bu kapsamların yerine geçmez.

Sonraki gerçek alıcı Durdur / Ethernet kablo kopması, boşta CPU ve yeniden bağlantı kontrolleri: [Kopma doğrulaması](disconnection-validation.md). Bu kontrollerde kapatma ve yeniden bağlantı geçti; kesin kopma gecikmesi ve yalnız keepalive ile sessiz kopma kabulü ölçülmedi.


## 3 Aralık — günlük kullanım limitlerinin denetimi

Kullanıcı normal iş yükünde akıcılığın iyi olduğunu bildirdi; ek uzun deney istenmedi. Mac arayüzü, DisplaySession/CaptureExperiment/VideoValidationRun, Windows dinleyici/eşleştirme/decoder yolları kontrol edildi. Bu değişiklik Mac'teki aktif kullanıcı oturumunu kapatmaz; kaynak değişikliği Windows alıcısındadır.

| Sınır | Nerede geçerli? | Günlük aktarım |
| --- | --- | --- |
| 30 dakika otomatik durdurma | Yalnız `--continuous-test --seconds=1800` geliştirici çalıştırması; VideoValidationRun açıkça stop çağırır | Normal Ekran ekle/elle bağlantı bu çalıştırıcıya girmez; durationSeconds nil, oturum süre kotası yok |
| 30 saniye yerel deney | Araçlar ve tanılama / menüdeki yerel kodlama deneyi | Windows'a normal bağlantıyı sınırlamaz |
| 15 dakika TLS deneyi | receive handler olmayan tanılama dinleyicisi | Video dinleyicisinde CancelAfter uygulanmaz |
| 15 dakika eşleştirme, bağlantı kurulduktan sonra 90 saniye işlem | İlk kısa kodlu eşleştirme penceresi; kriptografik başlangıç ayrıca 10 sn | Kaydedilmiş cihazın video oturumunu sonlandırmaz |
| Mac bağlantı hazırlığı 10 sn; Windows TLS ve video başlangıcı 5 sn | Henüz hazır olmayan bağlantı/başlangıç okuması | Aktif oturumun toplam süresi değildir |
| İlk kare ACK 2 sn, sonrakiler 250 ms; alıcı kuyruk yaşı 250 ms / yazma beklemesi 100 ms | Takılma/kopma ve kuyruk birikimi denetimi | Korundu; sessiz/sağlıklı statik ekranda oturum saati gibi işlemez |
| Tek ağ kredisi, encoder kapasitesi 2, SCK queueDepth 3, paket 2 MiB | Bellek ve gecikme sınırları | Korundu; FPS için büyütülmedi |
| 1 sn durum/izin/hata kontrolü; bağlantılar arasında 250 ms bekleme | Mevcut oturum sağlığı ve deneme aralığı | Toplam kullanım sınırı değil; yeni polling veya timer eklenmedi |

**Bulunan ve düzeltilen günlük kısıt:** Windows dinleyicisinin 16 toplam bağlantı sayacı, başarılı kayıtlı Mac oturumlarından sonra da ilerliyordu. Artık video yolunda yalnız kayıtlı Mac'in pinli karşılıklı TLS doğrulaması tamamlandıktan sonra sayaç sıfırlanır. Böylece normal yeniden bağlantılar veya doğrulanmış Mac'in video hataları eski toplam kotayı tüketmez. Art arda 16 kimliği doğrulanamayan bağlantıda dinleyiciyi durdurma korunur; TLS tanılamasının toplam 16 deneme sınırı değişmez. Bir aktif bağlantı, bir pending socket, 250 ms deneme aralığı ve sertifika/kimlik kontrolleri korunur. Otomatik yeniden bağlantı eklenmedi; Mac'ten açıkça bağlanma davranışı aynıdır.

Kısa otomatik doğrulama: gerçek localhost mTLS ile aynı dinleyicide 20 kayıtlı bağlantı (alternatif oturumlarda video hatası simülasyonu dahil) sonrası dinleme açık kaldı. Ayrı kontrolde TLS öncesi kapanan 16 bağlantı video handler'ına hiç girmedi; dinleyici durdu ve port bırakıldı. Mevcut iptal/keepalive ve hata tanılama kontrolleri de geçti. İlk test taslağı bağlantıları accept backlog'una hızla yığdığı için reset aldı; test her reddi bekleyecek şekilde sıralandı ve tekrar geçti. Bunlar gerçek Windows GPU veya 20 fiziksel cihaz bağlantı döngüsü kabulü değildir. Mac üzerinde win-x64 Release çapraz derleme 0 uyarı/hata ile geçti.

API kontrolü (3 Aralık): [.NET AcceptTcpClientAsync](https://learn.microsoft.com/en-us/dotnet/api/system.net.sockets.tcplistener.accepttcpclientasync?view=net-10.0) iptal edilebilir asenkron bekleme sağlar; busy loop eklenmedi. [ClientCertificateRequired](https://learn.microsoft.com/en-us/dotnet/api/system.net.security.sslserverauthenticationoptions.clientcertificaterequired?view=net-10.0) tek başına sertifika varlığı garantisi değildir: mevcut pin callback'i, clientAccepted ve RemoteCertificate kontrolü geçmeden sayaç sıfırlanmaz veya video handler açılmaz.

Test süreleri geliştirici kontrollerinde kalır; günlük kullanım için kaldırılmaları gerekmez. Sonraki tasarım değişikliğinde de normal bağlantı ile süreli deney eylemleri ayrı tutulmalıdır.


Windows doğrulaması: `9896838` için [47115310432](https://github.com/osmanozbk/MacBridge/actions/runs/47115310432) bütün adımlarıyla geçti. Yeni kayıtlı yeniden bağlantı / doğrulanmamış bağlantı sınırı kontrolleri Windows TLS uygulaması üzerinde de geçti; native decoder ve WPF derlendi, mevcut protokol/eşleştirme/yerleşim kontrolleri tamamlandı. Gerçek kullanıcı ekranında yeni video oturumu başlatılmadı. Etkin Windows uygulaması eski kodla çalışmaya devam eder; sonraki uygun zamanda kapatıp pull/run ile güncellenmelidir.

## 4 Aralık — yetkisiz denemeler sonrası hazır kalma

Önceki bölümde korunan art arda 16 yetkisiz deneme sınırı, LAN istemcisinin alıcıyı kullanıcı müdahalesine kadar durdurmasına izin veriyordu. Günlük video yolunda terminal sayaç kaldırıldı. Bir etkin bağlantı, backlog isteği 1, beş saniye handshake ve 250 ms deneme beklemesi korunur. TLS tanılaması süre/16 toplam deneme sınırını korur. Önceki tarihli sonuçlar o günün davranışını kaydeder.

Regresyon, 10 TLS öncesi kapanış ve 10 geçersiz TLS girdisi sonrasında pinli Mac'in hâlâ bağlanmasını sınar; iptal sonrası portun bırakılmasını da doğrular. Mac localhost sonucu gerçek Windows/GPU kontrolünün yerine geçmez.
