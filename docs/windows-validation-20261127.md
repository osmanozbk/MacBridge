# Gerçek Ethernet alıcısı — 27 Kasım 2026

## Ortam ve kapsam

MacBook Air M4 / 16 GiB, macOS 27.2.1, Xcode 27.2 / Swift 6.4.2, Mac 0.1.8. Kaynak/belge HEAD'i `cf248e4`; bu commit yalnız belge değişikliğidir, üretim kodu `c25cc22` ile aynıdır. Windows kullanıcının pull/run sonrası açtığı kayıtlı masaüstüdür. Windows HEAD'i/GPU modeli/sürücü/RAM çıktısı ayrıca alınmadı; bu alanlar varsayılmaz. Kullanıcı Ethernet bağlantısını doğruladı.

Kayıtlı `MacBridge-DESKTOP-V6L85SV` normal Ekran ekle keşfinde bulundu. Servis çözümlemesinde güncel yerel adres 192.168.1.3:54433, video modu ve kayıtlı kimlikle eşleşen pin görüldü. IP/parmak izi kullanıcı tarafından taşınmadı; kalıcı güven kaydı değiştirilmedi. İlk normal arayüz oturumu kod istemeden kuruldu; yaklaşık 22 sn sonra Aktarımı durdur ile kapandı, sanal ekran kaldırıldı. Bu ilk boş masaüstü koşusu FPS ölçümü değildir.

Mac AC bağlı / %80 / şarj olmuyor. Parlaklık, arka plan işleri ve ortam sıcaklığı kontrollü sabitlenmedi. İşlev/kararlılık ve sayısal kaynak kaydıdır; pil veya sürümler arası optimizasyon kabulü değildir.

## Ön kontrol — 30 saniye

İmzalı uygulama ayrı raporlu `--stream-paired --host=192.168.1.3 --fps=60 --seconds=30` ile çalıştırıldı. 1080p, SDR NV12, hardware-required H.264, 12 Mbit/s hedef; mevcut kuyruk/kredi ve timeout sınırları değişmedi. Sadece uygulamanın hareketli sentetik şeridi gönderildi.

| Ölçüm | Sonuç |
| --- | ---: |
| Mac kodlanan / alıcı onayı | 1599 / 1599 |
| Kullanıcının Windows Gelen / Gösterilen sonucu | 1599 / 1599 |
| Mac onaylanan kadans | 53,03 FPS |
| ACK ort / maks | 5,16 / 130,32 ms |
| Encoder ort / maks | 7,63 / 73,81 ms |
| Windows decoder ort / maks | 0,64 / 34,16 ms |
| Windows decoder kuyruğu | 0,04 ms |
| Windows TLS onay yazımı | 0,05 ms |
| Tepe encoder işlemde / kapanışta işlemde | 1 / 0 |

`passed=true`, `restoredDisplay=true`, hatalı frame 0. Kullanıcı beyaz şeridi gördüğünü doğruladı. Capture callback'i 1733, complete 1732, ağ kredisi reddi 211 ve son ham kare tekrar gönderimi 78; bu sayaçlar aynı olayı saymaz ve toplanarak kayıp yüzdesi verilmez. Ağ kapısı, eski görüntüyü büyüyen kuyruğa koymak yerine mevcut sınırlı son ham kare yuvasını kullandı. ACK süresi iki yön ağ/TLS, zamanlama ve decoder/sunum gönderimini içerir; optik uçtan uca gecikme değildir. Windows Gösterilen sayacı da fiziksel monitördeki scan-out gecikmesini ölçmez.

Ham sayısal ön kayıt `/tmp/macbridge-win-preflight-20261127.jsonl` / `.stderr`; uzun test sonuç klasörüne kopyalanır. Görüntü dosyası üretilmedi.

## Uzun aktarım girişimi — 302 saniyede başarısız

`--stream-paired --host=192.168.1.3 --fps=60 --continuous-test --seconds=1800` çalıştı. **30 dakika tamamlanmadı.** Mac yaklaşık 302 sn'de “Windows kareyi zamanında onaylamadı; aktarım durduruldu” hatası verdi. `passed=false`, `manualStopRequested=false`; `restoredDisplay=true`, `inFlight=0`, tepe 1, hatalı girdi 0.

Mac 14767 kodlanan / 14766 onaylanan raporladı. Son başarılı onaya kadar yaklaşık 48.93 FPS; ACK ort 7.11 ms / maks 205.17 ms. Maksimum yalnızca başarıyla alınan onayları içerir; son onaysız karenin bekleme süresi veya ağ kuyruğu gecikmesi değildir. Encoder maks 26.36 ms.

Kullanıcının Windows ekran görüntüsünde **14767 gelen / 14764 gösterilen**, decoder 0,77 ms ort / 106,85 ms maks, decoder kuyruğu 0,06 ms, TLS onay yazımı 0,05 ms ort görülüyor. Windows son gönderilen kareyi almış; Mac son onayı kaydetmemiş. Gösterilen sayısı ile decoder girdisi/onay sayısı aynı aşama değildir; üç karenin gösterim farkı tek başına son ACK gecikmesinin nedeni sayılmaz. Eski Windows özeti son karenin ve en uzun TLS yazımının zamanını vermediği için decoder, ağ/TLS veya Mac callback zamanlaması arasında kesin neden seçilemiyor.

Kullanıcı başka bir pencerede olduğunu, döndüğünde bu son görüntüyü gördüğünü ve ekranın kararıp kararmadığını hatırlamadığını belirtti. Ekran/uyku durumu doğrulanmış değildir; 302 sn süreden hareketle güç politikası kök neden ilan edilmez. Yeni tekrarda alıcının ön planda/ekran açık tutulması ayrıca belirtilecek.

İlk 120 sn sonrası 182.0 sn pencerede Mac CPU ort %18.98 (bir çekirdek=100), RSS 115.69→115.86 MiB, tepe 115.89 MiB. 120 sn physical footprint 122.84 MiB; sonraki iki örneğe ulaşılmadı. Paylaşılan WindowServer CPU ort %44.06; boşta baz çizgi olmadığından MacBridge'in ek maliyeti sayılmaz.

Dış araç Mac ve WindowServer CPU/RSS'ini saniyede bir örnekledi. Canvas çizimi ve tanılama sayaçları uygulama CPU'suna dahildir; Mac UI'sine dokunulmadı. Yalnız koşu için süreli caffeinate -i kullanıldı ve sonunda bırakıldı. Bu başarısız koşu uzun bellek veya enerji kabulüne alınmaz. Ham “ilk/son beş dakika” alanlarının ikisi de kısa 182 sn aynı pencereye düşer; bağımsız beş dakikalık trend diye sunulmaz. Kayıt: `build/windows-long-20261127-6a41lnl5` (git dışında).

## Son kare / timeout tanılaması

Kök neden henüz düzeltilmiş değildir. Tek başarısız kareyi ortalamalarda kaybetmemek için şu sınırlı kayıtlar eklendi:

- Mac, yalnız `collectTimings` açıkken ilk hatada bekleyen sıra/byte, bekleme süresi, timeout callback'inin planlanan ana göre gecikmesi ve aynı karenin yerel send completion durumunu tek snapshot olarak saklar. Close pending alanını temizlese de snapshot sonuç JSON'unda kalır. Geç gelen eski send callback'i yeni karenin tamamlanma kaydını değiştiremez.
- Windows decoder/ACK worker'ında sabit boyutlu toplam, maksimum ve son kare süreleri tutulur. Son kare sıra numarası ile son başarıyla yazılmış ACK sıra numarası ayrıdır; sıfır geçerli sıra değeridir. Kuyruk/decoder/TLS aşaması korunur. Kısmi hatada özet exception verisine eklenir ve dinleyicinin hata metninde korunur.
- Son yerel alım→ACK yazım süresi Windows'un tek Stopwatch saatinden gelir; iki cihazın saati çıkarılmaz. Mac send completion yerel stack tamamlamasıdır, Windows'a teslim kanıtı değildir. Tamamlanmamış aşamanın 0 değeri ölçülmüş sıfır gecikme sayılmaz; aşama/sıra bilgisiyle okunur.
- Paket biçimi, mTLS/pin kontrolü, ilk kare 2 sn / sonraki kare 250 ms ACK sınırı, kuyruklar, FPS ve bitrate değişmedi. Kare başına log/Task, sınırsız geçmiş, polling veya yeni runtime eklenmedi. Windows metni oturum sonunda/hatasında biçimlenir; Mac'in normal kullanıcı akışında ek kayıt kapalıdır.

Mac 37 kayıtlı Swift testi geçti (opt-in donanım/ekran/interop bu koşuda atlandı); yeni snapshot testi sıfır sıra, tamamlanmamış send ve zaman çıkarımında unsigned underflow sınırını kontrol eder. Güncel imzalı Release ile sekiz yerel medya/hata senaryosu geçti (`build/video-check-kqs70njf`): özellikle stall halinde timeout snapshot'ının close sonrasında kalması, doğru sıra ve yerel send durumunun korunması doğrulandı. C# timing testleri kısmi decode/yazım, bağımsız ortalama/maksimum ve kuyrukta hata aşamasını sınar. Gerçek localhost mTLS dinleyici testinde iç hata nedeni ile eklenen zamanlama snapshot’ının ilerleme mesajında birlikte korunması ve iptal/port temizliği geçti. WPF Mac çapraz derlemesi 0 uyarı/hata; yeni Windows gerçek çalıştırma kabulü henüz değildir.

Kaynak/karar kontrolü 27 Kasım UTC: [Apple NWConnection.SendCompletion](https://developer.apple.com/documentation/network/nwconnection/sendcompletion) callback'i stack işleme tamamlaması olarak tanımlar (macOS 10.14+, mevcut minimum 14 değişmedi). İlk eksik sembol URL'si 404 verdi; resmi üst sayfa Markdown ve DocC kullanılabilirliği alınıp okundu. [Microsoft Stopwatch.GetTimestamp](https://learn.microsoft.com/en-us/dotnet/api/system.diagnostics.stopwatch.gettimestamp?view=net-10.0) timer tick'i verir; [Frequency](https://learn.microsoft.com/en-us/dotnet/api/system.diagnostics.stopwatch.frequency?view=net-10.0) saniyedeki tick dönüşümünü tanımlar. Mevcut saatler yeniden kullanıldı, SDK/OS alt sınırı değiştirilmedi. [Windows güç sözleşmesi](https://learn.microsoft.com/en-us/windows/win32/api/winbase/nf-winbase-setthreadexecutionstate) araştırıldı; bu tanılama yamasında güç davranışı değiştirilmedi ve güç hipotezi doğrulanmış sayılmadı.

## Bağlantı döngüleri

Henüz tamamlanmadı. Alıcının dinleme başına 16 toplam bağlantı denemesi sınırı korunur; 20 döngü testi için iki grup arasında alıcı kullanıcı tarafından yeniden başlatılır. Bu sınırı testi geçirmek için kaldırmak veya kuyrukları büyütmek planlanmaz. Aynı Mac sürecinde yeniden bağlantı/temizlik kontrolü ve kaynak örnekleri ayrı kaydedilecek. Yeni süreç başlatılan bir döngü, aynı süreçte sızıntı kabulü yerine sayılmaz.

## Açık kapsam

Gerçek optik gecikme, renk/metin netliği, Windows GPU doğrulaması, Windows süreç bellek eğilimi, kontrollü enerji/pil, izin/uyku, kimliği unutma ve temiz kurulum ayrı kalır. [Güncel iş planı](work-plan.md) bu sınırları korur.
