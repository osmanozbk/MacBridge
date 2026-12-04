# Windows alıcısı

Mac’te çalışan uygulamaların ikinci ekran görüntüsünü gösterir. WPF pencereyi, native Media Foundation/Direct3D 11 bileşeni videoyu yönetir. İlk hedef Windows 11 x64’tür; ARM64 ve diğer Windows sürümlerinde çalışma doğrulanmadı.

## Hazır paketle kurulum

0.1.9 Setup EXE ve portable ZIP, .NET runtime ile native DLL’leri içerir. Çalıştırmak için Visual Studio, CMake veya .NET SDK kurmana gerek yoktur. Paket henüz imzasızdır; Windows güvenlik uyarısı gösterebilir. Herkese açık binary Release yayını henüz yoktur.

- **Setup:** kullanıcı klasörüne kurar, Başlat menüsü kısayolu ve kaldırma kaydı ekler. Yönetici yetkisi istemez.
- **Portable ZIP:** tamamını bir klasöre çıkarıp `MacBridge.Receiver.exe` dosyasını aç; yalnız EXE’yi ayırma.
- **Güncelleme:** uygulamayı kapatıp yeni Setup’ı aynı klasöre kur. Eşleştirme kaydı korunur.
- **Kaldırma:** Windows Ayarlar → Uygulamalar üzerinden kaldır. Eşleştirme/kimlik kayıtları otomatik silinmez.

[Paketleme ve doğrulama sınırları](../docs/installation-release.md).

## Bağlanma

1. İki bilgisayarı aynı yerel ağa bağla.
2. İlk kullanımda **Mac ile eşleştir…** seç. Mac’te **Ekran ekle…** ile alıcıyı bul; iki ekrandaki kısa kodu karşılaştırıp ikisinde de onayla.
3. Eşleştirmeden sonra **Bağlantıya hazır ol** seç ve Mac’ten bağlantıyı başlat.
4. **F11** tam ekranı açar, **Esc** geri döndürür. **Durdur** dinleyiciyi ve etkin bağlantıyı kapatır.

IP/sertifika taşıma günlük kullanımda gerekmez. Ağ değiştiğinde **Durdur → Ağı yenile → Bağlantıya hazır ol** sırasını kullan. **Mac’i unut…** kayıtlı eşin güvenini kaldırır. Yeni cihaz eşleştirmek öncekinin yerini alır.

Dinleyici kullanıcı başlatana kadar port açılmaz. Video TCP 54433, ilk eşleştirme TCP 54434 ve yerel keşif DNS-SD kullanır. Firewall kuralı otomatik eklenmez; Windows izin sorarsa yalnız kullanacağın yerel ağ için değerlendir. İnternete port yönlendirmesi gerekmez.

## Kaynaktan geliştirme

Gereken araçlar:

- .NET 10 **x64 SDK**.
- Visual Studio veya Build Tools: **Desktop development with C++**, x64 MSVC, Windows SDK ve **C++ CMake tools for Windows**.
- Git.

```powershell
git clone https://github.com/osmanozbk/MacBridge.git
cd MacBridge
dotnet run --project .\windows\MacBridge.Receiver.csproj -c Release
```

Güncellemek için uygulamayı kapat, repo klasöründe `git pull --ff-only` yap ve aynı komutu çalıştır. İlk native derleme bağımlılıkları indirdiğinden sonraki çalıştırmalardan uzun sürebilir. VS sürümü sabit bir kurulum yoluna bağlanmaz; script uygun kurulu araçları bulur ve uyumsuz CMake önbelleğini yeniler.

`MSB3073` genel bir alt komut hatasıdır. Asıl çıktıyı görmek için:

```powershell
powershell -NoProfile -File .\windows\build-native.ps1
```

Eksik C++/SDK iş yüklerini Visual Studio Installer’dan ekle. .NET 10 görünmüyorsa `dotnet --list-sdks` ile x64 SDK kurulumunu kontrol et. [Microsoft .NET Windows kurulumu](https://learn.microsoft.com/en-us/dotnet/core/install/windows).

## Paket üretme ve testler

NSIS 3.11+ yalnız Setup üretimi için gerekir:

```powershell
powershell -NoProfile -File .\windows\package.ps1
```

Çıktılar `build/distribution` altındadır: Setup EXE, portable ZIP ve SHA-256/boyut manifesti. Paket self-contained’dır; WPF için trimming veya Native AOT kullanılmaz. Gömülü .NET/WPF ve apphost lisansları `licenses/dotnet` altında bulunur; bu dosyalar eksikse paketleme durur.

[Windows build](https://github.com/osmanozbk/MacBridge/actions/workflows/windows.yml), native/WPF derlemesini, protokol/eşleştirme kontrollerini ve geçici klasörde kurulum–yeniden kurulum–kaldırma akışını sınar. Artifact’ler yedi gün tutulur. CI testleri gerçek cihazda GPU, görüntü netliği veya farklı DPI kabulü değildir.

## Geliştirici araçları

Manuel IP/sertifika alanları, TLS deneyi ve kare/zamanlama sayaçları günlük arayüzde gizlidir. Gerekirse PowerShell’de yalnız o başlatma için aç:

```powershell
cmd /c 'set "MACBRIDGE_DEVELOPER_TOOLS=1" && dotnet run --project .\windows\MacBridge.Receiver.csproj -c Release'
```

Bu bayrak güvenlik sınırı değildir; mTLS ve kayıtlı cihaz doğrulaması korunur. Video dinleyicisinde toplam süre veya bağlantı sayısı kotası yoktur. Yalnız geliştirici TLS tanılaması 15 dakika/16 denemeyle sınırlıdır.

[Önceki sürümlerin kayıtları](../docs/windows-history.md), [video protokolü](../docs/video-stream.md), [güvenlik](../docs/security.md).
