# İlk eşleştirme bileşeni

7 Kasım 2026. Kullanıcı, native ortak çözüm yoksa hazır bir eşleştirme bileşeninin yerelde denenmesini onayladı. Apple/Microsoft keşif ve TLS API'lerinde ortak bir sayısal karşılaştırma state machine'i bulunmadığından Google'ın UKEY2 C++ uygulaması ayrı, tembel yüklenen bir kütüphaneye alındı. Bulut veya Google Play Services kullanılmaz.

- UKEY2: `10fc737aa901e873a3367e7e26b88eb01cd55d69`
- BoringSSL: `0131ae9d78e42fcc2c1811315e62410ad96d8230`
- Protobuf: `2c74169b34066ceb8ddb6b882fcb3fb32d737a55` (36.2)
- Abseil: `2065f4ded0558c6f89fee67c8e5228feb4eb960e` (20260817.0)

Kaynaklar GitHub'daki ilgili resmi projelerden yalnızca derleme sırasında çekilir. CMake sürüm 3.25+ gerekir. Commitler ve indirilen kaynak arşivlerinin SHA-256 özetleri sabittir; otomatik güncelleme yoktur. Kaynak arşivi özetleri mevcut yerel derleme arşivlerinden kaydedilmiştir; yayıncının ayrı bir imza doğrulaması olarak sunulmaz. Protoc aracı için resmi sürüm özeti ayrıca kullanılır. Tüm lisans metinleri `ThirdPartyNotices.txt` olarak uygulama paketine kopyalanır. UKEY2 projesi resmi desteklenen bir Google ürünü olmadığını belirtir; bu entegrasyon bağımsız güvenlik denetimi yapılmış ürün olarak sunulmaz.

## Sınır

UKEY2 P256_SHA512 görüşmesi, hash commitment ve D2D şifreli mesaj kanalı upstream uygulamasındadır; özel eşleştirme kriptografisi yazılmadı. İnce C ABI katmanı yalnızca sabit boyut sınırı, sahiplik, kod gösterimi ve dil köprüsünü sağlar. Doğrulama çıktısının ilk dört baytı big endian sayıya çevrilip mod 1.000.000 ile altı hane gösterilir; kullanıcı iki ekranda karşılaştırır. Upstream C++ `GetVerificationString(4)` bu committe 32 bayt döndürdüğü için köprü ilk dört baytı açıkça seçer; upstream algoritması değiştirilmedi.

Her cihaz kendi kullanıcısı onayladıktan sonra D2D kanalını açar. Sertifika kimlikleri bu kanaldan aktarılır ve karşı tarafın şifreli alındısı gelmeden kalıcı güven kaydedilmez. Video veya özel anahtar bu kanaldan taşınmaz. Sonraki görüntü aktarımı mevcut pinli mTLS ile özel anahtar sahipliğini doğrular. Sayı uyuşmazlığı/ret/iptal/zaman aşımında kayıt yapılmaz. İki ayrı diske atomik yazma garantisi yoktur; bir cihazın kaydı başarısız olursa yeniden eşleştirme gerekebilir.

Keşif mDNS ilanıdır ve güven kanıtı değildir. İlan edilmiş pin yalnızca mevcut kayda karşı UI yönlendirme ipucudur; sonraki bağlantıda gerçek TLS sertifikası ayrıca aynı pinle doğrulanır. IP değişimi tek başına kimlik değişimi değildir.

## Kaynak ve çalışma ömrü

Kütüphane Mac'te yalnızca ilk eşleştirme başlatılınca dlopen ile yüklenir; normal yakalama/boşta açılış yolunda yüklenmez. Windows P/Invoke de ilk eşleştirme çağrısında yükler. Sürekli tarama veya yeni arka plan servisi yoktur. BoringSSL assembly derlemesi bu nadir başlangıç işlemi için kapalıdır; video kriptografisi etkilenmez. CMake artımlı derleme yapar; Protobuf derleyicisi kaynak runtime ile aynı sürümdeki resmi sürüm paketinden, yayıncının SHA-256 özetiyle doğrulanarak yalnızca derleme aracı olarak alınır. Uygulama bu derleyiciyi taşımaz. Bu, ilk Windows derlemesindeki gereksiz derleyici üretimini kaldırır.

Mac ilk Release dylib yaklaşık 1,8 MB; runtime bağımlılıkları yalnızca Apple sistem kütüphaneleridir. RAM/enerji maliyeti yalnız dosya boyutundan çıkarılmaz. Ayrıntılı doğrulama sonucu docs/easy-pairing.md içinde tamamlanır.

```sh
cmake -S pairing -B build/pairing-native -DCMAKE_BUILD_TYPE=Release -DCMAKE_OSX_DEPLOYMENT_TARGET=14.0
cmake --build build/pairing-native --target PairingBoundaryChecks --parallel 4
build/pairing-native/PairingBoundaryChecks
```

Windows çoklu yapılandırmada `--config Release` eklenir. C ABI testleri kullanıcı kimliğini veya güven deposunu okumaz. Swift/C# birlikte çalışabilirlik testi loopback üzerinde geçici sertifikalar kullanır ve kalıcı güvene yazmaz.

Resmi kaynaklar: [UKEY2](https://github.com/google/ukey2), [BoringSSL](https://github.com/google/boringssl), [Protobuf](https://github.com/protocolbuffers/protobuf), [Abseil](https://github.com/abseil/abseil-cpp). Bu commitlerin kaynak/build tanımları ve upstream UKEY2 state machine/API metni 7 Kasım 2026'da okundu.

### Mac kütüphane ömrü

Upstream BoringSSL macOS'ta pthread_atfork ve thread-local destructor callback'leri kaydeder (`crypto/rand/internal.h`, `crypto/thread_pthread.cc`). Bu yüzden ilk yüklemede `RTLD_NODELETE` kullanılır: oturum bağlamı silinir ve dlopen referansı dlclose ile bırakılır, fakat callback kodunun adresi süreç boyunca geçerli kalır. İlk kullanım öncesi yüklenmez; ilk kullanım sonrası tüm imagenin kaldırıldığı veya RAM'in sıfır ek maliyete döndüğü iddia edilmez. Eşleştirme bittikten sonra arka plan kripto işi/bağlantısı kalmaz. Mevcut SDK dlfcn.h ve dlopen(3) sözleşmesi 7 Kasım 2026'da okundu; macOS 14 hedefi korundu.

## 0.1.9 — Mac ilk kimliği

Yerel bileşen, yalnız Mac'te eksik ilk TLS kimliğini de üretir (`SenderIdentity.cpp`). Mevcut BoringSSL X.509/PKCS#12 API'leri kullanılır; özel anahtar ve parola yalnız süreç belleğinde Apple Security'ye aktarılır. İki taraflı UKEY2 onayı ve native pinli mTLS değişmez. Sonraki günlük bağlantılarda bu üretim yolu çalışmaz. [Kurulum ve doğrulama](../docs/installation-release.md).
