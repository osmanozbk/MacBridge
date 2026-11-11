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
- Video protokolü testleri ve Mac üzerinde WPF çapraz derlemesi geçti.
- İmzalı Mac ile sekiz yerel medya/hata senaryosu geçti: 60/30 FPS, sabit içerik, geciken ACK, yanlış ACK, ACK gelmemesi, kopma ve yanlış hazır yanıtı. Tümünde sanal ekran geri kaldırıldı; başarısız senaryolar beklenen hatayı verdi. Ham yerel sonuçlar: `build/video-check-w5yhlsl5` (git dışında).
- Windows CI sonucu ve gerçek Ethernet masaüstü kabulü henüz bekleniyor. Çapraz derleme ve sahte yerel alıcı, Windows donanım decoder kabulü sayılmaz.

Geliştirici kontrolü: kayıtlı alıcıyla `--stream-paired --host=YEREL_IP --continuous-test --seconds=45` aynı süresiz yakalama yolunu kullanır ve 45 saniye sonra açıkça durdurur. Rapor `continuousTest`, `manualStopRequested` ve `restoredDisplay` alanlarını içerir. Standart kaynak ölçüm aracı 30 saniyelik yöntemini korur.

Yeni uzun kullanımda CPU/RSS eğilimi ve gerçek pil maliyeti henüz ölçülmedi; kısa testler uzun oturum/enerji kabulü yerine geçmez. Native decoder içindeki sürücü çağrısını zorla kesme garantisi eklenmedi.

## API kaynakları

- [Apple TCP keepalive](https://developer.apple.com/documentation/network/nwprotocoltcp/options/enablekeepalive)
- [Apple keepaliveIdle](https://developer.apple.com/documentation/network/nwprotocoltcp/options/keepaliveidle)
- [Apple keepaliveInterval](https://developer.apple.com/documentation/network/nwprotocoltcp/options/keepaliveinterval)
- [Apple keepaliveCount](https://developer.apple.com/documentation/network/nwprotocoltcp/options/keepalivecount)
- [Microsoft TCP socket seçenekleri](https://learn.microsoft.com/en-us/windows/win32/winsock/ipproto-tcp-socket-options)
- [.NET SocketOptionName](https://learn.microsoft.com/en-us/dotnet/api/system.net.sockets.socketoptionname?view=net-10.0)
