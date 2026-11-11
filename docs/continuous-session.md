# Sürekli görüntü oturumu — 11 Kasım 2026

## Davranış

Mac arayüzünden başlatılan günlük aktarım süre sınırı olmadan sürer. Mac yakalamasının 30 saniyelik ve Windows decoder oturumunun 35 saniyelik kapanışı bu yoldan ayrıldı. Windows görüntü dinleyicisi de 15 dakikada kapanmaz; Durdur, pencere kapanışı veya hata ile sonlanır. Dinleyicide toplam 16 bağlantı denemesi sınırı korunur. TLS tanılaması 15 dakika, yerel yakalama ve standart ağ ölçümleri kendi sınırlı süreleriyle çalışmaya devam eder.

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

Açık kabul: ilk 54 saniyelik onay gecikmesinin nedeni, daha uzun kararlı oturum/bellek eğilimi, gerçek ağ kablosu çekme ve fiziksel kilit/uyku sonrası yeniden başlatma. Süre sınırının kaldırılması ve tek 45 saniyelik koşu bu başlıkların tamamlandığı anlamına gelmez.
