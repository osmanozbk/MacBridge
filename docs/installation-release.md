# Kurulum sürümü — 0.1.9

4 Aralık 2026. Hedef ilk paket Apple Silicon Mac ve Windows x64'tür. Günlük kullanım için SDK, Git veya terminal gerekmemelidir. Kaynaktan derleme ayrı geliştirici akışıdır. Mac paketleri Developer ID ile imzalanıp Apple noter onayından geçti. Henüz herkese açık bir GitHub Release yayımlanmadı; Windows paketi imzasız önizlemedir.

## Mac

`sh scripts/build-macos.sh` çıktısı artık `build/macos.noindex/MacBridge.app` içindedir. Günlük uygulama `~/Applications/MacBridge.app` olarak kurulur. Build kopyası arama indeksinden ayrı tutulur; installer geliştirme kopyasının Launch Services kaydını kaldırıp kurulu kopyayı kaydeder. Eski `build/MacBridge.app` yalnız doğrulanmış, üretilmiş eski kopya olduğu durumda kaldırılır; kullanıcı uygulaması/Keychain kaydı silinmez. Bütün Spotlight indeksini sıfırlama veya proje kaynaklarını aramadan çıkarma yoktur.

İlk kısa kodlu eşleştirmede kimlik yoksa uygulama mevcut BoringSSL bileşeniyle P-256/SHA-256, clientAuth, bir yıl geçerli self-signed kimlik üretir. PKCS#12 yalnız bellek içinde Apple Security import'una aktarılır; dosya, komut satırı veya ağdan taşınmaz. Apple import uyumluluğu için PKCS#12 zarfında 3DES/PBES1 kullanılır; bu zarf video şifrelemesi değildir ve rastgele 256 bit parolayla yalnız süreç içindedir. Video pinli native mTLS olarak kalır. Kripto algoritması veya protokol tasarlanmadı, yeni runtime eklenmedi. Bu, mevcut yerel bileşenin ilk kurulum sorumluluğuna eklenen açık kullanımıdır.

Kimlik üretimi UI aktörünün dışında yapılır; kullanıcı iptal ettiyse import yapılmaz. Mevcut kimlik varsa yeniden üretilmez; eşzamanlı ilk kurulumlarda import öncesinde tekrar kontrol edilir. Sürekli açılış işi, ağ taraması veya yeni medya zamanlayıcısı yoktur. Yönetilen parola/PFX kopyalarının anında tamamen sıfırlandığı garanti edilmez. Bir yıl sonrası kimlik yenileme/kurtarma hâlâ ayrı bakım işidir.

```sh
sh scripts/build-macos.sh
python3 scripts/install-macos.py
python3 scripts/package-macos.py
```

DMG ve ZIP `build/distribution` içindedir. Mac'te .NET yardımcısı artık normal ilk kurulum gereksinimi değildir; eski araç yalnız geliştirici kurtarma/uyumluluk amacıyla korunur.

### Genel dağıtım imzası

Developer ID Application adı veya SHA-1 kimliği `MACBRIDGE_SIGNING_IDENTITY` ile açıkça verildiğinde build script hardened runtime ve secure timestamp kullanır. Kimlik önce Keychain listesinden çözülür; codesign'e SHA-1 verilir, böylece sertifika adındaki Türkçe karakterler komutun kimliği bulmasını engellemez. Apple Development/ad-hoc yerel önizlemesi bu dağıtım imzası yerine geçmez. Uygun Developer ID ve notary Keychain profili olmadan Apple'a dosya gönderilmez.

```sh
MACBRIDGE_SIGNING_IDENTITY='Developer ID Application: ...' sh scripts/build-macos.sh
sh scripts/notarize-macos.sh NOTARY_KEYCHAIN_PROFILE
```

İkinci komut Developer ID imzasını doğrular, uygulamayı Apple'a ZIP olarak gönderir, bileti uygulamaya ekler; paketleri yeniden oluşturur, DMG'yi de notarize/staple eder ve son SHA-256 manifestini günceller. Parola/API anahtarı komut satırına konmaz; notarytool Keychain profili önceden geliştirici tarafından hazırlanmalıdır. Apple hesabı/üyelik satın alma bu script'in işi değildir. Notarization hizmeti veya private CGVirtualDisplay uyumluluğu gerçek koşu olmadan geçmiş sayılmaz.

İlk noter hesabı kurulumu geliştiricinin kendi Terminal'inde yapılır:

```sh
xcrun notarytool store-credentials MacBridge-Notary --apple-id APPLE_ACCOUNT_EMAIL --team-id DEVELOPER_TEAM_ID
```

Yer tutucular kendi hesap bilgileriyle değiştirilir. `--password` verilmez: araç parolayı gizli istemde sorar. Apple hesabının ana parolası yerine [uygulamaya özel parola](https://support.apple.com/en-us/102654) kullanılır; parola sohbete, repoya veya komut geçmişine yazılmaz. Varsayılan doğrulama başarılı olduğunda profil Keychain'e kaydedilir. Sonraki notarization komutu bu profil adını kullanır. Kaynak: [Apple komut satırı noter akışı](https://developer.apple.com/documentation/security/customizing-the-notarization-workflow), 4 Aralık 2026; ZIP/app ve DMG bileti ayrı doğrulanır. SDK veya minimum macOS hedefi değiştirilmedi.

## Windows

`windows/package.ps1`, x64 self-contained publish klasörünü paketler. .NET runtime ve iki native DLL dahildir; WPF için trimming veya Native AOT eklenmedi. Paket boyutu artar, kullanıcının runtime kurma adımı kalkar. Mac'te çalışan bileşen eklenmez. Bundled .NET güvenlik yamaları yeni paket yayımlanarak taşınır; sistemin ayrı .NET güncellemesi bu paketi güncellemez.

Ücretsiz NSIS 3.11+ yalnız paket üretme aracıdır. Setup EXE kullanıcı klasörüne kurar, Başlat menüsü kısayolu ve Uygulamalar'da kaldırma kaydı oluşturur; yönetici/sistem servisi istemez. Aynı klasöre tekrar kurulum güncelleme yoludur; uygulama önce kapatılmalıdır. Installer açık dosyada kopyalama hatasını bildirir; otomatik zorla süreç sonlandırmaz. Güncelleme atomik rollback sunmaz. Kaldırıcı yalnız paketteki dosyaları kaldırır, bilinmeyen dosyaları ve LocalApplicationData/sertifika deposundaki eşleştirmeyi korur. Otomatik firewall kuralı veya güvenlik ayarı değişikliği yapmaz.

```powershell
powershell -NoProfile -File .\windows\package.ps1
```

Çıktı: `MacBridge-0.1.9-win-x64-Setup.exe`, portable ZIP ve SHA-256/boyut manifesti. Hazır paket için Visual Studio/CMake/NSIS/.NET SDK gerekmez. Windows imzalama sertifikası henüz yapılandırılmadığından Setup/EXE imzasız önizlemedir; SmartScreen/Smart App Control kabulü garanti edilmez.

## Doğrulama ve kaynaklar

Yeni Mac kimliği yalnız bellek içinde SecPKCS12Import ile açıldı; clientAuth kabulü, serverAuth ve yanlış parola reddi geçti. Bu test varsayılan Keychain'e yazmaz; bellek içi import testi macOS 15+ API kullanır, ürün hedefi macOS 14 kalır. macOS 14 veya yeni temiz fiziksel Mac kabulü yapılmış sayılmaz.

Windows CI native DLL, Schannel, kısa kod, WPF kontrollerine ek olarak installer üretimi, temiz CI kullanıcısında boşluklu yola kurulum, tekrar kurulum, kaldırma ve bilinmeyen dosyanın korunmasını sınar. Sonuç alınmadan başarılı sayılmaz. Gerçek Windows GPU aktarımı bu paket testinin kapsamı değildir.

4 Aralık'ta okunan kaynaklar: [Apple SecPKCS12Import](https://developer.apple.com/documentation/security/secpkcs12import(_:_:_:)), kurulu SDK SecImportExport.h (`kSecImportToMemoryOnly`, macOS 15+), pinned BoringSSL `x509.h`/`pkcs8.h` API sözleşmeleri, [Microsoft self-contained yayın](https://learn.microsoft.com/en-us/dotnet/core/deploying/), [NSIS lisansı](https://nsis.sourceforge.io/License) ve [Modern UI](https://nsis.sourceforge.io/Docs/Modern%20UI%202/Readme.html). Yeni SDK veya minimum OS benimsenmedi: Xcode 27.2, Swift 6.4.2, macOS 14 hedefi korundu.

## Bu Mac'te tamamlanan kontroller

0.1.9 `~/Applications/MacBridge.app` konumuna kuruldu; altı Python paket/kurulum kontrolü geçti. Swift 38 kayıtlı testin 15 opt-in ekran/donanım/interop kontrolü atlandı; yeni bellek içi kimlik testi çalıştı ve geçti. Native girdi/kapasite sınırları ve mevcut 20 UKEY2 sentetik oturumu geçti. Kurulu GUI'de sürüm 0.1.9 (9), ekran izni hazır ve yardım açma/kapama görüldü. Eşleştirme/izin silinmedi; aktarım veya sanal ekran başlatılmadı.

Spotlight `mdfind` ve Launch Services sorguları güncelleme sonrası yalnız `~/Applications/MacBridge.app` döndürdü. Eski `build/MacBridge.app` kaldırıldı; yeni `.noindex` derleme kopyası sonuçlara girmedi. Spotlight GUI aracı açılamadığı için görsel arama listesinin ayrıca kontrol edildiği iddia edilmez.

Mac DMG/ZIP oluşturuldu; ZIP içindeki sürüm, lisans bildirimleri ve iki paketin manifest boyut/SHA-256 değerleri doğrulandı. Mevcut Developer ID Application kimliği sayısı 0; notarization yapılmadı ve Apple'a dosya yüklenmedi. Paket kişisel önizleme geliştirme imzasını taşır. Windows [CI 47375865096](https://github.com/osmanozbk/MacBridge/actions/runs/47375865096), `a531bd2`, bütünüyle geçti: self-contained native/WPF publish, NSIS Setup ve portable ZIP, temiz CI kullanıcısında boşluklu yola kurulum, aynı yola yeniden kurulum, kaldırma ve ilgisiz dosyanın korunması. Schannel, kısa kod, DNS-SD ve mevcut WPF/native sınır kontrolleri de geçti. Kullanıcı cihazında installer görsel akışı ve gerçek GPU aktarımı yeniden denenmedi.

Kullanıcı aktif Apple Developer üyeliğini bildirdi. Xcode → Apple Accounts → takım → Manage Certificates açıldı; mevcut Apple Development/Apple Distribution kimlikleri görüldü fakat Developer ID Application üretme seçeneği araçta pasif geldi. Kullanıcıdan bu adımı yerel Xcode'da kontrol etmesi istendi. Yeni sertifika veya notary kimliği henüz oluşturulmadı; parola/özel anahtar talep edilmedi. Apple Distribution, Developer ID Application yerine kullanılmaz.

Sonraki hesap kurulumu: kullanıcı web portalında Account Holder olarak doğrulandı; Xcode'daki Admin etiketi yetkisizlik kanıtı değildir. Kullanıcı bu Mac'te CSR oluşturup Developer ID Application sertifikasını login Keychain'e ekledi. Salt okunur `security find-identity -v -p codesigning` kontrolü geçerli Developer ID kimliğini buldu. Yukarıdaki kimlik sayısı 0 kaydı ilk paket hazırlığına aittir. `MacBridge-Notary` profili henüz bulunmadı; Apple'a notarization dosyası gönderilmedi. Developer ID derlemesi ve imzalama tamamlandı. Kullanıcı macOS anahtar kullanım iznini verdi; `codesign --verify --deep --strict` geçti. İmza yetkilisi Developer ID Application, takım 9BX26L9XCA, hardened runtime ve Apple zaman damgası doğrulandı. Yeni DMG/ZIP bu imzalı uygulamadan hazırlanır; noter onayı ve stapling henüz tamamlanmadı. Günlük kurulu kopya bu aşamada değiştirilmedi.

### Apple'a ilk gönderim

Kullanıcı `MacBridge-Notary` hesabını kendi Terminal'inde gizli parola istemiyle doğrulayıp Keychain'e kaydetti. 4 Aralık 2026'da imzalı uygulama ZIP'i Apple'a yüklendi: `c603c446-1531-4a82-bbf1-f4b0d7a1e9c2`. İlk gözlemde durum `In Progress`; bu bekleme kabul veya ret sonucu değildir. Sonuç, `xcrun notarytool info GONDERIM_ID --keychain-profile MacBridge-Notary` ile aynı başvuru üzerinden okunabilir. Aynı uygulamayı sırf bekleme uzadığı için yeniden göndermek gerekmez.

Paketleyici `--notarized-app` seçeneğinde önce uygulamanın stapled biletini doğrular; doğrulanmayan uygulama için onaylı kurulum metni üretmez. Son dağıtım manifesti ancak DMG bileti de başarıyla doğrulandıktan sonra `notarized: true` olur. Python `-O` altında yabancı paket, debug imzası ve eksik noter bileti reddi için üç paket koruma testi geçti. Bu değişiklikler uygulama çalışma zamanına veya medya hattına ek iş getirmez.

### Tamamlanan noter onayı

4 Aralık 2026: uygulama başvurusu `c603c446-1531-4a82-bbf1-f4b0d7a1e9c2` ve DMG başvurusu `b2b360de-1718-48a7-9a0a-26c28ee46603` Apple tarafından `Accepted` olarak sonuçlandı. İki JSON raporunda da `issues: null`; raporlar yerel `build/notary-app-result.json` ve `build/notary-dmg-result.json` dosyalarındadır. Önceki bekleme kayıtları tarihsel aşamalardır.

Uygulama ve DMG için staple/validate geçti. ZIP geçici klasöre açıldı; içindeki uygulamanın strict/deep kod imzası ve stapled bileti doğrulandı. Son DMG/ZIP boyut ve SHA-256 değerleri manifestle eşleşti; manifest `notarized: true`. Bu Mac'te `spctl --assess --type execute --verbose=2` sonucu `accepted`, kaynak `Notarized Developer ID` oldu. Gatekeeper veya güvenlik ayarları değiştirilmedi. Başka temiz fiziksel Mac üzerinde indirilmiş dosyayla kurulum/izin kabulü yapılmış sayılmaz.

Paketler `build/distribution/MacBridge-0.1.9-macOS-arm64.dmg` ve aynı adlı `.zip` dosyalarıdır. Günlük kurulu kopya bu kontrol sırasında değiştirilmedi; GitHub Release veya public repo yayını yapılmadı. Sonraki kaynak değişikliğinden sonra yeniden derlenen/imzalanan uygulama için yeni noter onayı gerekir; bu bilet gelecekteki farklı ikililere otomatik taşınmaz.
