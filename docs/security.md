# Güvenlik ve gizlilik

Durum: gereksinimler ve tasarım sınırları. Yerel yakalama/kodlama ve 0.1.4 ayrı video deneyi vardır; görüntü dosyaya yazılmaz. Video yalnızca eşleştirilmiş mTLS alıcı hazır olduktan sonra gönderilir. Pin ve platform trust değerlendirmeli süreli TLS tanılaması vardır; sınırlı video taşıma kodu eklenmiştir; gerçek Windows decoder ve günlük kullanım kabulü açık kalır.

## Korunacak veriler ve tehditler

Sanal ekrandaki içerik, cihaz kimlikleri ve uzun ömürlü anahtarlar korunur. Aynı yerel ağ güvenilir kabul edilmez. Yetkisiz alıcı, araya giren ağ cihazı, yanlış IP'ye bağlantı ve bozuk/büyük veri gönderen eş olası tehditlerdir. Ele geçirilmiş işletim sistemi veya ekranın fiziksel olarak başkalarınca görülmesi bu uygulamayla çözülemez.

## Bağımlılık ve çalışma sınırı

Uygulama Apple/Microsoft sistem framework'leriyle geliştirilir. Harici WebRTC, Electron, WebView2, üçüncü taraf NuGet/Swift paketi, bulut, telemetri, reklam ve harici sunucu eklenmez. Derleme araçlarının resmi SDK bileşenleri indirmesi, uygulamanın kullanıcı verisini internete göndermesiyle aynı şey değildir.

Yerel IP aralığı kontrolü tek başına güvenlik değildir. Yalnızca eşleştirilmiş alıcı oturum açabilir. UPnP, otomatik port açma ve yönlendiricide dış erişim kurulmaz. Dinleyici yalnızca kullanıcı bağlantıyı başlatınca açılır; uygun yerel arayüz seçilir. Windows güvenlik duvarı gerekiyorsa uygulama/port ve özel ağ kapsamıyla sınırlandırılır.

## Eşleştirme ve TLS

- Şifreleme işletim sisteminin TLS uygulamasına bırakılır; özel şifreleme algoritması yazılmaz.
- İlk cihaz güveni otomatik TOFU kabulüyle sessiz kurulmaz. Kullanıcı iki cihazın kimliğini doğrular. 0.1.3 sürümünde iki cihazın SHA-256 parmak izi ayrı ayrı karşılaştırılıp onaylanır.
- Görüntüden önce Windows kimliği de Mac'te açıkça yetkilendirilir. Karşılıklı kimlik doğrulama/mTLS ve sertifika kaydı uygulanmış; kayıtlı kimliklerle gerçek Mac–Windows bağlantısı doğrulanmıştır.
- Kısa PIN kullanılacaksa PIN'i doğrudan TLS anahtarı veya tahmine açık token yapma. Standart, incelenmiş yöntem bulunmadan özel PIN protokolü tasarlama. İlk sürümde manuel kimlik onayı daha uygundur.
- Sertifika doğrulamasını her zaman true döndüren callback kullanma. Yerel self-signed kimlik için platformun trust/pinning mekanizmasıyla tam olarak kaydedilmiş kimliği doğrula; değişen kimlikte bağlantıyı reddet ve yeniden onay iste.
- Parola, token veya kimlik bilgisi düz metin ağ üzerinden taşınmaz. Kimlikler Keychain ve Windows'ta DPAPI veya uygun sertifika/anahtar deposunda tutulur; repoya/loga yazılmaz.
- Eşleştirme kaldırılabilmeli; güven kaydı silinince eski cihaz erişememeli. Yeniden bağlantı yalnızca kayıtlı ve yeniden doğrulanan kimliğe yapılır.

0.1.3 manuel iki taraflı pin onayı, kalıcı kimlik ve mTLS tanılaması uygulanmıştır; [güncel yöntem ve kabul sınırları](pairing.md). 0.1.4 sınırlı video protokolü eklenmiştir; gerçek Windows video/decoder kabulü henüz tamamlanmadı.

## Protokolün savunmaları

TLS mesaj sınırları sağlamaz. Uygulama çerçevelemesinde sürüm, mesaj tipi ve uzunluk alanı gerekir. 0.1.4 wire format, endian, SPS/PPS ve H.264 paketleme sözleşmesi [video kaydındadır](video-stream.md).

Gövde tahsisinden önce boyut kontrol edilir. Başlık, video frame, bağlantı sayısı, çözünürlük/FPS, kuyruk ve zaman aşımı sınırları açık olur. Parçalı okuma, kapanan bağlantı, taşan uzunluk hesabı, bilinmeyen mesaj ve desteklenmeyen codec reddedilir. Yetkilendirme öncesinde video verisi kabul edilmez. Ayrıştırıcıya sınır ve bozuk veri testleri yazılır.

## İzinler ve yaşam döngüsü

Ekran kaydı iznini kullanıcı menüdeki açık izin eylemiyle ister. Preflight izni yoksa deney başlatılmaz; TCC veritabanı veya sistem güvenlik ayarı kodla değiştirilmez. Gerçek ekran yanlışlıkla seçilmez; sanal ekran kimliği doğrulanmadan capture başlatılmaz. Yerel ağ izinleri ve açıklamaları hedef OS/SDK ve erişim yöntemine göre eklenip denenir. Henüz kullanılmayan izinler başlangıç iskeletine eklenmez.

İlk sürüm uzaktan giriş göndermediği için Accessibility izni ve Windows giriş enjeksiyonu gerekmez. Yönetici yetkisi ve sistem servisi de varsayılan gereksinim değildir.

Mac kilitlendiğinde aktarım durdurulmalı; açılışta kimliği doğrulanmış oturum ve izin durumu yeniden kontrol edilmeli. Uyku, izin iptali ve uygulama çıkışı güvenli duruşla sonuçlanır. Crash sonrası kalıntı davranışı deneyle doğrulanır.

Varsayılan loglarda ekran görüntüsü, anahtar, token, sertifika özel anahtarı veya ayrıntılı kullanıcı içeriği bulunmaz. Tanılama yereldir ve sınırlıdır. Üretim kullanımı için kararlı imza/uygulama kimliği gerekir; ad-hoc geliştirme paketi buna eşdeğer değildir.

Normal arayüzde yerel deney 30 saniyelik kullanıcı eylemiyle çalışır; açık geliştirici bayrağıyla süre en fazla 1800 saniyedir. Üretim sürümündeki “alıcı yokken yakalama yok” kuralının tanılama amaçlı, açıkça başlatılan istisnasıdır. Uzun deneyde Mac kilitli gözlenmesine rağmen kaynaklar tamamen kapanmadı; bildirim işleyicisinin süreç içi testi gerçek kilit kabulünü sağlamaz. Gerçek kilitte tam kapanış, uyku/uyanma ve izin iptali doğrulanmadan sürekli kullanıma hazır kabul edilmez. Ayrıntı: [kararlılık kaydı](stability-validation.md).


Bu makinede geliştirme imzası Apple Development sertifikasıyla atılır. Sertifika bulunmazsa ad-hoc fallback uyarılır; bu durumda izin kimliği kararlılığı garanti edilmez. İzin kaydı yenilenirken yalnızca System Settings UI kullanıldı ve Touch ID doğrulamasını kullanıcı tamamladı. TCC veritabanına, güvenlik korumalarına veya başka uygulamaların izinlerine müdahale edilmedi.

Otomatik yakalama testi açık --validate-capture bayrağı olmadan çalışmaz. Test kendi ürettiği hareketli pencereyi sanal ekrana koyar; yalnızca sayısal rapor stdout'a gider. Kaynak kodu ve belgeler dışındaki sertifika/anahtar, ekran verisi, stdout/ölçüm ham dosyaları Git'e yüklenmez.


Kilit/uyku işleyicisinin ilk düzeltmesi eklendi; otomatik yeniden başlatma yoktur. Dağıtılmış kilit bildirimleri garantili veya authenticated API değildir; gerçek kilit kabulü ve başlangıçta kilitli oturum sınırı [yaşam döngüsü kaydında](session-lifecycle.md) açık tutulur.


## TLS tanılama istisnası

Eski tek taraflı geliştirici dinleyicisi yalnızca sabit dört bayt cevap verir; istemci yetkilendirmesi veya görüntü oturumu açmaz. 0.1.3 normal Windows arayüzü sadece kayıtlı Mac kimliğini mTLS ile doğrulayan dinleyiciyi açar. Mac tam alıcı sertifika pinini ve SSL trust politikasını doğrular. Geçici kimlik, kullanıcı anahtar deposu ve sınırlar [TLS kaydında](tls-probe.md). Bu kod yolu karşılıklı güven/oturum yetkilendirmesi tamamlanmadan video taşıyamaz.

0.1.4 video başlangıcı mTLS’ye ek olarak sabit profil/decoder hazır cevabı ister. Boyut tahsisten önce kontrol edilir; sıra/zaman/SPS/PPS/IDR ve onay sırası zorunludur. Tek kredi, 2 MiB access unit ve onay deadline’ı uygulanır. Tanılama komutu loopback dışında açık pinle üretim eş kaydını atlayamaz. [Sözleşme ve kabul sınırları](video-stream.md).


## 3 Aralık — ayrı tarayıcı prototipi

Yalnız açık `--browser-experiment` komutu yerel tarayıcı prototipini başlatır; normal başlangıç ve native mTLS eşleştirmesi değişmez. Loopback dışında TLS zorunludur, rastgele oturum capability’si ve Origin doğrulanır; decoder-ready olmadan capture yoktur. Kalıcı tarayıcı güveni uygulanmadı. Kullanıcı sertifika kurdurma akışını reddetti; hiçbir root trust değişikliği yapılmadı. Ürün için dış alan adı/sertifika hizmeti veya WebRTC eklenmedi. Gerçek durum, tehdit sınırları ve doğrulama [tarayıcı deneyindedir](browser-experiment.md).


## 3 Aralık — kullanıcı onaylı güvenilen LAN WebRTC modu

Kullanıcı, alan adı/hosting/sertifika kurulumu olmadan yalnız yerel ağda kullanım istedi ve HTTP bootstrap'ın aktif ağ müdahalesine karşı tam kimlik doğrulaması sağlamadığı sınırı konuşulduktan sonra uygulanmasını onayladı. Bu nedenle günlük browser seçeneğinde HTTP/WS bootstrap'a izin verilir; video DTLS-SRTP, gösterim ACK kanalı DTLS/SCTP ile şifrelidir. Bu istisna native uygulamalı pinli mTLS bağlantısına uygulanmaz. UI uygulamalı bağlantının daha güvenli olduğunu açıklar.

Her dinlemede yenilenen altı haneli kod ve Origin kontrolü, beş deneme, Mac'te açık onay ve tek alıcı vardır. Kod şifreleme anahtarı değildir. Onay işleyicisi yoksa RTC başlamaz. Public/named SDP candidate hedefleri süzülür, seçilen peer yalnız yerel IPv4 olabilir. STUN/TURN/UPnP veya kalıcı browser trust kaydı yoktur. Kullanıcıya root sertifikası veya güvenlik bayrağı kurdurulmaz. Kaynak, crypto bağımlılıkları, bounds, gerçek kabul ve eksikler [WebRTC köprü kaydındadır](../browser-rtc/README.md).
