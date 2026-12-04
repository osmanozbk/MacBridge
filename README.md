# MacBridge

Windows bilgisayarını Mac’inin ikinci ekranı olarak kullan. MacBridge, Mac’te oluşturduğu genişletilmiş masaüstünü aynı yerel ağdaki Windows alıcısına aktarır. Uygulamalar, klavye ve trackpad Mac’te kalır.

Mac tarafında düşük pil, CPU ve bellek tüketimi önceliklidir. Görüntü dosyaya kaydedilmez; bulut hesabı, telemetri veya aracı sunucu yoktur.

## Nasıl çalışır?

- Mac’te 1920 × 1080 sanal ekran oluşturulur. ScreenCaptureKit görüntüyü yakalar, VideoToolbox donanım H.264 kodlamasını yapar.
- Windows alıcısı görüntüyü Media Foundation ve Direct3D 11 ile gösterir. **F11** tam ekranı açar, **Esc** geri döndürür.
- Cihazlar yerel ağda bulunur. İlk bağlantıda iki ekrandaki kısa kod karşılaştırılıp onaylanır; sonraki bağlantılarda IP veya parmak izi taşımak gerekmez.
- Görüntü, kayıtlı cihaz kimlikleriyle karşılıklı TLS üzerinden aktarılır. Bağlantı kesildiğinde, Mac kilitlendiğinde veya uykuya geçtiğinde oturum durur; kendiliğinden yeniden başlamaz.

## Durum ve gereksinimler

**0.1.9 kişisel kullanım/önizleme sürümüdür.** Wi-Fi ve Ethernet üzerinden gerçek aktarım denendi. Wi-Fi laptopta 30 dakikalık koşu 85.514 alınan ve gösterilen kareyle tamamlandı; ortalama 47,5 FPS. Gerçek akıcılık ağ, içerik ve donanıma bağlıdır. [Ölçüm kaydı](docs/wifi-long-validation-20261203.md).

| Platform | Gereksinim ve sınır |
| --- | --- |
| Mac gönderici | Paket Apple Silicon içindir. Derleme hedefi macOS 14+; sanal ekran için private `CGVirtualDisplay` kullanılır. Bütün macOS sürümlerinde uyumluluk doğrulanmadı. |
| Windows alıcı | x64; gerçek cihaz denemeleri Windows 11 üzerinde yapıldı. Media Foundation/Direct3D 11 ve uygun ekran sürücüsü gerekir. |
| Ağ | Aynı yerel ağ; Wi-Fi veya Ethernet. İnternet üzerinden bağlantı desteklenmez. |

Mac DMG/ZIP, Developer ID ile imzalanmış ve Apple noter onayından geçmiştir. Windows Setup/ZIP, .NET runtime ve native DLL’leri içerir; paketler henüz imzasızdır. Herkese açık binary Release yayını henüz yoktur. [Paketleme ve doğrulama](docs/installation-release.md).

Ses, uzaktan klavye/fare, çoklu alıcı, HDR/4K ve tarayıcı alıcısı kapsam dışındadır. Farklı GPU/DPI koşulları, gerçek uyku/izin geri çekme ve uzun pil karşılaştırmaları tamamlanmadı. [Bilinen sınırlar ve kalan işler](docs/work-plan.md).

## Bağlanma

1. Windows alıcısında ilk kullanım için **Mac ile eşleştir…** seç.
2. Mac’te MacBridge’i aç. Gerekirse **Ekran izni ver…** üzerinden macOS ekran kaydı iznini ver; yerel ağ izni istenirse onayla.
3. **Ekran ekle…** ile Windows bilgisayarını bul. İki cihazdaki kodu karşılaştırıp ikisinde de onayla.
4. Sonraki kullanımlarda Windows’ta **Bağlantıya hazır ol**, Mac’te **Ekran ekle…** seç.
5. Mac pencerelerini ikinci masaüstüne taşı. Bitirince **Bağlantıyı kes** seç; sanal ekran da kaldırılır.

Mac penceresini kapatmak uygulamayı kapatmaz; menü çubuğundan yeniden açabilir veya **Çıkış** seçebilirsin. Aynı anda tek Windows bilgisayarı kaydedilir. [Kullanım ve bağlantı yardımı](docs/personal-use.md).

## Kaynaktan derleme

### Mac

Xcode, Swift tools 6.2+ ve CMake 3.25+ gerekir. İlk derleme eşleştirme bileşenlerinin sabitlenmiş kaynaklarını indirir.

```sh
git clone https://github.com/osmanozbk/MacBridge.git
cd MacBridge
sh scripts/build-macos.sh
open build/macos.noindex/MacBridge.app
```

Yerel Apple Development kimliği yoksa derleme ad-hoc imzalanır; bu, resmî dağıtım imzasının yerine geçmez. İlk eşleştirmede cihaz kimliği uygulama içinde hazırlanıp Keychain’e kaydedilir; son kullanıcı için .NET veya sertifika dosyası kurulumu gerekmez. [Mac geliştirme](docs/development.md), [kurulum](docs/macos-installation.md).

### Windows

.NET 10 **x64 SDK**, Visual Studio veya Build Tools içindeki **Desktop development with C++**, Windows SDK ve CMake araçları gerekir. Bunlar hazır paketi çalıştırmak için gerekli değildir.

```powershell
git clone https://github.com/osmanozbk/MacBridge.git
cd MacBridge
dotnet run --project .\windows\MacBridge.Receiver.csproj -c Release
```

Native DLL’ler ilk derlemede hazırlanır. [Windows kurulum ve geliştirme rehberi](windows/README.md).

## Geliştirme

```sh
swift test --package-path macOS --configuration release
python3 -m unittest discover -s tests -p 'test_*.py'
```

Donanım, ekran ve birlikte çalışabilirlik testleri ayrıca etkinleştirilir. Geliştirici araçları günlük arayüzde gizlidir; `MACBRIDGE_DEVELOPER_TOOLS=1` ile açılır. Günlük aktarımda toplam süre kotası yoktur; süreli deneyler ayrı geliştirici modlarıdır.

Kaynaklar `macOS/`, `windows/` ve yalnız ilk kimlik/eşleştirme için kullanılan `pairing/` altında bulunur. [Mimari](docs/architecture.md), [performans yöntemi](docs/performance.md), [belge dizini](docs/README.md).

## Katkı ve lisans

Katkılar için [CONTRIBUTING.md](CONTRIBUTING.md), güvenlik açıkları için [SECURITY.md](SECURITY.md) yönergelerini kullan.

Ana proje [MIT lisanslıdır](LICENSE). UKEY2, BoringSSL, Protobuf ve Abseil kendi lisanslarını korur; paketlere üçüncü taraf lisans metinleri eklenir. Windows paketinde gömülü .NET/WPF ve apphost bildirimleri de `licenses/dotnet` altında bulunur. Kaynak, sürüm ve lisans bilgileri [pairing/README.md](pairing/README.md) içindedir.
