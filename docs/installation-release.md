# Kurulum sürümü — 0.1.9

4 Aralık 2026. Hedef ilk paket Apple Silicon Mac ve Windows x64'tür. Günlük kullanım için SDK, Git veya terminal gerekmemelidir. Kaynaktan derleme ayrı geliştirici akışıdır. Yeni, genel imzalı sürüm henüz yayımlanmadı.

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

Developer ID Application adı `MACBRIDGE_SIGNING_IDENTITY` ile açıkça verildiğinde build script hardened runtime ve secure timestamp kullanır. Apple Development/ad-hoc yerel önizlemesi bu dağıtım imzası yerine geçmez. Mevcut Mac'te uygun Developer ID ve notary Keychain profili olmadan Apple'a dosya gönderilmez.

```sh
MACBRIDGE_SIGNING_IDENTITY='Developer ID Application: ...' sh scripts/build-macos.sh
sh scripts/notarize-macos.sh NOTARY_KEYCHAIN_PROFILE
```

İkinci komut Developer ID imzasını doğrular, uygulamayı Apple'a ZIP olarak gönderir, bileti uygulamaya ekler; paketleri yeniden oluşturur, DMG'yi de notarize/staple eder ve son SHA-256 manifestini günceller. Parola/API anahtarı komut satırına konmaz; notarytool Keychain profili önceden geliştirici tarafından hazırlanmalıdır. Apple hesabı/üyelik satın alma bu script'in işi değildir. Notarization hizmeti veya private CGVirtualDisplay uyumluluğu gerçek koşu olmadan geçmiş sayılmaz.

## Windows

`windows/package.ps1`, x64 self-contained publish klasörünü paketler. .NET runtime ve iki native DLL dahildir; WPF için trimming veya Native AOT eklenmedi. Paket boyutu artar, kullanıcının runtime kurma adımı kalkar. Mac'te çalışan bileşen eklenmez.

Ücretsiz NSIS 3.11+ yalnız paket üretme aracıdır. Setup EXE kullanıcı klasörüne kurar, Başlat menüsü kısayolu ve Uygulamalar'da kaldırma kaydı oluşturur; yönetici/sistem servisi istemez. Aynı klasöre tekrar kurulum güncelleme yoludur; uygulama önce kapatılmalıdır. Installer açık dosyada kopyalama hatasını bildirir; otomatik zorla süreç sonlandırmaz. Güncelleme atomik rollback sunmaz. Kaldırıcı yalnız paketteki dosyaları kaldırır, bilinmeyen dosyaları ve LocalApplicationData/sertifika deposundaki eşleştirmeyi korur. Otomatik firewall kuralı veya güvenlik ayarı değişikliği yapmaz.

```powershell
powershell -NoProfile -File .\windows\package.ps1
```

Çıktı: `MacBridge-0.1.9-win-x64-Setup.exe`, portable ZIP ve SHA-256/boyut manifesti. Hazır paket için Visual Studio/CMake/NSIS/.NET SDK gerekmez. Windows imzalama sertifikası henüz yapılandırılmadığından Setup/EXE imzasız önizlemedir; SmartScreen/Smart App Control kabulü garanti edilmez.

## Doğrulama ve kaynaklar

Yeni Mac kimliği yalnız bellek içinde SecPKCS12Import ile açıldı; clientAuth kabulü, serverAuth ve yanlış parola reddi geçti. Bu test varsayılan Keychain'e yazmaz; bellek içi import testi macOS 15+ API kullanır, ürün hedefi macOS 14 kalır. macOS 14 veya yeni temiz fiziksel Mac kabulü yapılmış sayılmaz.

Windows CI native DLL, Schannel, kısa kod, WPF kontrollerine ek olarak installer üretimi, temiz CI kullanıcısında boşluklu yola kurulum, tekrar kurulum, kaldırma ve bilinmeyen dosyanın korunmasını sınar. Sonuç alınmadan başarılı sayılmaz. Gerçek Windows GPU aktarımı bu paket testinin kapsamı değildir.

4 Aralık'ta okunan kaynaklar: [Apple SecPKCS12Import](https://developer.apple.com/documentation/security/secpkcs12import(_:_:_:)), kurulu SDK SecImportExport.h (`kSecImportToMemoryOnly`, macOS 15+), pinned BoringSSL `x509.h`/`pkcs8.h` API sözleşmeleri, [Microsoft self-contained yayın](https://learn.microsoft.com/en-us/dotnet/core/deploying/), [NSIS lisansı](https://nsis.sourceforge.io/License) ve [Modern UI](https://nsis.sourceforge.io/Docs/Modern%20UI%202/Readme.html). Yeni SDK veya minimum OS benimsenmedi: Xcode 27.2, Swift 6.4.2, macOS 14 hedefi korundu.
