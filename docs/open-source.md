# Açık kaynak hazırlığı — 4 Aralık 2026

Ana proje MIT lisanslıdır. Bu not kaynak incelemesini, düzeltmeleri ve yayın öncesi kontrolleri kaydeder. Kaynak lisansı, uygulamanın genel dağıtım/notarization veya bütün donanımlarda destek kabulünün tamamlandığı anlamına gelmez.

## İnceleme ve değişiklikler

İnceleme başlangıcı `5f08187`. Mac/Windows uygulama kodu, Objective-C/C++ köprüleri, eşleştirme, video protokolü, derleme/paketleme araçları, testler ve belgeler gözden geçirildi. Güvenlik için bağımsız bir salt okunur kaynak incelemesi ve bulgunun ayrı doğrulaması yapıldı. İndirilen upstream kaynakların tamamı veya işletim sisteminin decoder internalleri denetlenmedi.

- **Düşük önem — alıcı kullanılabilirliği:** günlük Windows alıcısında 16 yetkisiz bağlantı bekleyen dinleyiciyi kapatıyordu. Günlük yolun terminal sayacı kaldırıldı. Tek etkin bağlantı, beş saniye TLS görüşmesi, backlog isteği ve 250 ms deneme beklemesi korundu. Ekran gizliliği/mTLS atlama bulunmadı; açık aktarım bu yoldan kesilmiyordu. Sürekli LAN saldırısına karşı kesintisiz erişim garantisi verilmez.
- **Paketleme doğruluğu:** `python -O` ile kaldırılabilen `assert` kontrolleri açık reddetme koşullarına çevrildi. Yanlış bundle ve `get-task-allow` içeren profil kopyası optimizasyon açıkken de reddedilir. Bu, uzaktan saldırı bulgusu olarak sınıflandırılmadı.
- **Kod temizliği:** bariz kodu tekrarlayan veya gereksiz savunmacı açıklamalar kaldırıldı/kısaltıldı. Kilit sırası, private ABI, sertifika doğrulaması ve protokol gerekçeleri korundu. Windows eşleştirme işleyicisinin girintisi düzeltildi. Medya hattı, kuyruklar ve FPS politikası değiştirilmedi.
- **Derleme kaynağı:** dört kaynak arşivine SHA-256 sabitlemesi eklendi. Özetler mevcut yerel önbellekteki arşivlerden kaydedilip karşılaştırıldı; yayıncı imza doğrulaması veya bağımlılıkların açığa sahip olmadığı iddiası değildir. Protoc sürümü ve mevcut yayıncı özeti değişmedi.
- **Açık kaynak dosyaları:** MIT lisansı, katkı rehberi ve güvenlik bildirimi yönergesi eklendi. Mac/Windows paketlerine ana lisans da kopyalanır; mevcut üçüncü taraf bildirimleri korunur. Python önbelleği ve `.env.*` dosyaları ignore edilir (`.env.example` hariç).
- **İlk Mac kurulumu:** ilk incelemedeki .NET yardımcı aracı gereksinimi 0.1.9’da kaldırıldı. Eksik kimlik artık mevcut yerel BoringSSL bileşeniyle uygulama içinde hazırlanır; mevcut kimlik korunur. [Kimlik ve paket doğrulaması](installation-release.md).
- **Belgeler:** güvenlik belgesi güncel UKEY2/mTLS ve günlük oturum davranışına göre yenilendi. Performans belgesindeki eski 30 FPS seçimi ve gelecekte yapılacak kuyruk ifadeleri güncellendi. Tarihli test kayıtları geriye dönük değiştirilmedi.

## Doğrulama

| Kontrol | Sonuç ve sınır |
| --- | --- |
| Dinleyici regresyonu, eski uygulama | Yeni test eski kodda `Unverified clients stopped the daily listener` ile kaldı; hata yakalandı |
| Dinleyici regresyonu, düzeltilen uygulama | Mac localhost üzerinde 10 TLS öncesi kapanış + 10 geçersiz TLS mesajı reddedildi; ardından pinli Mac handler'a girdi; iptal ve port bırakma geçti |
| Diğer .NET kontrolleri | IPv4 sınırları, yanlış/eksik istemci, yanlış sunucu pini, mTLS, güven kaydı/kimlik bağı, unutma, timeout ve port temizliği geçti; gerçek Windows/GPU testi değil |
| Video ayrıştırıcı/zamanlama | Parçalı okuma, eksik EOF, tahsis öncesi uzunluk, sıra/zaman/reserved alanları, SPS/PPS/IDR ve NAL sınırları geçti |
| Swift Release testleri | 37 kayıtlı test, 14 suite; 15 açık donanım/ekran/interop testi atlandı, 22 test çalışıp geçti |
| Yerel UKEY2 köprü testi | 20 sentetik oturumda kod anlaşması, onay kapısı, şifreli aktarım, replay ve girdi sınırları geçti |
| Python | 6 testten 4'ü geçti; gerçek kurulum için opt-in olan 2 test atlandı. İki yeni paketleme testi `-O` altında çalıştı; eski script ile ikisi de beklenen koruma eksikliğini yakaladı |
| Mac Release paketi | Derleme ve tam imza doğrulaması geçti; ana lisans ve üçüncü taraf bildirimleri pakette doğrulandı |
| Windows WPF çapraz derleme | Mac'te Release, 0 uyarı/hata; tek başına gerçek Windows doğrulaması değildir |
| Windows CI | [47370029861](https://github.com/osmanozbk/MacBridge/actions/runs/47370029861), `1718bed`: native DLL/WPF derleme, Schannel dinleyici regresyonu, UKEY2/framing, DNS-SD lifecycle, WPF geometri/klavye ve native geçersiz pencere/export kontrolleri geçti. Gerçek GPU/ekran aktarımı testi değil |
| Arşiv özeti / biçim | Dört SHA-256 yerel arşivle eşleşti; `git diff --check`, Python syntax ve shell syntax geçti; değişen C# bağlantı dosyalarında dotnet whitespace kontrolü geçti |

Yerel sandbox içindeki ilk Swift/kripto/imza kontrolleri sistem servislerine veya cache'e erişemedi. Aynı kontroller yetkili geliştirme ortamında tekrar çalıştırılıp geçti; sistem güven ayarı değiştirilmedi. Native bağımlılık derlemesinde upstream Protobuf CMake policy ve UKEY2 `nodiscard` uyarıları ile duplicate-library linker uyarısı görüldü; bütün derlemenin uyarısız olduğu iddia edilmez. Windows gerçek kullanıcı cihazında/GPU ile aktarım testi bu hazırlıkta yeniden yapılmadı. CI sonrasında iki C# dosyasına yalnız whitespace biçimlendirmesi uygulandı; boşluklardan arındırılmış içerik karşılaştırması davranış kodunun değişmediğini doğruladı.

## Sınırlı upstream advisory kontrolü

4 Aralık'ta [UKEY2](https://github.com/google/ukey2/security/advisories) ve [Abseil](https://github.com/abseil/abseil-cpp/security/advisories) yayınlanmış advisory sayfaları boştu; bu, bilinmeyen açık olmadığı anlamına gelmez. [Protobuf C++ JSON parser](https://github.com/protocolbuffers/protobuf/security/advisories/GHSA-h5g9-ghrj-76p5) ve [C++ bellek tüketimi](https://github.com/protocolbuffers/protobuf/security/advisories/GHSA-8gq9-2x98-w8hf) kayıtlarının ilan edilen eski etkilenen sürüm aralıkları kontrol edildi. Yerel pinned kaynak `GOOGLE_PROTOBUF_VERSION=7036002` (7.36.2); bu aralıklara girmiyor. Uygulama `libprotobuf-lite` ikili mesaj yolunu kullanır. Bu karşılaştırma bütün bağımlılıklar için otomatik SCA veya kaynak denetimi değildir. [BoringSSL güvenlik politikası](https://boringssl.googlesource.com/boringssl/+/HEAD/SECURITY.md) Chromium bildirim sürecine yönlendirir; buradan bütün açıklar için temiz sonucu çıkarılmadı.

## Git geçmişi ve yayın

Erişilebilir bütün yerel branch/tag geçmişindeki 630 dosya sürümü; PEM özel anahtar, GitHub/OpenAI/AWS/Slack token kalıpları açısından tarandı. Eşleşme çıkmadı. Bu, tüm sır biçimlerini kapsamaz; token geçerliliği için dış servislere istek gönderilmedi. Açık sertifika parmak izleri özel anahtar değildir.

Geçmişte commit yazar e-postası; belgelerde yerel kullanıcı dosya yolları, özel ağ IP'leri ve cihaz adları bulunur. Bunlar internet erişim anahtarı değildir, fakat public depo ile görünür olur. Son committe metin silmek eski commitleri temizlemez. Bu çalışma geçmişi yeniden yazmadı veya dalları silmedi.

İptal edilen tarayıcı denemesi `codex/browser-receiver-experiment` dalındadır; `main` üzerinde etkin değildir. Mevcut depoyu public yapmak o dalı ve tag'leri de görünür kılar. Bu yayında mevcut depo geçmişi korunur; iptal edilmiş dal desteklenen ürün değildir. Geçmişteki yazar e-postaları, yerel yollar ve özel ağ adresleri de görünür olacaktır. Geçmişi yeniden yazma veya branch silme yapılmadı.

## Kalan sınırlar

Farklı Windows GPU/DPI koşulları, eski Ethernet masaüstü kopmasının kök nedeni, fiziksel uyku/izin geri çekme ve uzun enerji/pil karşılaştırması açık kalır. Mac Developer ID/noter onayı sonradan tamamlandı; Windows paketi hâlâ imzasızdır. Mevcut [iş planı](work-plan.md) korunur. Bu inceleme bir üçüncü taraf güvenlik sertifikası veya bütün bağımlılıklar için güncel advisory taraması değildir.

## Yayın öncesi son kontrol

- README, Mac/Windows kurulum ve günlük kullanım rehberleri 0.1.9’a göre sadeleştirildi. Eski kurulum adımları ayrı tarihçe dosyalarına taşındı; test kayıtlarının tarihleri ve ölçüm sınırları korundu. [Belge dizini](README.md).
- MIT metni değişmedi. UKEY2, Protobuf, Abseil, BoringSSL ve utf8_range lisansları sabitlenmiş yerel kaynaklarla ve Mac paketindeki bildirimlerle karşılaştırıldı.
- Erişilebilir tüm branch/tag geçmişindeki 711 blob ve çalışma ağacındaki kaynaklar PEM özel anahtar, GitHub/OpenAI/AWS/Slack erişim tokenı kalıplarıyla tekrar tarandı; eşleşme çıkmadı. Bu, bütün sır biçimleri için garanti değildir. Yeni sertifika/CSR/provisioning dosyaları ve `.p8`/`.pem` de ignore kapsamına alındı; gerçek anahtarlar tarama için Keychain’den çıkarılmadı.
- Swift Release: 38 kayıtlı testten 23’ü geçti, 15 donanım/ekran/interop testi atlandı. Yeni kimliğin bellek içi import testi çalıştı; kullanıcı Keychain’ine yazmadı.
- Python: varsayılan 7 testin 5’i geçti; opt-in olan iki gerçek geçici kurulum testi ayrıca etkinleştirilip geçti. Böylece yedi kontrolün tamamı doğrulandı; kurulu kullanıcı uygulaması değiştirilmedi.
- Native UKEY2: 20 sentetik oturum, onay kapısı, şifreli kimlik aktarımı, replay ve girdi sınırları geçti. Beklenen replay reddi sırasında upstream hata satırları basılır; süreç başarılı biter.
- .NET localhost testlerinde parçalı video okuma, tahsis öncesi boyut kontrolü, zaman/sıra/NAL sınırları, 20 yetkili oturum, 20 yetkisiz istemci sonrası dinleyici hazır kalması, iptal ve port temizliği geçti. Native Windows decoder bu localhost testlerinde çalıştırılmadı.
- 219 yerel Markdown bağlantısı kontrol edildi; eksik hedef bulunmadı.
- Windows CI artık `main` hedefleyen pull request’lerde de çalışır. Salt okunur repo izni korunur; imzalama hesabı veya özel anahtar CI’ya eklenmedi.
- Swift/Windows medya, TLS ve kaynak ömrü yolları yeniden gözden geçirildi; bu son turda uygulamanın çalışma kodu değiştirilmedi. Gerekçeyi açıklayan eşzamanlılık/ABI yorumları korundu. Noter onaylı 0.1.9 paketi yeniden derlenmedi veya değiştirilmedi.

Önceki güvenlik bulgusu ve sınırlar yukarıdadır. Bu son kontrol, upstream bağımlılıkların tamamının yeni ve bağımsız bir güvenlik denetimi değildir.

### Windows runtime lisans düzeltmesi

Son CI artifact’i ayrıca açıldığında .NET/WPF ve apphost bildirimlerinin eksik olduğu görüldü. Ana MIT ve UKEY2 bildirimleri mevcuttu. `CopyDotNetNotices` publish hedefi bu dosyaları SDK’nın çözdüğü gerçek paketlerden `licenses/dotnet` altına kopyalar; runtime sürümü veya metin elle yazılmaz. Paketleme ve gerçek installer testleri runtime/WPF’nin üç lisans/bildirim dosyasını da zorunlu tutar. Çözülen 10.0.9 paketlerinde apphost’un iki metni runtime metinleriyle byte düzeyinde aynıdır; aynı içerik tekrar paketlenmez. SDK’ya kurulu apphost NuGet dizini metadata’sını taşımadığından ilk Windows CI kontrolü bu gereksiz ikinci kopyayı ararken durdu; hedef artık yalnız runtime paketlerini kullanır. SDK apphost metadata’sı boş bırakılan yerel self-contained publish ve üç dosyanın orijinal paketlerle byte eşliği geçti; gerçek Windows installer kabulü ayrıca CI’da sınanır.

Kaynak: [.NET runtime MIT lisansı](https://github.com/dotnet/runtime/blob/main/LICENSE.TXT), 4 Aralık 2026; kurulu SDK `Microsoft.NET.Sdk.FrameworkReferenceResolution.targets` içindeki `ResolvedRuntimePack`/`ResolvedAppHostPack` metadata’sı ve aynı NuGet paketlerinin orijinal lisans/bildirim dosyaları. Bu, uygulamanın medya/TLS çalışma kodunu veya Mac paketini değiştirmez.

Son Windows doğrulaması: [CI 47401588473](https://github.com/osmanozbk/MacBridge/actions/runs/47401588473), `9e6a56c`, başarılı. Native/WPF self-contained publish, eşleştirme/protokol, WPF geometri/klavye, lisans dosyaları zorunlu Setup/ZIP ve temiz kurulum–yeniden kurulum–kaldırma geçti. SDK önbellek göçü için ayrı opt-in adımlar bu koşuda kapalıydı. Gerçek kullanıcı cihazında GPU/netlik testi bu CI’nın kapsamında değildir.
