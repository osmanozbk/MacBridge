> **4 Aralık 2026, 0.1.9:** İlk Mac kimliği uygulama içinde hazırlanır; derleme çıktısı `.noindex` klasöründedir. Windows self-contained installer/ZIP hazırlığı eklendi. Güncel akış ve doğrulama: [kurulum sürümü](installation-release.md). Aşağıdaki tarihli kayıtlar eski sürümlerin durumunu anlatır.

# Mac arayüzü ve kişisel kurulum — 0.1.8

11 Kasım 2026. Bu adım Windows erişimi olmadan Mac üzerinde tamamlandı. Windows alıcısı/protokolü değişmedi.

## Kurulum ve çalıştırma

Bu Mac'teki kurulu uygulama: `~/Applications/MacBridge.app`. Finder → kullanıcı klasörü → Applications üzerinden açılır; menü çubuğunda çalışır. Pencere kapanınca uygulama kapanmaz; tam çıkış menüdeki Çıkış ile yapılır.

Depodan güncelleme:

```sh
sh scripts/build-macos.sh
# Açık MacBridge'den önce Çıkış seçin.
python3 scripts/install-macos.py
```

Kurulum yöneticisi gerekmez; installer sadece kullanıcı klasörüne kopyalar. Kaynak ve hedef MacBridge bundle kimliğini ve code signature'ı doğrular; açık uygulamanın, başka bir uygulamanın veya debug izinli profil kopyasının üzerine kurulum yapmaz. Kopyayı önce geçici alanda doğrular. Hedefi değiştirirken hata olursa önceki bundle'ı geri koyar. Kurulum sonunda geçici klasör kaldırılır. Uygulama ayarları, Keychain kimliği/eşleştirmesi ve macOS güvenlik ayarları installer tarafından değiştirilmez. İzinlerin bütün cihazlarda kesin korunacağı taahhüt edilmez; bu Mac'teki kurulu kopyada “İzin hazır” görüldü.

Sürükle-bırak paketleri:

```sh
python3 scripts/package-macos.py
```

Çıktılar `build/distribution` altında `MacBridge-0.1.8-macOS-arm64.dmg`, aynı adlı ZIP ve boyut/SHA-256 manifestidir. DMG içinde MacBridge.app, Applications kısayolu ve Türkçe kurulum notu vardır. Sistem Applications klasörü yazma izni isteyebilir; ZIP içindeki uygulamayı `~/Applications` klasörüne kopyalamak kişisel alternatiftir. Paket notarization yapmaz, ağ servisi açmaz, dosya yüklemez veya güvenlik uyarılarını atlatmaz. Son çıktılar bu Mac'te üretilmiştir; Intel/universal paket değildir.

Kurulu macOS 27'nin önerdiği `diskutil image create from` aracı destekleniyorsa kullanılır. Eski hostlarda destek sorgusu başarısızsa `hdiutil create` kullanılır. Modern komutun yerel --help sözleşmesi okunup gerçek UDZO çıktısı doğrulandı. macOS 14'te paket oluşturma aracı ayrıca fiziksel cihazda denenmedi.

## İlk açılış ve arayüz

- Kısa Başlarken kartı isteğe bağlıdır. Anladım ile kapanır; yeniden açılışta tekrar çıkmaz. Sağ üstteki Kurulum ve yardım düğmesiyle rehbere her zaman ulaşılır.
- Ekran izni yoksa ana eylem Ekran izni ver olur. İzin otomatik istenmez; kullanıcı eylemiyle macOS akışı açılır. İzin verilmiş durumda Ekran ekle ana eylemidir.
- Rehber Mac izni, Windows alıcısı, kısa kodla ilk eşleştirme, yeniden bağlantı ve pencere/menü davranışını açıklar. Sürüm bilgisi gerçek bundle'dan okunur: 0.1.8 (8).
- Bağlantı hazırlanırken native progress ve Vazgeç gösterilir. Kullanıcının açık iptali kapalı bağlantı hatası gibi gösterilmez; gerçek timeout/hata görünür kalır. `DisplaySession` iptal edilmiş operation'ın sentetik `ProbeFailure` mesajını UI hatası olarak kaydetmez.
- 30/60 FPS tercihi yerelde saklanır; geçersiz kayıt 60 varsayılana döner. Yeni kare kuyruğu veya otomatik FPS algoritması yoktur.
- Rehberdeki Sistem/Açık/Koyu tercihi yalnızca MacBridge penceresi ve rehberine uygulanır. Sistem görünümü veya başka uygulamalar değiştirilmez. Varsayılan Sistem'dir; QA sonunda Sistem ve önceki 60 FPS seçimi geri bırakıldı.
- Orijinal geometrik uygulama simgesi eklendi. Çalışma anında simge oluşturulmaz; ICNS build kaynaklarına dahildir. Kaynak çizim aracı `scripts/make-app-icon.swift` içindedir, harici görsel veya SF Symbol uygulama simgesi olarak kullanılmadı.

Arayüz ayarları `AppStorage` ile UserDefaults'ta tutulur; kimlik/parmak izi bu ayarlara taşınmadı. Boşta yeni timer, keşif, ekran yakalama veya encoder çalıştırılmaz. Keşif sadece Ekran ekle açıldığında başlar.

## Doğrulama

- Mac Release derlemesi, normal Swift test paketi (36 kayıtlı test; opt-in hardware/ekran testleri bu koşuda devre dışı) ve sekiz gerçek yerel medya/hata senaryosu geçti (`build/video-check-jhy7cbga`). İki imzalı kurulum testi geçti. Windows GPU/arayüz kabulü yapılmadı.
- `MACBRIDGE_INSTALL_TEST=1 python3 tests/test_macos_install.py`: gerçek imzalı bundle ile temiz kurulum ve aynı bundle'ın tekrar kurulması; yabancı bundle'ın korunması. Geçici klasör kullanılır, uygulama başlatılmaz.
- Kurulu GUI'de ilk açılış kartı, kapatılması, yardımın tekrar açılması, sürüm bilgisi ve FPS seçiminin yeniden açılışta korunması görüldü. Açık/koyu ana ekran ve rehber ekran görüntüleri incelendi; metin ve eylemlerde çakışma görülmedi. Rehber uzun içeriği scroll içinde tutar. VoiceOver ile uçtan uca kullanım ve bütün erişilebilirlik yazı boyutları ayrıca doğrulanmadı.
- Ekran izni bu Mac'te zaten hazırdı. İzni geri çekerek/OS güvenlik ayarını değiştirerek yeni izin verilmemiş durumu denenmedi; o dal derlendi/koddan kontrol edildi. Yerel ağ izninin yeni cihazdaki ilk istemi ve Windows keşif/eşleştirmesi bu adımın gerçek cihaz kabulü değildir.
- Gerçek Windows yerine sadece localhost'ta kısa ömürlü TLS yanıtı vermeyen bir dinleyiciyle preparing/timeout/cancel kontrolü yapıldı. İlk UI denemesi 10 sn timeout'a ulaştı ve ekran oluşturulmadı. Sonraki iptal denemesinde kapalı bağlantı mesajı görünmesi bulundu; açık kullanıcı iptalinde bu mesajın bastırılması düzeltildi. Düzeltme sonrası GUI’de Vazgeç açıkça tıklandı; hata mesajı olmadan bağlantıya hazır durumuna dönüldü, sanal ekran oluşturulmadı, geçici dinleyici kapandı. Test host alanı temizlendi ve tanılama bölümü kapatıldı. TLS doğrulaması gevşetilmedi, yeni cihaz güveni kaydedilmedi.
- ZIP çıkarma ve DMG'yi salt okunur bağlama; bundle plist, ICNS, executable hash, nested code signature ve manifest SHA-256 kontrolü yapıldı. DMG sonrası detach edildi. Son iptal düzeltmesini içeren paketler yeniden kontrol edildi: kurulu bundle + ZIP + readonly DMG executable/plist/imza/simge/manifest aynı Release ile eşleşti. ZIP 1.71 MiB, DMG 1.73 MiB; SHA-256 değerleri yanlarındaki JSON dosyasındadır.

## Dağıtım sınırı

**Bu, çalışan kişisel geliştirme/önizleme paketidir; genel dağıtım sürümü değildir.** Yerel imza Apple Development türündedir. Bu Mac'in kullanılabilir imzalama kimliklerinde Developer ID Application bulunmadı. Developer ID + hardened runtime + secure timestamp + Apple notarization/stapling ve başka temiz Mac'te Gatekeeper kabulü açık kalır. Kullanıcıdan sertifika/hesap parolası istenmedi; Apple'a veya GitHub release'e binary yüklenmedi. Gatekeeper devre dışı bırakılmadı. Yeni paket oluşturulması bu kabulü tamamlamaz.

## Kaynak ve karar kaydı

11 Kasım UTC'de resmi kaynaklar okundu: [Apple onboarding HIG](https://developer.apple.com/design/human-interface-guidelines/onboarding) kısa, isteğe bağlı ve sonradan erişilebilir rehber önerir; kart bu nedenle ana işi engellemez. [AppStorage](https://developer.apple.com/documentation/swiftui/appstorage) UserDefaults değişimini view'a yansıtır (macOS 11+); yalnızca arayüz tercihleri saklanır. [preferredColorScheme](https://developer.apple.com/documentation/swiftui/view/preferredcolorscheme(_:)) enclosing presentation'a tercih uygular, nil sistemi izler (macOS 11+); ana ekran ve sheet ayrı uygulanır. [Apple notarization](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution) genel dağıtım için Developer ID ve notarization koşullarını açıklar; mevcut yerel geliştirme sertifikası bu gereksinimin yerine geçmez. macOS 14 minimum / Xcode 27.2 / Swift 6.4.2 hedefi değişmedi.

Son kurulu GUI boşta örneği: 10.011 sn, CPU ort %0.1 (bir çekirdek=100), RSS 103.17→103.19 MiB, tepe 103.19 MiB. Ham yerel dosya `build/ui018-idle-process.json`. Kısa örnek pil, physical footprint veya bütün sistem etkisi ölçümü değildir; önceki sürümle eş koşullu performans karşılaştırması sayılmaz. Uygulama Sistem görünümü / 60 FPS tercihiyle bağlantıya hazır, yakalama kapalı bırakıldı.
