> **İPTAL / ARŞİV — 3 Aralık 2026:** Kullanıcı tarayıcı yolunu kararsızlık ve Mac'te daha fazla ısınma hissetmesi nedeniyle iptal etti. Isınma kontrollü enerji ölçümü değildir. Bu dal kabul edilmiş ürün sürümü değildir; çalışma sürümü native main'e geri alınır. Yeni tarayıcı geliştirmesi/testi kullanıcı yeniden istemedikçe sürdürülmez.

# Yerel tarayıcı WebRTC köprüsü

Kullanıcı 3 Aralık 2026 tarihinde sıfır maliyet, alan adı/sertifika kurulumu olmadan, yalnız güvenilen yerel ağda tarayıcı bağlantısını onayladı. HTTP sayfasına aktif müdahale riskinin tam çözülemediği açıkça konuşuldu. Bu kapsam native Windows alıcısının pinli mTLS hattını değiştirmez.

## Kaynaklar ve lisans

- libdatachannel **v0.25.0**, commit `af4d275e6a61ba3da7ed83dec8d2edb63f51a2bc`, MPL-2.0: https://github.com/paullouisageneau/libdatachannel/tree/af4d275e6a61ba3da7ed83dec8d2edb63f51a2bc
- Resmi C API/sözleşme: aynı commit'teki `DOC.md`, `include/rtc/rtc.h` ve upstream `examples/streamer` incelendi. İlk yerel işlev denemesi v0.23.2 ile yapıldı; paketlenen sürüm güncel v0.25.0'dır. Resmi sürüm notlarındaki RTP/RTCP boyut düzeltmeleri dahil edilir.
- Alt modüller parent commit tarafından sabittir: json `55f93686c01528224f448c19128836e7df245f72`, libjuice `9924b454794e00237192c799b7d07d9c7b00af2e`, libsrtp `d33b8ffb1491a0b4b58a206889f09800cf7310ab`, plog `94899e0b926ac1b0f4750bfbd495167b4a6ae9ef`, usrsctp `6a768c4618ca2442cfda21064075f84ff94c1863`.
- Bu ortamda statik OpenSSL **3.6.3** (Apache-2.0) kullanıldı. Geliştirici kökü `MACBRIDGE_OPENSSL_ROOT`, varsayılan `/opt/homebrew/opt/openssl@3`. Uygulama Homebrew veya harici OpenSSL runtime kurulumu istemez.
- `scripts/browser-rtc-notices.py` tam lisansları `ThirdPartyNotices-BrowserRTC.txt` olarak pakete koyar; kaynak hash'lerini ve kullanılan OpenSSL arşivlerinin SHA-256 değerlerini yalnız build içindeki `dependency-build.json` dosyasına kaydeder. Upstream kaynak değiştirilmez. Bağımlılık derleme klasörleri Git'e eklenmez.

## Derleme ve platform sınırı

`sh scripts/build-macos.sh` köprüyü de derleyip imzalar. İlk geliştirici derlemesi resmi kaynakları indirir; çalışan uygulama bunu yapmaz. Sistem C++ araçları, CMake ve statik OpenSSL 3 gerekir. Bridge yalnız beş `MBRTC*` sembolünü dışa açar. `otool -L` kontrolünde harici dylib bağımlılığı yoktur; yalnız libc++/libSystem vardır. Lazy dlopen native uygulama yolunda çağrılmaz.

Bu geliştirme makinesindeki OpenSSL arşivleri macOS 26 için üretilmiştir. Bu nedenle **yalnız tarayıcı önizleme modülü macOS 26+** hedefler ve Swift tarafında açık availability hatası verir. Ana Swift paketinin macOS 14 hedefi ve native Windows aktarımı korunur. Eski macOS için WebRTC çalışır iddiası yoktur; daha düşük deployment hedefli crypto derlemesi ayrı iştir. SDK/Xcode 27.2 ve Swift 6.4.2 değiştirilmedi.

## Kaynak ömrü ve sınırlar

- Tek native peer; iki libdatachannel worker'ı. SCTP gönderme/alma tamponları 64 KiB, chunk kuyruğu 128, kontrol mesajı üst sınırı 1 KiB.
- Video, mevcut VideoToolbox donanım H.264'ünden gelir. WebRTC için Baseline profil seçilir; native Windows Main profili korunur. B-frame/reordering yoktur. Yeni yazılım encoder veya ikinci kodlama yoktur.
- RTP paketleme, ICE, DTLS-SRTP, RTCP/NACK kütüphanenindir; özel şifreleme/eşleştirme protokolü yazılmaz. NACK önbelleği 256 pakettir. PLI sonraki kodlamada key frame ister.
- ICE sunucu listesi boştur: STUN/TURN, bulut relay, UPnP veya modem kuralı yoktur. Native UDP 8792–8800 aralığında, seçilen özel IPv4 arayüzüne bağlanır. Yanıt SDP'sinde public/named/IPv6/TCP candidate hedefleri süzülür; browser mDNS adayları çıkarılabilir, gelen yerel ICE kontrolü peer-reflexive çifti kurabilir. Seçilen peer de yalnız yerel IPv4 olarak kabul edilir.
- Tarayıcı requestVideoFrameCallback RTP timestamp'ini dört baytlık şifreli DataChannel ACK'iyle döndürür. Aynı anda tek kare kredisi vardır. Bu compositor'a gönderim onayıdır; fiziksel panel gecikmesi kanıtı değildir. Ek piksel canvas kopyası veya WebCodecs gerekmez.
- Browser gösterim onayı için son politika 5 saniyedir; bu sürede tek bekleyen kare ve mevcut en güncel tek ham yüzey korunur. Native Windows ACK süresi değişmedi. Toplam günlük oturum süresi sınırsızdır. Sekme gizlenince sayfa bağlantıyı kapatır; bu sürümde otomatik geri bağlanma yoktur.
- Peer silinince callback'lerin bitmesi beklenir ve `rtcCleanup` ile yardımcı thread/global oturum kaynakları bırakılır. Library image RTLD_NODELETE ile eşlenmiş kalır; sıfır RAM artışı iddiası yoktur. Bir kontrol üç gerçek create/gather/destroy döngüsü çalıştırır: `BrowserRTCChecks`.

## Güven sınırı

HTTP/WS bootstrap yerel ağda açıktır; görüntü DTLS-SRTP ve kontrol kanalı DTLS ile şifrelidir. Bu, HTTP sayfasını değiştirebilen aktif ağ saldırganını çözmez. UI'da uygulamalı bağlantının daha güvenli olduğu ve browser modunun yalnız güvenilen LAN için olduğu belirtilir.

Normal UI altı haneli, her dinlemede yenilenen CSPRNG kodunu URL fragment'ine koyar; WS Origin + kod doğrulanır, beş bağlantı denemesi sonrası bu dinleyici yenilenmelidir. Kod kalıcı parola veya şifreleme anahtarı değildir. Doğru koddan sonra da Mac'te açık Bağlan onayı gerekir. Onay işleyicisi yoksa native RTC başlatılmaz. İlk onaylı peer'den sonra başka alıcı alınmaz. Bağlantı/link paylaşımı ekran erişimi sağlar; kod loglara veya depoya kaydedilmez.

Doğrulama ve kişisel test sınırları: [tarayıcı kaydı](../docs/browser-experiment.md).
