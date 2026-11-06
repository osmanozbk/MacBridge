# TLS bağlantı deneyi — 6 Kasım 2026

Bu sürüm yalnızca bağlantı tanılamasıdır. Gerçek ekran, ses, komut veya kullanıcı verisi göndermez; karşılıklı cihaz yetkilendirmesi/eşleştirme tamamlanmış sayılmaz.

## Kullanım

Windows alıcısı 0.1.2'de yerel IPv4 seçilir ve TLS deneyi başlatılır. Seçilen tek IP'de TCP 54433 açılır; tüm arayüzlerde dinlenmez. En fazla 15 dakika, 16 bağlantı denemesi, aynı anda bir bağlantı ve her handshake için 5 saniye sınırı vardır. Durdur veya pencere kapanışı iptal ister. Firewall kuralı kodla eklenmez; Windows sorarsa yalnızca kullanılan özel ağ kapsamında izin kullanıcı tarafından değerlendirilir. Firewall kapatılmaz.

Windows ekrandaki SHA-256 sertifika parmak izi güvenilir bu sohbetten Mac'e aktarılır. Her dinleyici başlangıcında yeni sertifika/parmak izi üretilir. İlk güven sessiz TOFU ile kurulmaz. Bu geçici tanılama kimliği kalıcı eşleştirme kaydı değildir.

Mac geliştirici modu:

```sh
open -W -n -a "$PWD/build/MacBridge.app" --stdout "$PWD/build/receiver-probe.jsonl" --args --probe-receiver --host=ALICI_YEREL_IPV4 --fingerprint=64_HEX_KARAKTER
```

Yer tutucular gerçek değerlerle değiştirilir. Yalnızca RFC1918 IPv4 veya test için loopback kabul edilir; varsayılan port 54433. Tam parmak izi eşleşmeden bağlantı onaylanmaz. Apple SecTrust ayrıca SSL hostname/IP politikasıyla değerlendirilir; yalnızca bu bağlantıya ait tam eşleşen sertifika anchor olarak verilir. Sistemin trusted-root deposu değiştirilmez, ağdan issuer indirme kapalıdır. TLS minimum 1.2. Beklenen yanıt tam dört bayt MBP1; tampon üst sınırı 4 bayt ve tüm deney 10 saniyeyle sınırlıdır. Başarı/başarısızlık JSON'dan okunur; uygulama sonra çıkar. Ekran oturumu oluşturulmaz.

Mac'te NSLocalNetworkUsageDescription eklendi. OS yerel ağ izni isterse kullanıcı görür; TCC veritabanı değiştirilmez. İzin sonrası gerekirse deney yeniden çalıştırılır.

## Kimlik ve kapsam

Windows BCL CertificateRequest ile ECDSA P-256/SHA-256 self-signed kimlik üretir; SAN sabit yerel DNS adı ve seçilen IP, kullanım serverAuth/digitalSignature, süre bir gündür. Windows Schannel ephemeral private key sorununa karşı bellekteki PFX, UserKeySet ile yüklenir; PersistKeySet/Exportable veya makine deposu kullanılmaz. PFX dosyası yazılmaz, import tamponu temizlenir. Windows kullanıcı anahtar deposunun normal süreç sonlandırması/çökme sonrası davranışı ayrıca gerçek cihazda doğrulanmalıdır; sıfır disk izi iddiası yoktur. Mac üzerindeki test sunucusu Schannel kullanmadığından üretilmiş anahtarı doğrudan kullanır.

Windows bu tanılama sırasında Mac istemci kimliğini doğrulamaz. Herhangi bir TLS istemcisi yalnızca sabit tanılama cevabını alabilir; yetkilendirilmiş ekran oturumu açamaz. Bu yolu video aktarımına dönüştürmeden önce iki cihazın kimliği, kalıcı güven kaydı/silme, framing/kuyruklar ve yaşam döngüsü tamamlanmalıdır. Özel şifreleme/PIN protokolü eklenmedi.

## Çalıştırılan doğrulama

- Windows win-x64 Release build/publish: 0 hata, 0 uyarı; WPF'nin yeni ağ arayüzü Windows'ta henüz görsel olarak doğrulanmadı.
- Swift seçenek testi: eksik/yanlış/Unicode parmak izi, yinelenen host, public IP, port 0 ve capture ile karışık mod reddedildi.
- `dotnet run --project tests/ReceiverProbeChecks/ReceiverProbeChecks.csproj -c Release`: özel IPv4 sınırları, gerçek şifreli sabit cevap ve yanlış parmak izi reddi geçti. Ek test paketi yok; ürünün sunucu kaynak dosyası doğrudan derlenir.
- Aynı imzalı gerçek Mac uygulamasının Network.framework yolu, yerel .NET sunucuya doğru pin ile passed=true, tek hanesi yanlış pin ile passed=false verdi. Test sunucusu kapatıldı.
- İmzalı Mac paketi codesign --verify --strict kontrolünden geçti.

Bu yerel karşılaştırmalar Windows Schannel veya iki fiziksel cihaz arasında başarılı bağlantı anlamına gelmez. Gerçek Windows cihazından yeni pin bekleniyor. Hostname/son kullanma tarihi olumsuz senaryoları ve kötü/eksik cevap/timeout için ayrı entegrasyon testleri henüz eklenmedi.

## Resmi kaynaklar

6 Kasım 2026'da okundu:

- [Apple yerel ağ TLS kimliği](https://developer.apple.com/documentation/network/creating-an-identity-for-local-network-tls): SAN, hostname/IP ve trust değerlendirmesi. Belgedeki örneğin yerine pin + her hata dalında tek completion kullanan fail-closed değerlendirme uygulandı. Public API'ler mevcut macOS 14 hedefinde derlendi; hedef yükseltilmedi.
- [Microsoft SslStream sorun giderme](https://learn.microsoft.com/en-us/dotnet/core/extensions/sslstream-troubleshooting): Windows Schannel ephemeral key sınırlaması.
- [X509KeyStorageFlags](https://learn.microsoft.com/en-us/dotnet/api/system.security.cryptography.x509certificates.x509keystorageflags?view=net-10.0): UserKeySet, PersistKeySet ve EphemeralKeySet ayrımı.
- [X509CertificateLoader](https://learn.microsoft.com/en-us/dotnet/api/system.security.cryptography.x509certificates.x509certificateloader.loadpkcs12?view=net-10.0): standart PFX yükleme; .NET 10 SDK ile derleme doğrulandı, preview API gerekmiyor.


## İlk gerçek ağ denemesi ve bekleme düzeltmesi

Mac uygulaması ilk gerçek hedef denemesinde Network is down döndürdü; TLS başarı sayılmadı. Aynı hedef portuna ayrı TCP kontrolü başarılıydı, Mac yerel rotası aktifti. Sistem Ayarları’nda MacBridge Local Network anahtarı açık görüldü; izin değiştirilmedi. Bu bulgular ağ/port erişimini gösterir, uygulama TLS başarısını kanıtlamaz.

NWConnection.waiting geçici durumu artık anında başarısızlık olarak sonuçlanmaz; mevcut tek bağlantı 10 saniyelik üst sınır içinde bekler. Hazır olduğunda eski bekleme hatası temizlenir. Failed durumunda veya son sürede bağlantı kapatılır. Sürekli yeniden deneme eklenmedi. Kullanıcı önceki 0.1.1 sürümünde iki dakikalık dinlemenin dolduğunu bildirdi; yeniden başlatılmış dinleyicinin yeni parmak izi olmadan gerçek TLS testi tamamlanmış sayılmaz. Düzeltme Release olarak derlendi ve aynı kimlikle imzalandı.


## Mac tarafı yerel tanılama tamamlaması

Kullanıcı Windows çalışmalarına ara verip Mac tarafının hazırlanmasını istedi. Bu bölümde gerçek Windows cihazına yeni bağlantı yapılmadı; Windows kaynaklarına/süresine dokunulmadı.

- Doğrulama hatası yalnızca NWConnection.failed yolunda değil, receive/timeout dahil ortak sonuçlandırma yolunda korunur. Böylece generic SSL hatası özel pin/trust hatasının üstünü örtmez.
- Parmak izi uyuşmazlığı ile pin eşleştiği halde Apple SSL trust politikasının reddi ayrı mesajlardır. Sertifika/özel anahtarın içeriği loga yazılmaz.
- Başarı için yalnızca dört bayt cevap yeterli değildir; aynı bağlantıda pin ve SecTrust değerlendirmesinin gerçekten başarılı olması şarttır.
- Tek seferlik tanılamada TLS session resumption kapatıldı; her denemede yeni sertifika doğrulaması istenir. Bunun önceki gerçek cihaz hatasının kesin nedeni olduğu iddia edilmez. [Resmi API](https://developer.apple.com/documentation/security/sec_protocol_options_set_tls_resumption_enabled(_:_:)) 6 Kasım 2026'da okunmuştur; macOS 10.14+, mevcut 14 hedefinde derlenir.
- Asenkron deneme nesnesinin yaşamı sonuç dönene kadar açıkça korunur; callback ve süre sınırı aynı serial kuyruktadır.

Tekrarlanabilir Mac kontrolü:

```sh
sh scripts/build-macos.sh
python3 scripts/check-tls-probe.py
swift test --package-path macOS --configuration release --filter ReceiverProbeOptionsTests
```

Geliştirme kontrolü Python 3 ve .NET 10 SDK kullanır; bunlar Mac uygulamasının runtime bağımlılığı değildir. .NET test sunucusu yalnızca 127.0.0.1:54434 üzerinde açılır. Script kendi açtığı sunucu sürecini sonuçta kapatır; başka uygulamaları veya gerçek Windows hedefini etkilemez. Ham raporlar ignored build/tls-probe-check-* altındadır.

Son koşu: doğru pin PASS, yanlış pin PASS (beklenen açık uyuşmazlık hatası), ardından yeniden doğru pin PASS. Seçenek ayrıştırma testi geçti. Release derleme ve codesign --verify --strict geçti. Kontrol sonunda 54434 portunda dinleyici kalmadı. Gerçek Mac–Windows TLS bağlantısı hâlâ doğrulanmadı; kullanıcıdan haber bekleniyor.


## Windows 0.1.2 — 15 dakika ve kontrollü kapanış

Kullanıcı iki platformun da buradan geliştirilmesini ve Windows'ta pull ile denenmesini istedi. Windows süresi tek ListenDuration sabitinden 15 dakikaya alındı; UI hazır metni aynı değeri kullanır. 5 saniyelik handshake, 16 deneme ve tek aktif bağlantı korunur. Sertifika doğrulaması veya erişim kapsamı gevşetilmedi.

MainWindow normal Closing olayında kapanışı geçici iptal eder, sunucu task'ını iptal edip temizliğini bekler ve Close'u Dispatcher'a kuyruğa alır. Böylece await senkron tamamlansa bile Closing içinden tekrar Close çağrılmaz. Önceki denemeye ait gecikmiş Progress bildirimi yeni kimliği ezemez; yalnızca güncel CancellationTokenSource'a ait bildirim gösterilir. Durdur aynı iptal/temizlik akışını kullanır. Manuel adres yenileme yalnızca dinleyici kapalıyken çalışır.

Kaynaklar 6 Kasım 2026'da kontrol edildi: [Window.Closing](https://learn.microsoft.com/en-us/dotnet/api/system.windows.window.closing?view=windowsdesktop-10.0) iptal edilebilir; Closing içinden Close çağrısı yasaktır, shutdown/logoff farklı davranır. [AcceptTcpClientAsync(CancellationToken)](https://learn.microsoft.com/en-us/dotnet/api/system.net.sockets.tcplistener.accepttcpclientasync?view=net-10.0) iptal edilebilir kabul sunar. Yeni paket halen .NET 10 kullanır; preview API veya yeni paket eklenmedi.

Yerel .NET kontrolüne iptal, portun bırakılması ve aynı portta yeni sertifikayla yeniden başlatma eklendi. Bunlar UI/Schannel testleri değildir; gerçek Windows kapanışı ve adres yenileme kullanıcı cihazında doğrulanmalıdır. Yeni laptop IP'si verilene kadar gerçek hedefe bağlantı denenmedi.

Son 0.1.2 doğrulaması: win-x64 Release publish başarılı, uyarı/hata yok. .NET yerel kontrolü IP sınırları, şifreli cevap, yanlış pin, açık TCP istemcisiyle iptal, portu bırakma ve yeni kimlikle yeniden başlatma için PASS verdi. Mac imzalı uygulama yerel doğru/yanlış/yeniden doğru pin kontrolünde üç PASS verdi. ZIP bütünlüğü doğrulandı. 15 dakika boyunca gerçek süre bekleme ve yeni Windows UI kapanış/yenileme kontrolleri yapılmadı; Windows cihazında denenmelidir.


## Gerçek Mac → Windows laptop TLS sonucu — 6 Kasım 2026

Kullanıcı Windows laptopun Wi-Fi ile bağlı olduğunu, yeni yerel IPv4 adresini ve çalışan dinleyicinin SHA-256 parmak izini bu sohbet üzerinden bildirdi. Mac'in imzalı uygulaması yeni hedef 192.168.1.15:54433'e --probe-receiver ile bağlandı ve rapor {"passed":true,"type":"receiver-probe"} verdi. stderr boştu. Eski masaüstü hedefine ait başarısız denemeler bu sonuçla geriye dönük başarılı sayılmaz.

Bu başarı Mac'in kullanıcı tarafından bildirilen tam alıcı sertifika pinini ve Apple SSL trust politikasını kabul ettiğini, TLS üzerinden beklenen dört bayt MBP1 cevabını aldığını gösterir. Windows laptopun gerçek TLS sunucu yolu da bu koşuda çalıştı. Şifrelenmemiş fallback yapılmadı. Pin loga/belgeye kopyalanmadı, sistem trust deposu değiştirilmedi.

Ekran veya ses gönderilmedi; Mac sanal ekranı oluşturulmadı. Windows bu tanılamada Mac istemci kimliğini doğrulamaz: karşılıklı kimlik doğrulama, kalıcı eşleştirme, video framing/decoder ve uçtan uca gecikme/enerji kabulü açık kalır. Kullanıcının bildirmediği Windows sürümü/GPU/ölçek varsayılmadı. Tam TLS sürümü raporda kaydedilmedi; istemci/sunucu yapılandırması en az TLS 1.2 ister.


## 0.1.3 — karşılıklı doğrulama

Önceki bölümler tek taraflı tanılamanın tarihçesidir. Normal Windows düğmesi artık kalıcı kimlik ve onaylanan Mac sertifikasıyla mTLS çalıştırır; her dinleme başlangıcında pin değişmez. Yeni güven modeli, açık kalan gerçek cihaz kontrolleri ve komutlar [eşleştirme kaydındadır](pairing.md). Görüntü aktarımı henüz yoktur.
