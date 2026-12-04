> **4 Aralık 2026, 0.1.9:** İlk Mac kimliği uygulama içinde hazırlanır; derleme çıktısı `.noindex` klasöründedir. Windows self-contained installer/ZIP hazırlığı eklendi. Güncel akış ve doğrulama: [kurulum sürümü](installation-release.md). Aşağıdaki tarihli kayıtlar eski sürümlerin durumunu anlatır.

# Kalıcı eşleştirme ve karşılıklı TLS — 0.1.3

6 Kasım 2026. Önceki tek taraflı gerçek TLS deneyi başarılıydı. Bu sürüm iki tarafın kimliğini doğrulayan tanılama ekler; video/ses taşımaz. Yerel mTLS kontrolleri ve gerçek Mac → Windows laptop mTLS bağlantısı geçti. Windows kimliğinin uygulama/işletim sistemi yeniden başlatması sonrası kalıcılığı ve yeni WPF arayüzünün tüm senaryoları henüz doğrulanmadı.

## Kullanıcı akışı

1. Eski Windows uygulamasını kapat; depoda `git pull --ff-only`, ardından `dotnet run --project windows/MacBridge.Receiver.csproj -c Release` çalıştır.
2. Windows artık açılışta kendi kalıcı SHA-256 parmak izini gösterir. Bu değer eski geçici deney sertifikasından farklıdır. Windows parmak izini Mac tarafına ilet; Mac kontrol penceresinde bu değeri karşılaştırıp “Windows’u onayla…” ile kaydet.
3. Mac kontrol penceresindeki **Mac parmak izini** kopyala; Windows'ta Mac parmak izi alanına yapıştırıp “Mac’i onayla…” ile aynı değeri doğrula.
4. Windows'ta doğru yerel IPv4'ü seç ve “TLS deneyi başlat” düğmesine bas. Süre 15 dakika, bağlantı başına 5 saniye, toplam 16 deneme; durdurma/kapanışta kaynak temizliği korunur.
5. Mac'in imzalı uygulamasıyla kayıtlı eşe tek sefer bağlan:

```sh
open -n -W build/MacBridge.app --stdout /tmp/macbridge-paired.jsonl --args --probe-paired --host=WINDOWS_YEREL_IP
cat /tmp/macbridge-paired.jsonl
```

`WINDOWS_YEREL_IP` yerine güncel özel IPv4 yazılır. Başarı raporu `passed:true` olmalıdır. Bu komutta parmak izi verilmez; Keychain'de onaylanan Windows kimliği zorunludur. Eski tek taraflı `--probe-receiver` deneyi artık normal Windows arayüzünün açtığı dinleyicide başarılı sayılmaz.

İki cihazda da onay gerekir. IP yalnızca erişim adresidir; kimlik değildir. Aynı cihazın IP'si değişirse dinleyiciyi durdur, adresleri yenile ve yeni IP ile bağlan; sertifika aynıysa yeniden eşleştirme gerekmez. Kimlik değişirse sessiz kabul/fallback yoktur. Eşleştirmeyi unutma yerel taraftaki yetkiyi kaldırır; diğer cihazdaki kaydı da kaldırmak için orada aynı işlemi yap. Windows'ta önce dinleyiciyi durdurmak gerekir. Mac'te unutma sonraki bağlantıya uygulanır; devam eden tanılama en fazla 10 saniyedir. Sürekli video oturumu henüz yoktur.

## Saklama ve kimlik ömrü

- Windows özel anahtarı CurrentUser sertifika/anahtar deposunda, `MacBridge Receiver TLS v1` adıyla saklanır. P-256, SHA-256, serverAuth ve bir yıllık sertifika kullanılır. İçe aktarmada Exportable verilmez; root deposuna sertifika eklenmez. Sertifika deposu veya anahtar kullanılamıyorsa yeni kimlik sessizce oluşturulmaz.
- Onaylanan Mac'in **açık** parmak izi `%LOCALAPPDATA%\MacBridge\trusted-mac.json` içinde, Windows'un kendi sertifika pinine bağlı sürümlü kayıt olarak tutulur. Özel anahtar/parola içermez; DPAPI gerektiren bir sır olarak sunulmaz. Kullanıcı profili dosya izinlerine dayanır. Yazma aynı dizinde geçici dosya/yeniden adlandırmayla yapılır; okuma 4096 baytla sınırlıdır. Aynı kullanıcı hesabının ele geçirilmesi kapsam dışıdır.
- Mac kimliği ve eşleştirme kaydı Keychain'dedir. Yalnızca uygulamanın kendi servis adları ve kendi kimliğinin kalıcı referansı sorgulanır; kullanıcının diğer sertifikaları taranmaz veya kod imzalama anahtarı TLS için kullanılmaz. Sistem root trust ayarları değiştirilmez. Mevcut geliştirme sürümü varsayılan macOS Keychain içe aktarma erişimini kullanır; Data Protection Keychain/dağıtım entitlement çalışması tamamlanmış sayılmaz.
- Unutma, eşin güven kaydını siler; cihazın kendi özel anahtarını silmez. Bir yıl sonunda/anahtar kaybında otomatik yenileme ve kullanıcı dostu kimlik sıfırlama henüz yoktur. Kararlı imza, dağıtım ve kurtarma akışı günlük kullanım öncesinde tamamlanmalıdır.

## Mac için tek seferlik geliştirme kurulumu

Swift runtime'a X.509 üretme paketi eklenmedi. Geliştirme aracı .NET 10 BCL ile ayrı bir clientAuth kimliği üretir ve şifreli PKCS#12 girdisini **yalnızca imzalı MacBridge sürecinin stdin borusundan** verir. Parola/PFX argv, ortam değişkeni, stdout veya geçici dosyaya yazılmaz. Keychain kalıcı depodur; bellekteki bazı yönetilen string kopyalarının anında silineceği iddia edilmez. Araç üretim dağıtımına uygun otomatik ilk kurulum değildir ve Mac uygulamasının runtime bağımlılığı değildir.

```sh
sh scripts/build-macos.sh
dotnet run --project tools/ProvisionMacIdentity -c Release -- "$PWD/build/MacBridge.app/Contents/MacOS/MacBridge"
```

Bu Mac'te kurulum yapıldı; tekrar çalıştırmak mevcut kimliği değiştirmez ve hata verir. `--tls-identity` yalnızca açık parmak izini raporlar. Anahtar erişimi için macOS doğrulama isterse kullanıcı kendi sistem penceresinde tamamlar; parola sohbete veya proje dosyasına yazılmaz. Ad-hoc imza ile kalıcı anahtar erişimi/güncelleme kararlılığı garanti edilmez.

## Doğrulama kuralları

Windows sertifika istemekle yetinmez: `ClientCertificateRequired` tek başına eksik sertifikayı zorunlu olarak reddetmez. Özel doğrulama callback'i tam kayıtlı SHA-256 pinini sabit süreli karşılaştırır; sertifika tarihi, clientAuth kullanımı ve yalnızca o yaprağı anchor kabul eden platform zincir kontrolü uygulanır. Handshake sonrasında doğrulama callback'inin başarılı olduğu ve RemoteCertificate varlığı ayrıca zorunludur. Ancak bundan sonra dört bayt `MBP2` cevabı verilir.

Mac hem tam kayıtlı Windows pinini hem Apple SSL trust politikasını doğrular. Kimlik adı `macbridge.receiver.local` sabittir; IP değişebilir. Self-signed yaprak yalnızca bu bağlantının anchor'ıdır; global trust değişmez. Ağdan issuer indirme kapalıdır. Her iki tarafta TLS en az 1.2, resumption kapalıdır; her bağlantı yeniden doğrulanır. TLS özel anahtar sahipliğini ispatlar; dört bayt cevap tek başına güven kanıtı değildir.

Eski tek taraflı sunucu yalnızca geliştirici test harness'ında kullanılır; normal Windows düğmesi sadece eşleştirilmiş sunucuyu başlatır. Geliştirici `--probe-receiver --mutual` seçeneği, açık pinle yalnızca sabit tanılama cevabını sınar; kalıcı güven yazmaz veya görüntü başlatmaz. Üretim için bu tanılama istisnaları ayrıca gözden geçirilecektir.

## Gerçekten çalıştırılan kontroller

- Windows win-x64 Release derleme; Mac Release derleme ve imza kontrolü.
- Yerel .NET TLS: doğru karşılıklı eş, yanlış Mac, sertifikasız istemci, yanlış Windows, ret sonrası yeniden doğru eş, iptal/port bırakma.
- Windows açık güven kaydını yeniden açma, yerel kimliğe bağlama, eşleştirmeyi unutma; clientAuth yerine serverAuth sertifikasının reddi.
- Swift girdi testleri: yanlış uzunluk, Unicode, aşırı uzun girdi, özel IPv4/port ve karışık mod sınırları.
- Gerçek imzalı Mac uygulaması + Keychain kimliği + yerel .NET mTLS sunucusu: doğru pin, yanlış pin ve yeniden doğru pin PASS. Bu kontrol üretim Keychain eş kaydını değiştirmez; yerel test sunucusu sonunda kapanır.
- Mac eşleştirme penceresi bu cihazda görsel ve erişilebilirlik ağacıyla incelendi; kimlik uygulama yeniden açıldığında aynı kaldı. Windows yeni arayüzü, Windows CNG kalıcılığı ve Schannel mTLS hâlâ gerçek cihazda kontrol edilecek. Açık kaynak kodunun Mac'te derlenmesi bunların yerine geçmez.

```sh
dotnet run --project tests/ReceiverProbeChecks -c Release
swift test --package-path macOS -c release --filter 'PairingStoreTests|ReceiverProbeOptionsTests'
python3 scripts/check-tls-probe.py --mutual
```

Performans: sürekli tarama/heartbeat/timer eklenmedi. Beklerken video yakalama/kodlama yoktur; kimlik bir kez oluşturulur, sonraki açılışlarda depodan yüklenir. Bu sürüm için yeni CPU/RAM/pil kazancı ölçülmedi.

## Resmi kaynaklar — 6 Kasım 2026

- [Apple SecPKCS12Import](https://developer.apple.com/documentation/security/secpkcs12import(_:_:_:)) ve [kimlik içe aktarma](https://developer.apple.com/documentation/security/importing-an-identity): varsayılan macOS Keychain içe aktarımı; kurulu SDK'da macOS 14 Data Protection seçeneği de kontrol edildi. Eski SecAccess ACL API'leri kullanılmadı; hedef macOS 14 korundu.
- [Apple kSecReturnPersistentRef](https://developer.apple.com/documentation/security/ksecreturnpersistentref) ve SDK SecItem.h: sahip olunan kimliğe kalıcı referans, yeniden yükleme ve ReturnRef sözleşmesi. Keychain kimliğiyle gerçek bağlantı başarılı oldu.
- [Microsoft ClientCertificateRequired](https://learn.microsoft.com/en-us/dotnet/api/system.net.security.sslserverauthenticationoptions.clientcertificaterequired?view=net-10.0): yalnızca sertifika isteme davranışı; ek fail-closed kontrollerin gerekçesi.
- [Microsoft CustomRootTrust](https://learn.microsoft.com/en-us/dotnet/api/system.security.cryptography.x509certificates.x509chaintrustmode?view=net-10.0): sistem kökleri yerine bağlantıya özel trust store; uygun kullanım/tarih kontrolü korunur.
- [Microsoft AllowTlsResume](https://learn.microsoft.com/en-us/dotnet/api/system.net.security.sslserverauthenticationoptions.allowtlsresume?view=net-10.0): yeniden kimlik doğrulama için kapalı; .NET 10'da derlendi. Yeni üçüncü taraf paket veya preview API yoktur.

- [Apple SwiftUI alert](https://developer.apple.com/documentation/swiftui/view/alert(_:ispresented:actions:message:)-6awwp) (macOS 12+) ve [HIG Alerts](https://developer.apple.com/design/human-interface-guidelines/alerts): kullanıcı başlatmalı önemli onay, açık eylem adı ve vazgeçme yolu. Açılışta modal gösterilmez; doğrulama hatası satır içinde kalır. Güncel resmi Markdown/DocC okundu; yerel UI'da geçersiz girdi, onay penceresi ve kaydetmeden iptal kontrol edildi. Açık/koyu tüm görünüm/VoiceOver kabulü yapılmadı.

## Gerçek iki cihaz mTLS sonucu — 6 Kasım 2026

Kullanıcı Windows'un kalıcı sertifika parmak izini bildirdi ve bu kimliğe güvenilmesini açıkça onayladı. Mac arayüzünde Windows kimliğinin Keychain'e kaydedildiği görüldü. İlk deneme zaman aşımına uğradı; başarı sayılmadı. Kullanıcı Windows'ta dinleyiciyi başlattığını bildirdikten sonra aynı 192.168.1.15:54433 hedefinde imzalı Mac uygulamasının `--probe-paired` komutu `passed:true` verdi; stderr boştu.

Komuta parmak izi verilmedi: Mac Keychain'deki kayıtlı Windows kimliği kullanıldı. Windows'un normal arayüzü onaylanmış Mac sertifikasını zorunlu tutan mTLS sunucusunu açar; Mac, beklenen MBP2 cevabını aldı. Böylece bu koşuda gerçek Windows TLS yolu ve iki cihazın karşılıklı kimlik doğrulaması çalıştı. Özel anahtar, sertifika girdisi veya cihaz pinleri belgeye/repoya kopyalanmadı; ekran/ses gönderilmedi.

Bu sonuç Windows yeniden açılışında aynı kimliğin korunması, iki uçta unutma sonrası ret, uyku/kopma sonrası yeniden bağlantı, farklı Windows sürümleri, video/decoder veya enerji kabulü anlamına gelmez. Bunlar ayrı doğrulamalar olarak açık kalır.

7 Kasım 2026: Kullanıcı, karşılıklı SHA-256 taşımayı ürün için uygun bulmadı. Mevcut geliştirici akışı korunurken daha kolay ilk kurulum [araştırması ve önerisi](easy-pairing.md) hazırlandı; özellik henüz uygulanmadı. Öncelik Mac kaynak tüketimidir.
