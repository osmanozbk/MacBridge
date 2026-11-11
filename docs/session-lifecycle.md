# Kilit ve oturum yaşam döngüsü — 6 Kasım 2026

Durum: ilk uygulama, 17 otomatik test ve bu Mac üzerinde kullanıcı tarafından oluşturulan gerçek kilitte kapanış kontrolü geçti. Uyku/uyanma, gerçek izin geri çekme ve genel kilit güvenlik sınırı henüz tamamlanmadı. [Altı adımlı planın](next-steps.md) 1. adımıdır. Önceki uzun koşuda görülen eksik [kararlılık kaydındadır](stability-validation.md).

## Uygulanan davranış

- Sistem gözlemcileri `applicationWillFinishLaunching` sırasında kurulur. Apple, pasif oturumda açılış bildirimini `didFinishLaunching` öncesinde gönderebildiğini belirtir; eski kayıt zamanı bunu kaçırabiliyordu.
- Workspace uyku/uyanma, ekran uyuma/uyanma, oturum pasif/aktif bildirimleri alınır.
- Kilit için `com.apple.screenIsLocked`, açılma için `com.apple.screenIsUnlocked` dağıtılmış bildirimleri ayrıca gözlenir. Bu iki ad tek bir dosyada tutulur; ek framework, paket, servis veya boşta polling yoktur.
- Kilit, sistem uykusu, ekran uykusu ve pasif oturum ayrı engellerdir. Bir engelin kalkması diğerini kaldırmaz. Engel varken programatik başlatma da reddedilir.
- Durdurma olayında yeni kare kapısı senkron kapanır ve bekleyen başlatma hemen iptal edilir. Ortak asenkron temizlik stream, encoder ve sanal ekranı bırakır.
- Uyanma/kilit açılması yalnızca ilgili engeli kaldırır. Yeni ekran veya yakalama oluşturmaz; kullanıcı yeniden başlatır ve izin yeniden kontrol edilir.
- Aktif deneyin mevcut saniyelik kontrolünde ekran kaydı izni de sorgulanır. İzin yoksa kare kapısı kapanır; çalışma sırasındaki izin/medya hatası tüm ekran oturumunun temizliğini tetikler. Boşta izin zamanlayıcısı çalışmaz. OS izin değişiminde uygulamayı sonlandırabilir; gerçek TCC davranışı ayrıca doğrulanmalıdır.

## Kaynaklar ve karar sınırı

6 Kasım 2026'da güncel Apple Markdown/DocC metinleri okunmuştur. Yerel ortam Xcode 27.2 (27B52), Swift 6.4.2, macOS 27.2; paket alt sınırı macOS 14 olarak kalır. SDK/alt sınır yükseltilmedi; stable/beta yayın kanalı ayrıca doğrulanmadı.

| Kaynak | Dayanak ve karar | Sınır |
| --- | --- | --- |
| [Workspace sessionDidResignActive](https://developer.apple.com/documentation/appkit/nsworkspace/sessiondidresignactivenotification) | Kullanıcı oturumu değişimini bildirir; workspace notificationCenter gerekir, pasif açılış bildirimi erken gelebilir | Her ekran kilidinde geleceği söylenmez |
| [DistributedNotificationCenter](https://developer.apple.com/documentation/foundation/distributednotificationcenter) | Ana thread/run loop üzerinden olay gözlemi | Gecikme sınırsız olabilir, bildirim düşebilir; güvenli/authenticated iletişim değildir |
| [Apple DTS açıklaması](https://developer.apple.com/forums/thread/850327) | Ekran kilit/açılma bildirimleri implementation detail olarak niteleniyor | Bu adlar destek garantili Apple API'si olarak sunulamaz |
| [Chromium kaynak örneği](https://chromium.googlesource.com/chromium/src/+/377fb3e653c9493d2/ui/base/idle/idle_mac.mm) | Aynı kilit/açılma adlarının bağımsız birincil uygulama örneği | Projeye kod/kütüphane alınmadı; sözleşme veya sürüm garantisi değil |
| [CGPreflightScreenCaptureAccess](https://developer.apple.com/documentation/coregraphics/cgpreflightscreencaptureaccess()) | Başlatmadan önce ve aktif kontrol sırasında izin sorgusu | Gerçek izin geri çekme/OS süreç sonlandırması henüz denenmedi |

Dağıtılmış bildirimin payload'ı kullanılmaz. Sahte kilit olayı en fazla oturumu durdurabilir; sahte açılma olayı yakalama başlatmaz veya TCC'yi değiştirmez. Bununla birlikte bu bildirimler güvenlik sınırı değildir. Kaçırılmış olay veya zaten kilitli oturumda uygulama açılışı için mevcut `isScreenLocked=false` başlangıç değeri kilit açık olduğunun kanıtı değildir. Bu aşama güvenli sürekli aktarım kabulünü kapatmaz. Ağ/alıcı eklenmeden önce bu sınır ayrıca çözülmeli/doğrulanmalıdır.

## Doğrulama

- Bağımsız dört engel, yinelenen kilit/açılma, bildirim eşleştirme ve otomatik başlamama testleri eklendi.
- Gerçek sanal ekranı oluşturup kilit işleyicisine olay vererek ekranın kaldırılmasını ve açılma olayında yeniden oluşmamasını sınayan opt-in test eklendi. Bu sentetik olaydır; bilgisayarı kilitlemez.
- Mevcut 20 ekran döngüsü, eşzamanlı kapatma, gerçek donanım encoder ve sayaç testleri korunur.
- Gerçek sistem kilidinde kapanış aşağıdaki koşuda geçti. Uyku/uyanma ve TCC izni geri çekme henüz geçti sayılmaz.

## Gerçek cihaz kabulü

1. Aynı imzalı Release uygulamada izin hazırken sanal ekran ve 30 FPS deneyi başlatılır.
2. Kullanıcı Control–Command–Q ile Mac'i kilitler. Yerel ekran listesiyle sanal ekranın kaldırıldığı kontrol edilir; kilidi kullanıcı açar.
3. Kilit açılınca ekran/yakalama kapalı kalmalı; kullanıcı eylemiyle yeniden oluşturma ve izinli deney çalışmalı.
4. Uyku/uyanma ve izin geri çekme ayrı denenir. Güvenlik ayarları veya TCC veritabanı kodla değiştirilmez; doğrulama gerekiyorsa kullanıcı macOS penceresinde tamamlar.

Bu kontroller tamamlanana kadar plandaki gerçek cihaz maddeleri açık bırakılır.


## Gerçek kilit koşusu

Kullanıcı “Hazırım, gerçek kilit testini yapalım” dedi. Aynı imzalı Release uygulama `--validate-capture --fps=30 --duration=120 --expect-system-pause` ile başlatıldı; capture başlangıcı doğrulandıktan sonra kullanıcıya Control–Command–Q ve yaklaşık 5 saniye sonra kilidi açma adımı verildi. Uygulama veya test aracı sistem kilidini taklit eden bildirim göndermedi.

Sonuç: `passed=true`, `stage=complete`, `systemPauseObserved=true`, `simulatedSleepNotification=false`, geçen süre 13 saniye. 400 kare kodlandı, 1 kare atlandı, 0 hatalı kare, en fazla 2 işlemde, kapanışta 0 işlemde. En yüksek termal durum nominal. Başlangıç ekran kümesi geri döndü; ayrı public CoreGraphics ekran kontrolünde yalnızca başlangıçtaki fiziksel ekran kaldı (ID/boyut/konum/yansıtma aynı). Test penceresi görünür ekran sınırlarıyla kesişti.

120 saniye bu modda son süredir; sistem olayı erken geldiğinde durup temizlenmesi başarı koşuludur. `--expect-system-pause` sentetik `--interrupt-after`/mod değişikliğiyle birleştirilemez; olay gelmezse test başarısız olur. Seçenek parser testleri de yeniden geçti.

Bu tek koşu gerçek kilit sırasında kapanışı doğrular. Rapor tüm durdurucu sistem olaylarını ortak sayar; hangi tek bildirimin önce geldiğini veya kilitten kaç milisaniye sonra kapandığını ölçmez. Kilidi açıldıktan sonra yeni kullanıcı eylemi olmadan yakalama başlamaması otomatik testlerle doğrulandı; bu koşunun uygulaması rapor sonrası normal olarak çıkar. Gerçek uyku/uyanma ve TCC geri çekme ayrıca açık kalır.

Kilit sonrası normal uygulama yeniden açıldı; CUA ile “İzin hazır” ve “Kapalı” görüldü. Açık UI eylemiyle ekran oluşturulup deney başlatıldı: 30 saniye, 893 gelen, 14 kodlanan, 0 atlanan kare; hata gösterilmedi. Bu statik masaüstü kontrolüdür, FPS performans testi değildir. Sonrasında ekran kaldırıldı ve kontrol penceresinde “Kapalı” doğrulandı. Doğrulama modu kilitte rapordan sonra çıktığı için bu kontrol aynı süreçte kilit açılma testinin yerine geçmez; engellerin kalkması/otomatik başlamama ayrı unit testlerle sınanmıştır.

## 11 Kasım — gerçek Windows aktarımında aynı süreçte kilit açma

Gönderici `fdc8fdf` medya kodu / test başlangıcı belge HEAD'i `0af9523`, MacBook Air M4 ve Ethernet bağlı `MacBridge-DESKTOP-V6L85SV` alıcısı, 1080p/60 üst sınırı. Normal Mac GUI süreci PID 88214 (başlangıç 11:39:56 yerel) hem kilit öncesinde hem kilit açıldıktan sonra aynı kaldı. Kullanıcı Control–Command–Q ile gerçek kilit yapıp açtığını doğruladı; sentetik bildirim gönderilmedi, parola alınmadı. Test içeriği çoğunlukla boş/sabit sanal masaüstüdür; FPS/netlik testi değildir.

- Başlangıç public ekran kümesi `[1]`, aktarım başlayınca `[1,84]` idi. 1 Hz süreli geliştirici gözleminde 09:00:10.921 UTC'de tekrar `[1]` görüldü; yeni açık Bağlan eylemine kadar böyle kaldı. Bu gözlem görüntü almadan yalnızca ekran kimliklerini kaydeder. Kilitleme/açma anları bağımsız zaman damgasıyla ölçülmedi; kayıt tek başına hangi kilit aralığı milisaniyesinde kapanıldığını veya fiziksel monitörde hangi karelerin gösterildiğini kanıtlamaz.
- Kilit açılınca GUI `Sistem olayı nedeniyle oturum durduruldu` sonucunu gösterdi; 42 sn oturum sayacı, 183 kodlanan / 183 Windows onayı. Sanal ekran Kapalı, yakalama kapalı, yeni ekran oluşturma kullanılabilirdi. 42 sn, kilit algılama gecikmesi değildir. Ortak olay işleyicisinin mesajıdır; hangi kilit/oturum bildiriminin önce geldiği ayrıştırılmadı.
- Uygulama yeniden açılmadan ve kullanıcıdan yeni bağlantı istemi gelmeden ekran/aktarım kendiliğinden başlamadı. Kilit açıldıktan sonraki 10.009 sn aynı süreç örneğinde CPU zaman sayacı artmadı (%0.0, bir çekirdek=100, ölçüm çözünürlüğünde), RSS 112.08 MiB kaldı. Pil, physical footprint veya bütün yardımcı süreçler ölçülmedi.
- Aynı PID'de Ekran ekle → kayıtlı masaüstü → Bağlan, yeni kısa kod/parmak izi istemeden çalıştı. Yeni sanal ekran ID 85 oldu. Sonrasında 65 sn'de GUI düğmesiyle durduruldu: 80 kodlanan / 80 Windows onayı, sanal ekran Kapalı. Windows son durum metni ayrı kullanıcı kopyasıyla alınmadı; burada sayılar Mac'in alıcı ACK sayacıdır. Görünür karelerin kesintisiz insan gözlemi iddia edilmez.
- Süreli public ekran gözlemi 180 örnek aralığı sonunda bitti; kilit sonrası yeniden bağlantı o pencerenin içinde gerçekleştiği için logun sonu `[1,85]` içerebilir. Yeniden bağlantı sonrası normal düğmeyle kapanış ayrıca GUI'de doğrulandı.

Ham yerel kanıtlar git dışında: `build/paired-lock-baseline-displays.jsonl`, `build/paired-lock-displays.jsonl`, `build/paired-lock-after-unlock-process.json`. Ekran gözlemcisi yalnızca geçici `/tmp` test aracıdır; uygulamaya boşta zamanlayıcı eklenmedi.

### Gerçek testte bulunan eski durum mesajı

Yeniden bağlantı çalışırken önceki sistem olayı mesajının hâlâ göründüğü gözlendi. `startStreaming` yeni, kabul edilen kullanıcı girişiminde eski `errorMessage` değerini temizlemiyordu. Başlangıçta temizlenir; mevcut girişim başarısız olursa güncel hata yine gösterilir. Sistem olayı metni de uygulamayı yeniden açmayı çağrıştıran “yeniden başlatın” yerine “Ekran ekle’yi seçin” olarak netleştirildi. İptal edilmiş başlangıç görevinde izin/kimlik/ağ işine geçmeden `Task.checkCancellation()` uygulanır; zaten kullanılan iptal davranışı erkene alınır. Kare hattı, ACK süreleri ve kuyruklar değişmez.

Regresyon testi: kilit/açılma olayından sonra yeni girişim eski mesajı temizler; hemen iptal edildiğinde ekran/yakalama/aktarım başlamaz ve yeni sahte hata oluşmaz. Fiziksel kilit denemesi bu küçük mesaj düzeltmesinden önce yapıldı; düzeltme sonrasında tam fiziksel kilit tekrarının yerine unit test ve güncel derlemenin bağlantı kontrolü raporlanır.

API karar kaydı (11 Kasım UTC): [CGGetOnlineDisplayList](https://developer.apple.com/documentation/coregraphics/cggetonlinedisplaylist(_:_:_:)) aktif, yansıtılan veya uyuyan çevrimiçi ekranları döndürür (macOS 10.2+); bu yüzden yalnızca listeye bakarak drawable/piksel güvenliği garantisi verilmez. Tam belge ve kurulu SDK C imzası okundu. [Task.checkCancellation](https://developer.apple.com/documentation/swift/task/checkcancellation()) iptal halinde CancellationError atar (macOS 10.15+); mevcut macOS 14 minimum hedefte kullanılabilir. Kaynaklar güncel resmi belgeden okunmuştur. SDK/hedef sürüm veya kilit bildirimlerinin destek sözleşmesi değiştirilmedi; özel kilit bildirimleri hâlâ doğrulanmış bir güvenlik sınırı sayılmaz.

Gerçek uyku/uyanma ve izin geri çekme açık kalır; bu tek kilit testi tüm sistem olaylarının kabulü değildir.

Düzeltme sonrası doğrulama: imzalı Mac Release derlemesi, yeni başlangıç/iptal regresyonu dahil normal Swift test paketi ve sekiz gerçek yerel medya/hata senaryosu geçti (`build/video-check-umqon99g`). Opt-in fiziksel/hardware testler normal unit paketin parçası sayılmadı; medya senaryoları ayrı gerçek donanım encoder yolunu kullandı. Güncel GUI gerçek Windows'a yeniden bağlandı; aktif durumda hata metni yoktu, 17 sn / 49 kodlanan kareyle açık düğme durdurması sonrası bağlantıya hazır duruma döndü. Bu son kısa GUI koşusunda Windows ACK sayacı ayrı okunmadı. Son public ekran kümesi yeniden `[1]` olarak kontrol edildi (`build/paired-lock-updated-final-displays.jsonl`). Windows kaynakları değişmedi; yeni Windows CI veya Windows güncellemesi gerekmedi.
