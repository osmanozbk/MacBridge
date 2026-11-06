# MacBridge Windows alıcısı

Native WPF alıcı başlangıcı: .NET 10, C#, bir pencere, F11 ile tam ekran geçişi ve Esc ile tam ekrandan çıkış. İlk gerçek cihaz hedefi Windows 11 x64; farklı mimari/sistemler doğrulanmadı.

**Bu sürüm henüz Mac görüntüsü almaz.** 0.1.1 sürümünde süreli TLS bağlantı deneyi eklendi; karşılıklı eşleştirme, H.264 çözme ve GPU sunumu sonraki geliştirmelerdir. Pencere durum metni bunu açıkça belirtir. Başlangıçta port açmaz; kullanıcı TLS deneyi başlatırsa seçilen yerel IP üzerinde 54433 en fazla iki dakika dinlenir. Firewall kuralı eklemez, görüntü kaydetmez veya telemetri çalıştırmaz. Üçüncü taraf NuGet paketi yoktur. WPF pencere göstermek içindir; donanım decoder uygulanmış sayılmaz.

## Windows bilgisayarda geliştirme

PowerShell'de .NET 10 SDK'yı Microsoft'un resmi paketinden kur:

```powershell
winget install --id Microsoft.DotNet.SDK.10 --exact
```

SDK, gereken Desktop Runtime'ı da içerir. Kurulum sonrası terminali yeniden açıp `dotnet --info` ile kontrol et. WinGet yoksa [Microsoft .NET Windows kurulumunu](https://learn.microsoft.com/en-us/dotnet/core/install/windows) kullan. Visual Studio zorunlu değildir.

Git kurulu bir Windows terminalinde istediğin çalışma klasöründe:

```powershell
git clone https://github.com/osmanozbk/MacBridge.git
cd MacBridge
dotnet run --project windows/MacBridge.Receiver.csproj --configuration Release
```

Depo private olduğu için GitHub hesabınla erişim gerekir; token veya parolayı proje dosyalarına koyma. Kopya zaten varsa yeniden clone yerine o klasörde `git pull --ff-only` kullan. Başarısız pull veya yerel değişiklikte zorla reset yapma.

## Sadece hazırlanan paketi açma

Mac'te `build/MacBridge.Receiver-win-x64.zip` geliştirme paketi üretildi. Windows'a kopyalayıp ZIP'in tamamını çıkar; yalnızca EXE'yi ayırma. .NET 10 SDK yoksa x64 Desktop Runtime gerekir:

```powershell
winget install --id Microsoft.DotNet.DesktopRuntime.10 --exact
```

Çıkarılan klasörde MacBridge.Receiver.exe açılır. Bu paket self-contained değildir; .NET'i her uygulama kopyasına gömmez. İmzasız geliştirme çıktısıdır, kurulum/dağıtım sürümü değildir. Windows build/publish ilk gerçek doğrulamadan sonra alınmalıdır; Mac'te hazırlanan paket bir ön kontroldür.

## İlk Windows kontrolü

- Pencere hatasız açılıyor ve aktarımın henüz kullanılamadığı okunuyor mu?
- Tam ekran düğmesi ve F11 çalışıyor mu, Esc eski pencere durumuna dönüyor mu?
- Pencere büyütülmüşken tam ekrana girip çıkınca önceki duruma dönüyor mu?
- Alt+F4/normal kapatma işlemi süreci bitiriyor mu?
- 100/150/200% ölçek, küçük pencere, sistem yüksek kontrast ve klavye Tab/Enter dolaşımı düzgün mü?

Bu kontroller Mac'te geçti sayılmaz. Sonuçta Windows sürümü, x64/ARM64, GPU modeli ve monitör/ölçek kaydedilmeli. Gerçek Windows'a erişim sağlanana kadar görsel kalite, klavye/tam ekran ve donanım davranışı doğrulanmamıştır. Basit UI iskeleti için göstermelik test projesi eklenmedi.

## Mac'te yalnızca çapraz derleme

```sh
dotnet build windows/MacBridge.Receiver.csproj -c Release -r win-x64 --self-contained false
dotnet publish windows/MacBridge.Receiver.csproj -c Release -r win-x64 --self-contained false -o build/windows-x64
```

EnableWindowsTargeting, Microsoft Windows hedef paketlerinin Mac'e indirilmesini sağlar; WPF'yi macOS'ta çalıştırmaz. Kaynakta özel PackageReference yoktur; SDK'nın resmi Microsoft hedef/runtime paketleri normal restore sırasında NuGet üzerinden gelebilir. bin/obj/build Git'e girmez.

## Kaynaklar ve doğrulama — 6 Kasım 2026

- [WPF overview](https://learn.microsoft.com/en-us/dotnet/desktop/wpf/overview/): WPF yalnızca Windows'ta çalışır; XAML ve küçük code-behind bu başlangıç için yeterlidir.
- [NETSDK1100](https://learn.microsoft.com/en-us/dotnet/core/tools/sdk-errors/netsdk1100): Windows dışı derleme için EnableWindowsTargeting.
- [Desktop SDK](https://learn.microsoft.com/en-us/dotnet/core/project-sdk/msbuild-props-desktop): Microsoft.NET.Sdk, Windows TFM, UseWPF ve WinExe; varsayılan XAML dosya dahil etme kuralları kullanıldı.
- [Windows .NET kurulumu](https://learn.microsoft.com/en-us/dotnet/core/install/windows): resmi .NET 10 SDK/DesktopRuntime WinGet kimlikleri; SDK ayrıca runtime içerir.

Yerel .NET SDK 10.0.301 ile win-x64 Release build ve framework-dependent publish geçti: 0 uyarı, 0 hata. Windows PE x64 apphost ve gerekli yönetilen dosyalar üretildi. Gerçek Windows açılışı, tam ekran, DPI, decoder ve ağ testi yapılmadı. .NET SDK zaten Mac'te vardı; Windows kurulumları bu oturumda yapılmadı.


### Kullanıcı cihaz doğrulaması — 6 Kasım 2026

Kullanıcı Windows üzerinde uygulamayı açtı ve pencere/F11 ile tam ekran/Esc ile çıkış kontrolüne “çalışıyor” yanıtını verdi. Bu sonuç kullanıcı beyanına dayanır; ajan Windows masaüstünü görmedi. Kesin Windows sürümü, GPU ve ölçek henüz kaydedilmedi. DPI/yüksek kontrast, büyütülmüş pencereden dönüş, decoder ve ağ testleri açık kalır. Önceki paragraftaki “yapılmadı” kaydı yerel Mac oturumunun sınırıdır; açılış ve temel tam ekran artık kullanıcı tarafından doğrulandı.


## 0.1.1 — TLS deneyi

Eski uygulamayı kapat, yeni paketi ayrı klasöre çıkar. Yerel IPv4 listesinden Windows Ethernet adresini seçip “TLS deneyi başlat” düğmesine bas. Gösterilen 64 karakterlik SHA-256 parmak izini Mac tarafına ilet. Süre dolarsa yeniden başlatma yeni pin üretir. Deney gerçek ekran aktarmaz. [Yöntem, sınırlar ve testler](../docs/tls-probe.md). Yeni paket: build/MacBridge.Receiver-tls-probe-win-x64.zip. Kaynaktan çalıştırma için git pull --ff-only sonrası yukarıdaki dotnet run komutu yeterlidir.
