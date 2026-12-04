# Kurulum paketleri — 0.1.9

4 Aralık 2026. Paket hedefleri Apple Silicon Mac ve Windows x64’tür. Hazır uygulamaları kullanmak için Git, SDK veya terminal gerekmez. Herkese açık binary Release henüz yayımlanmadı.

## Mac

DMG’de uygulama, Applications kısayolu ve kurulum notu bulunur. ZIP kişisel `~/Applications` kurulumu için de kullanılabilir. Güncellemeden önce açık uygulamadan çıkılır. [Kurulum rehberi](macos-installation.md).

Derleme çıktısı `build/macos.noindex/MacBridge.app`, yerel installer hedefi `~/Applications/MacBridge.app` olur. Installer yalnız kendi doğrulanmış eski build kopyasını kaldırır; Keychain kimliğine, eşleştirmeye ve macOS izinlerine dokunmaz.

İlk eşleştirmede eksik Mac kimliği uygulama içinde hazırlanır. Mevcut BoringSSL bileşeni P-256/SHA-256, clientAuth ve bir yıl geçerli self-signed kimlik üretir. PKCS#12 yalnız bellekte, rastgele 256 bit parolayla Apple Security’ye aktarılır. Apple import uyumluluğu için zarf 3DES/PBES1 kullanır; bu, video aktarımının şifreleme algoritması değildir. Üretim UI aktörünün dışında yapılır; iptalde import edilmez ve eşzamanlı ilk kurulumda mevcut kimlik tekrar kontrol edilir. Yönetilen bellek kopyalarının anında bütünüyle sıfırlandığı garanti edilmez. Süresi dolmuş kimliği yenileme/kurtarma ayrı bakım işidir.

```sh
sh scripts/build-macos.sh
python3 scripts/install-macos.py
python3 scripts/package-macos.py
```

Son komut mevcut derlemeyi paketler; tek başına Apple’a yükleme veya noter onayı yapmaz. Yerel geliştirme imzası genel dağıtım imzasının yerine geçmez.

### Developer ID ve noter onayı

```sh
MACBRIDGE_SIGNING_IDENTITY='Developer ID Application: NAME (TEAM_ID)' sh scripts/build-macos.sh
sh scripts/notarize-macos.sh MacBridge-Notary
```

İmzalama script’i kimlik adı veya SHA-1 kabul eder, gerçek kimliği Keychain’den çözer. Developer ID için hardened runtime ve Apple zaman damgası kullanır. Özel anahtar Keychain’de kalır.

Noter hesabını bir kez kendi Terminal’inde hazırla:

```sh
xcrun notarytool store-credentials MacBridge-Notary --apple-id APPLE_ACCOUNT_EMAIL --team-id TEAM_ID
```

Yer tutucuları kendi hesap bilgilerinle değiştir. `--password` ekleme: araç gizli istemde [uygulamaya özel parolayı](https://support.apple.com/en-us/102654) sorar. Ana hesap parolanı kullanma; parolayı komut geçmişine, repoya veya sohbete koyma.

Noter script’i uygulamayı ZIP olarak gönderir, onay biletini uygulamaya ekler ve doğrular. Paketleri yeniden oluşturup DMG’yi de gönderir; DMG bileti doğrulanınca manifesti günceller. Paketleyicinin `--notarized-app` seçeneği geçerli uygulama bileti olmadan onaylı kurulum metni üretmez. Sonraki farklı bir ikili derlemesi için yeniden noter onayı gerekir.

Kaynak: [Apple komut satırı noter akışı](https://developer.apple.com/documentation/security/customizing-the-notarization-workflow), 4 Aralık 2026. Mevcut SDK ve macOS 14 hedefi değiştirilmedi.

### Doğrulanan paket

- Uygulama başvurusu `c603c446-1531-4a82-bbf1-f4b0d7a1e9c2`: **Accepted**.
- DMG başvurusu `b2b360de-1718-48a7-9a0a-26c28ee46603`: **Accepted**.
- İki Apple raporunda da `issues: null`. Yerel raporlar `build/notary-app-result.json` ve `build/notary-dmg-result.json` içindedir.
- Uygulama/DMG staple ve validate geçti. ZIP geçici klasöre açılıp içindeki uygulamanın strict/deep imzası ve bileti doğrulandı.
- Son DMG/ZIP SHA-256 ve boyutları manifestle eşleşti; `notarized: true`.
- Bu Mac’te Gatekeeper yürütme kontrolü `accepted`, kaynak `Notarized Developer ID` döndürdü. Güvenlik ayarı değiştirilmedi.

Çıktılar `build/distribution/MacBridge-0.1.9-macOS-arm64.dmg`, aynı adlı `.zip` ve `.json` dosyalarıdır. Başka temiz fiziksel Mac’te indirilmiş dosyayla ilk kurulum/izin kabulü yapılmış sayılmaz. Günlük kurulu kopya noter kontrolü sırasında değiştirilmedi.

## Windows

```powershell
powershell -NoProfile -File .\windows\package.ps1
```

Script x64 self-contained publish üretir, NSIS 3.11+ ile Setup ve portable ZIP oluşturur. .NET runtime, native DLL’ler, MIT ve üçüncü taraf lisans metinleri pakete dahildir. Gömülü .NET/WPF ve apphost lisans/bildirimleri kullanılan runtime paketlerinden `licenses/dotnet` altına kopyalanır; lisans eksikse paketleme reddedilir. WPF için trimming veya Native AOT kullanılmaz. Bundled .NET güvenlik yamaları yeni paket yayımlanarak taşınır; sistem .NET güncellemesi bu paketi güncellemez.

Setup `$LOCALAPPDATA/Programs/MacBridge` altına kurar; Başlat menüsü kısayolu ve HKCU kaldırma kaydı ekler. Yönetici, sistem servisi veya otomatik firewall kuralı istemez. Güncelleme aynı yola tekrar kurulumla yapılır; atomik rollback sunmaz. Kaldırıcı yalnız paket dosyalarını siler, bilinmeyen dosyaları ve eşleştirmeyi korur.

Çıktılar `MacBridge-0.1.9-win-x64-Setup.exe`, portable ZIP ve SHA-256/boyut manifestidir. Setup/EXE henüz imzasızdır; SmartScreen/Smart App Control kabulü garanti edilmez.

[CI 47375865096](https://github.com/osmanozbk/MacBridge/actions/runs/47375865096), `a531bd2`: native/WPF self-contained publish, NSIS paketleme, geçici boşluklu yola temiz kurulum, tekrar kurulum ve kaldırma geçti. Bilinmeyen dosya korundu. Schannel, eşleştirme, DNS-SD ve WPF geometri/klavye kontrolleri de geçti. Kullanıcı cihazında installer görsel akışı ve gerçek GPU aktarımı bu paket çalışmasında yeniden denenmedi.

## Diğer yerel kontroller

Yeni Mac kimliği bellekte SecPKCS12Import ile açıldı; clientAuth kabulü, serverAuth ve yanlış parola reddi geçti. Test varsayılan Keychain’e yazmaz, bellek içi import için macOS 15+ kullanır; ürün hedefi macOS 14 kalır. Native girdi sınırları ve 20 sentetik UKEY2 oturumu geçti.

Kişisel kurulumun iki gerçek geçici kurulum testi, yabancı bundle/debug imzası paketleme korumaları ve imza/dosya kontrolleri geçti. Spotlight ve Launch Services sorguları yalnız kurulu kopyayı döndürdü; görsel Spotlight listesi ayrıca doğrulanmadı. Temiz Mac, farklı GPU/DPI ve uzun enerji kabulü bu sonuçlara dahil değildir.

Son Windows doğrulaması: [CI 47401588473](https://github.com/osmanozbk/MacBridge/actions/runs/47401588473), `9e6a56c`, başarılı. Native/WPF self-contained publish, eşleştirme/protokol, WPF geometri/klavye, lisans dosyaları zorunlu Setup/ZIP ve temiz kurulum–yeniden kurulum–kaldırma geçti. SDK önbellek göçü için ayrı opt-in adımlar bu koşuda kapalıydı. Gerçek kullanıcı cihazında GPU/netlik testi bu CI’nın kapsamında değildir.
