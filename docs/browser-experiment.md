> **İPTAL / ARŞİV — 3 Aralık 2026:** Kullanıcı tarayıcı yolunu kararsızlık ve Mac'te daha fazla ısınma hissetmesi nedeniyle iptal etti. Isınma kontrollü enerji ölçümü değildir. Bu dal kabul edilmiş ürün sürümü değildir; çalışma sürümü native main'e geri alınır. Yeni tarayıcı geliştirmesi/testi kullanıcı yeniden istemedikçe sürdürülmez.

# Tarayıcı alıcısı deneyi — 3 Aralık 2026

## Güncel durum: ücretsiz yerel WebRTC modu

Son kullanıcı kararı alan adı, dış hizmet veya sertifika kurulumu olmadan güvenilen LAN'da çalışmaktır. Bu karar uygulandı. Mac ana ekranında **Uygulama ile / Tarayıcı ile** seçimi vardır. Uygulama seçimi mevcut native mTLS alıcısını, Tarayıcı seçimi yerel HTTP/WS bootstrap + WebRTC video yolunu kullanır. Tarayıcı kartında uygulamalı bağlantının daha güvenli olduğu kısa bir notla belirtilir. Otomatik dinleme yoktur; kullanıcı Bağlantı oluştur'a basar, diğer cihazda URL'yi açar ve Mac'te isteği onaylar.

Tarayıcı, H.264'ü kendi video oynatıcısında çözer. Mevcut donanım encoder'ı korunur; WebRTC için Baseline profili seçilir. Native Windows profili değişmez. WebCodecs/HTTPS prototipi aşağıda tarihçe olarak korunur; ücretsiz LAN yolunda WebCodecs kullanılmaz. Yeni native bileşen ve kapsamı [browser-rtc/README.md](../browser-rtc/README.md) dosyasındadır.

URL altı haneli oturum kodu içerir. Kod WS Origin ile birlikte denetlenir; en fazla beş bağlantı denemesi, tek alıcı ve Mac'te onay vardır. Kod, ICE/DTLS/SRTP anahtarı olarak kullanılmaz. HTTP bootstrap aktif ağ müdahalesine karşı korunmuş sayılmaz; bu mod yalnız güvenilen LAN içindir. Domain, hosting, hesap, STUN/TURN veya sertifika kurulumu yoktur. Video ve ACK kanalı standart WebRTC ile şifrelidir. Yanıt SDP'sinin public/isimli ICE hedefleri çıkarılır; gelen yerel peer adresi de doğrulanır.

Son uygulanan browser ACK politikası 5 saniyelik gösterim toleransıdır. Bu süre boyunca yalnız tek kare beklenir; kaynak kuyruğu büyütülmez. İlk uygulamada decoder ACK'i için kullanılan 250 ms sınırı browser sunum callback'inde de kullanılıyordu; Mac arayüzünde kare onayı zaman aşımı görüldü. Browser compositor/UI duraklamaları için ayrıldı. Bu değişikliğin Windows'ta uzun kararlılığı henüz kabul edilmedi. Günlük modda toplam süre kotası yoktur; CLI `--browser-seconds` yalnız açık deney süresidir. Sekme gizlenince bağlantı kapatılır. Kullanıcı Windows laptopta bir süre bağlandığını, sonra durduğunu bildirdi; bu koşunun kesin kopma nedeni kayıtla eşleştirilemedi. Bu turdaki uygulama yeniden açmaları da eski URL'leri kapatmıştır.

### Gerçek doğrulama — WebRTC

- İmzalı Mac Release ve normal Swift testleri geçti. Son koşuda 45 kayıtlı testle geçti; opt-in donanım/sistem olayları bu sayıya dahil olup atlanabilir. HTTP/LAN yetkilendirme, kısa kod kapsamı, SDP hedef süzme, native bağlantı ile browser dinleyicisinin çakışmaması ve gerçek loopback WS'de Mac reddinin video-ready/kare rezervasyonu üretmemesi sınanır. CLI deneyiyle günlük panelin aynı süreçte ikinci bir dinleyici açması ortak rezervasyonla engellendi.
- İlk v0.23.2 işlev koşusu: 12 saniyede 347 kodlanan / 347 onaylanan, hata yok, sanal ekran kaldırıldı. Paket için v0.25.0'a geçildi.
- v0.25.0, iki worker ve 64 KiB SCTP tamponlarıyla ara 20 saniyelik sentetik koşu: 456 kodlanan / 455 onaylanan, error=null, restoredDisplay=true. Son kare açık durdurma anında bekliyordu. Bu koşu son 5 saniyelik ACK politikası eklenmeden öncedir. Yaklaşık 22,8 onay/saniye 50–60 hedefinin altındadır; aynı Mac'te uygulama içi browser/compositor koşusudur ve Windows performansı olarak sunulmaz. FPS'i artırmak için kredi penceresi büyütülmedi.
- Son ana ekranda Uygulama ile / Tarayıcı ile seçimi ve daha güvenli uygulamalı bağlantı notu gerçek pencere/AX ekranında incelendi; kısa URL oluşturuldu. Normal Mac paneli kısa URL üretti; aynı Mac'in Chromium tarayıcısında gerçek sanal masaüstü görüntüsü ekran görüntüsüyle görüldü. Bu, ayrı Windows cihazı kabulü değildir.
- Üç native create/gather/destroy döngüsü geçti; peer silme/yeniden açma ve callback temizliği denendi. Native bridge yaklaşık 6,23 MB dosyadır; bunun RAM/enerji kazancı olduğu iddia edilmez. Harici runtime dylib bağımlılığı ve OpenSSL sembol sızıntısı yoktur (yalnız beş MBRTC export'u).
- Kullanıcının Windows laptopta kısa bağlantı bildirimi vardır; güncel paket için kesintisiz kabul, FPS, netlik, gerçek decoder/GPU ve izin/uyku/kilit olaylarının browser hattındaki fiziksel testleri açık kalır.

CPU/RAM/pil karşılaştırması yapılmadı. docs/performance.md karşılaştırma yöntemi geçerlidir; kısa aynı-Mac koşuları enerji veya karşılaştırmalı optimizasyon sonucu sayılmaz. İlk öncelik bounded kaynaklar, donanım kodlama ve durgun içerikte gereksiz üretimin azaltılmasıdır. Normal sayfada tanılama sayacı gizlidir; açık developer bayrağında görülebilir.

Apple Native App Builder rehberi kullanıldı. Apple fetch script'i DNS hatası verdi; resmi NWListener ve HIG Alerts Markdown kaynakları web aracıyla incelendi (3 Aralık 2026). Native onay başlangıçta alert olarak denendi; son UI isteği panel içinde Bağlan/Reddet eylemleriyle gösterir. SDK/Xcode 27.2, Swift 6.4.2 ve ana macOS 14 hedefi korunur. Statik OpenSSL derlemesinden dolayı yalnız WebRTC preview modülü macOS 26+ ile sınırlandı; eski OS üzerinde çalışır iddiası yoktur.

---

## Önceki WebCodecs prototipi (tarihçe)

## Durum ve geri dönüş

Bu özellik bir geliştirme prototipidir; günlük arayüzde açılmaz ve ürün bağlantısı olarak tamamlanmış değildir. Native Windows alıcısı korunur. Ana öncelik Mac kaynak maliyetidir; WebCodecs yolunun en düşük enerji tüketimine sahip olduğu henüz ölçülmedi.

- Başlangıç sürümü: `d7caf5b`, native Liquid Glass arayüzü.
- Dönüş etiketi: `checkpoint/native-before-browser-20261203`.
- Deney dalı: `codex/browser-receiver-experiment`; `main` bu deneye taşınmadı.
- Temiz çalışma ağacında `git switch main` ile native kaynağa dönülür; ardından `sh scripts/build-macos.sh` ile yeniden derlenir. Etiketi bağımsız incelemek için `git switch --detach checkpoint/native-before-browser-20261203` kullanılabilir. Paylaşılan geçmiş için `reset --hard` gerekmez.

## Uygulanan yol

Mac sanal ikinci ekranı → mevcut ScreenCaptureKit/NV12 yakalama → donanım-required VideoToolbox H.264 → Network.framework WebSocket → tarayıcı Worker'ında WebCodecs VideoDecoder → OffscreenCanvas.

Yeniden kodlama, JPEG/MJPEG, üçüncü taraf runtime, WebRTC paketi, bulut veya telemetri eklenmedi. İlk destek hedefi güncel Chrome/Edge'dir; diğer tarayıcı/codec ve GPU desteği garanti edilmez. Donanım decoder tercihi tarayıcıya bir ipucudur; gerçek donanım kullanımı ölçülmedi.

`VideoFrameSink` encoder'ın mevcut tek karelik kredi sözleşmesini iki somut taşıma arasında paylaşır. Windows VideoLink'in TLS/pin/ACK mantığı değiştirilmedi. BrowserVideoLink yalnız tek doğrulanmış tarayıcıya ve tek bekleyen kodlanmış kareye izin verir. ACK decoder çıktısı çizim komutuna verildikten sonra gönderilir; fiziksel panelde gösterim veya uçtan uca gecikme kanıtı değildir. Ham yüzeyin mevcut en güncel tek bekleme alanı kullanılır; bağımlı kodlanmış kareler rastgele atılmaz. Her kareye Task/ek dispatch işi, sürekli tarama veya yeni ölçüm polling'i eklenmedi. Mevcut yakalama oturumu denetimi korunur.

Tarayıcı canvas boyutu yalnız çözünürlük değişince güncellenir; kare başına yeniden tahsis edilmez. VideoFrame her çıktı sonunda kapatılır. Tarayıcı sekmesi gizlenince, sayfadan çıkınca veya bağlantıyı kesince alım bırakılır. Yeni bağlantı otomatik kurulmaz. Native kilit/uyku/yapılandırma olayları BrowserVideoLink'i de kapatır; bu dalların gerçek tarayıcıyla sistem olayı kabulü henüz yapılmadı.

## Erişim sınırı

- Normal uygulama açılışı dinleyici oluşturmaz. Yalnız `--browser-experiment` açık geliştirici komutu etkinleştirir.
- Varsayılan yalnız `127.0.0.1` üzerinde HTTP/WS'dir. LAN'da şifresiz aktarım yoktur. `--browser-tls` olmadan private LAN adresine bağlama reddedilir; wildcard/public bind adresi kabul edilmez.
- Sayfa ve video için iki bitişik port kullanılır (8780/8781). İkinci portu tarayıcı sayfası otomatik alır. Bu ilk prototipte tek porta birleştirme yapılmadı.
- Her oturum 256 bit rastgele capability URL kullanır. Anahtar URL fragment'inden alınır, sayfa geçmişindeki URL'den kaldırılır ve WebSocket subprotocol başlığında taşınır. Sayfa kaynaklarına gömülmez. Bu URL gizlidir; stdout ham dosyaları paylaşılmaz. HTTP referer, cache ve CSP kısıtları uygulanır.
- Origin ve token birlikte doğrulanır. Hatalı el sıkışması yakalama başlatmaz veya geçerli oturumu tüketmez. El sıkışması kabulüne ek olarak decoder-ready mesajı gelmeden sanal ekran/yakalama açılmaz. URL'yi elinde tutan kişi oturuma erişebilir; bu prototip ayrıca Mac'te bir onay sheet'i veya kalıcı tarayıcı eşleştirmesi uygulamaz.
- Gelen WS mesajı en fazla 12 bayttır; hazır mesajı veya tam sıradaki ACK gerekir. İlk kare ACK sınırı 2 saniye, devamı 250 ms'dir. Zaman aşımı kaynağı yeniden kullanılır; gecikmiş eski timer olayı güncel pending/deadline ile yeniden kontrol edilir.
- HTTP başlığı en fazla 8 KiB, eşzamanlı en fazla 8 HTTP isteğidir; Host/GET/sabit kaynak yolu doğrulanır, 5 saniyede kapanır. Başlatma ve decoder-ready geçişi 10 saniyeyle sınırlıdır. Deney dinleyicisinde 64 HTTP/16 WS bağlantı denemesi sınırı vardır. Bunlar günlük Windows alıcısının limitleri değildir.
- Toplam video süresi varsayılan sınırsızdır. `--browser-seconds=1...1800` yalnız açık geliştirici koşusuna süre koyar.

HTTPS için açıkça verilen DER sertifika ve PKCS#1 RSA özel anahtarı sistem Security API'leriyle bellekte eşleştirilir. Dosyalar boyutla sınırlanır; özel anahtar grup/diğer kullanıcılara açık olamaz. Keychain, root trust veya Windows eşleştirmesi değiştirilmez. PKCS#12 import denemesi bu ortamda kimlik aşamasında beklediği için bırakıldı; geçerli yol SecKeyCreateWithData + SecIdentityCreate'dir. macOS 14 hedefi ve mevcut Xcode/SDK 27.2, Swift 6.4.2 değişmedi.

## Yerel geliştirici çalıştırması

Önce normal MacBridge'den çıkılır:

```sh
sh scripts/build-macos.sh
open -n -W --stdout /tmp/macbridge-browser.log --stderr /tmp/macbridge-browser-error.log \
  build/MacBridge.app --args --browser-experiment --browser-seconds=12
```

Başka Terminal'de yalnız yerel logdan capability URL alınır (`cat /tmp/macbridge-browser.log`) ve aynı Mac'in tarayıcısında açılır. Uygulama normal macOS açılışıyla çalıştırılmalıdır: bu ortamda izinli bundle normal açılışta hazır görünürken doğrudan executable'ı Terminal'den başlatmak ekran kaydı izni hatası verdi. macOS izni kullanıcı tarafından Ayarlar'dan verildi; TCC veya sistem güvenlik koruması script'le değiştirilmedi.

Varsayılan içerik uygulamanın sentetik beyaz çubuk penceresidir. `--static-pattern` sabit içerik, `--browser-desktop` yalnız oluşturulan ikinci masaüstündeki gerçek uygulamalar içindir. Fiziksel ana ekran seçilmez.

Geliştirme için zaten güvenilir bir HTTPS kimliği varsa `open` komutuna `--env MACBRIDGE_BROWSER_CERT_DER=/.../cert.der` ve `--env MACBRIDGE_BROWSER_KEY_DER=/.../key.der`, uygulama argümanlarına `--browser-tls --browser-bind=MAC_YEREL_IPV4 --browser-host=SERTIFIKA_ADI_VEYA_IP` eklenebilir. Anahtar/sertifika kullanıcıdan toplanmaz, bundle'a konulmaz ve Git'e eklenmez. Bu teknik seçenek kullanıcıya sertifika kurdurma kararı değildir.

## Gerçek doğrulama

- Release derleme ve normal Swift test koşusu geçti: 41 kayıtlı test; opt-in donanım/sanal ekran testleri varsayılan atlandı. Yeni dört test alanı HTTP/LAN sınırı, origin+capability yetkilendirmesi (HTTP whitespace regresyonu dahil), bozuk/ambiguous/büyük HTTP istekleri ve kapalı/hazır olmayan link'in rezervasyon/bekleme davranışıdır.
- Gerçek loopback HTTP kaynakları 200 döndü. Yanlış token ve yanlış origin 400, geçerli WebSocket handshake 101 verdi. Sadece handshake yapmak görüntüyü başlatmadı.
- İmzalı app normal macOS açılışı + uygulama içi Chromium tarayıcıyla 12 saniyelik hareketli sanal ekran: 596 kodlanan / 596 ACK, error=null, restoredDisplay=true. Tarayıcı ekran görüntüsünde beyaz çubuk/sanal masaüstü görüldü.
- 8 saniyelik sabit içerik: 22 kodlanan / 22 ACK, error=null, restoredDisplay=true. Tarayıcı son metni Gelen 22 / Gösterilen 22 verdi ve sabit çubuk görüldü. Hareketsiz içerik için 60 kare/saniye kodlama zorlanmadı.
- `python3 tests/browser-network-check.py build/MacBridge.app/Contents/MacOS/MacBridge`: geçici test sertifikasına varsayılan istemci güvenmedi; yalnız o test istemcisine verilen kökle HTTPS ve hostname kontrolü geçti. WSS yanlış token/origin 400, geçerli handshake 101 verdi. Decoder-ready mesajı verilmedi ve capture başlamadı. Test kendi geçici anahtarlarını kaldırır, OS güven deposuna yazmaz.
- CPU/RAM/enerji karşılaştırması, gerçek Windows tarayıcısı/LAN, tarayıcı decoder GPU ölçümü, uzun kararlılık ve sekme/sistem olaylarının bütün kombinasyonları henüz doğrulanmadı. Aynı Mac'te alım+gönderim, iki cihazdaki gönderici enerji ölçümü yerine geçmez. Windows native alıcı çalıştırılmadı; Mac testleri bunun yerine sayılmaz.

## Son kullanıcı kararı: sertifika kurdurma yok

Windows/Chrome-Edge hedefi seçildi. Geliştirme için hazırlanan 7 günlük özel kökü Windows'a kurma önerisi kullanıcı tarafından kullanım kolaylığı nedeniyle reddedildi. Hiçbir root sertifikası kurulmadı; hazırlanan script ve geçici sertifika dosyaları kaldırıldı. LAN dinlemesi başlatılmadı. Bu yol ürünün bağlantı akışı olarak ilerletilmeyecek.

Sertifika kurdurmadan değerlendirilecek seçenekler:

1. Gerçek alan adı ve tarayıcıların zaten güvendiği sertifika; cihaz başına özel anahtar ve otomatik sertifika/DNS yönetimi. Mevcut hafif WebCodecs yolunu koruyabilir. Video Mac'ten LAN üzerinden gider; sertifika/alan adı yönetimi için internet ve ek operasyon gerekir. Bundle'a ortak wildcard özel anahtarı koyulmaz.
2. Güvenilir HTTPS giriş sayfası ve WebRTC; kullanıcıya sertifika kurdurmadan gerçek zamanlı medya bağlantısı kurulabilir. Mac tarafında WebRTC entegrasyonu, güvenli signaling/eş yetkilendirmesi ve kaynak ölçümü gerekir. WebRTC'nin DTLS sertifikalarını kendisinin yönetmesi, HTTP ile alınmış değiştirilebilir bir sayfayı otomatik olarak güvenilir yapmaz.

Bunlar uygulanmış özellikler değildir. Alan adı, dış servis veya yeni runtime eklemek için ayrı kullanıcı kararı gerekir. Şifresiz yerel video, tarayıcı güvenlik bayrakları veya sertifika uyarısını atlama, ürün çözümü olarak seçilmedi.

## Resmi kaynak / karar kaydı

3 Aralık 2026 tarihinde kaynaklar okundu. Apple fetch script'i DNS hatası verdi; resmi Markdown sayfaları web aracıyla ve kurulu SDK sözleşmeleriyle incelendi.

- [NWListener](https://developer.apple.com/documentation/network/nwlistener), [NWProtocolWebSocket.Options](https://developer.apple.com/documentation/network/nwprotocolwebsocket/options), [sunucu handshake handler](https://developer.apple.com/documentation/network/nwprotocolwebsocket/options/setclientrequesthandler(_:handler:)), [Metadata](https://developer.apple.com/documentation/network/nwprotocolwebsocket/metadata): native listener/WS framing, mesaj boyutu ve el sıkışması denetimi; macOS 14 hedefinde derlendi.
- [SecKeyCreateWithData](https://developer.apple.com/documentation/security/seckeycreatewithdata(_:_:_:)), [SecIdentityCreate](https://developer.apple.com/documentation/security/secidentitycreate(_:_:_:)): harici RSA anahtarı ve eşleşen sertifikadan bellekte kimlik; sistem deposu değişmeden TLS fixture'ı geçti.
- [W3C WebCodecs](https://www.w3.org/TR/webcodecs/), [H.264 kaydı](https://www.w3.org/TR/webcodecs-avc-codec-registration/), [Chrome rehberi](https://developer.chrome.com/docs/web-platform/best-practices/webcodecs): secure context, codec desteğini çalışma anında sınama, Annex B ve VideoFrame kaynak ömrü.
- [Secure Contexts](https://www.w3.org/TR/secure-contexts/): localhost istisnası başka bilgisayarın LAN IP'sine HTTP üzerinden açılmasını kapsamaz.
- [Let's Encrypt localhost](https://letsencrypt.org/docs/certificates-for-localhost/), [DNS-01](https://letsencrypt.org/docs/challenge-types/#dns-01-challenge): gerçek alan adını kontrol ederek DNS doğrulamasıyla sertifika yönetimi mümkün; localhost adına genel güvenilir sertifika verilmez.
- [WebRTC güvenlik mimarisi RFC 8827](https://www.rfc-editor.org/rfc/rfc8827.html): medya DTLS/SRTP, signaling/kod kaynağı güveni ayrı sorumluluklardır.
- [Chrome Local Network Access](https://developer.chrome.com/docs/modern-web-guidance/guides/security/local-network-access): güvenilir web sayfasının yerel ağ erişiminde tarayıcı izni gerekebilir; uygulamalar ve sürümlerle kontrol edilmelidir.
