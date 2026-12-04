# MacBridge Windows alıcısı

## Kurulum paketi — 0.1.9

Hazır Setup EXE veya portable ZIP, .NET runtime ve native DLL'leri içerir; .NET/Visual Studio kurmana gerek yoktur. Setup kullanıcı klasörüne kurar, Başlat menüsü kısayolu ve kaldırma kaydı oluşturur. Güncellemeden önce MacBridge'i kapatıp yeni Setup'ı aynı klasöre kur. Eşleştirme korunur. Paketler şu an imzasız önizlemedir; genel dağıtım imzası henüz yapılandırılmadı. [Paketleme, sınırlar ve testler](../docs/installation-release.md).

Aşağıdaki kaynak geliştirme komutları hazır paket kullanıcıları için gerekli değildir; eski framework-dependent paketlerin ayrı runtime gereksinimi tarihçedir.


## Güncel günlük arayüz — 3 Aralık

Mac tasarımıyla uyumlu koyu, sade pencere. İlk kullanımda **Mac ile eşleştir…**; kayıtlı cihazda **Bağlantıya hazır ol** kullanılır. Dinleme sırasında **Durdur**, pencere altında **Tam ekran (F11)**; Esc geri döndürür. **Ağı yenile** ağ değişince adresleri tekrar okur; dinleme açıksa önce durdur. **Mac’i unut…** mevcut güveni açık onayla kaldırır.

IP/sertifika alanları, manuel güven onayı, TLS testi, FPS ve kare/zamanlama sayaçları günlük ekranda gizli ve devre dışıdır. Kodları silinmedi. Gerekirse uygulama kapalıyken PowerShell'den yalnız alt süreç için geliştirici modunu aç:

```powershell
cmd /c 'set "MACBRIDGE_DEVELOPER_TOOLS=1" && dotnet run --project .\windows\MacBridge.Receiver.csproj -c Release'
```

Normal run/EXE açılışında, ortam bayrağı yoksa araçlar kapalıdır. Bayrak bir güvenlik/yetkilendirme mekanizması değildir; pinli mTLS korunur. Kaynak/derleme gereksinimleri değişmedi. [Tasarım ve doğrulama](../docs/ui-refresh.md).

Aşağıdaki eski sürüm bölümleri geliştirme tarihçesidir; günlük kullanımda parmak izi taşıma veya TLS deneyi başlatma gerekmez.

Native WPF alıcı başlangıcı: .NET 10, C#, bir pencere, F11 ile tam ekran geçişi ve Esc ile tam ekrandan çıkış. İlk gerçek cihaz hedefi Windows 11 x64; farklı mimari/sistemler doğrulanmadı.

**0.1.4 video deneyi eklendi; ilk gerçek Windows görüntüsü kullanıcı tarafından doğrulandı.** 0.1.3 sürümünde kalıcı kimlik, manuel iki taraflı eşleştirme ve mTLS tanılaması eklendi; 0.1.4 sürümünde H.264 çözme ve GPU sunumu kodu eklendi; GPU kullanım ölçümü, renk/netlik ve uzun kullanım kabulü ayrı yapılacak. Pencere durum metni bunu açıkça belirtir. Başlangıçta port açmaz; kullanıcı TLS deneyi başlatırsa seçilen yerel IP üzerinde 54433 en fazla 15 dakika dinlenir. Firewall kuralı eklemez, görüntü kaydetmez veya telemetri çalıştırmaz. Üçüncü taraf NuGet paketi yoktur. WPF pencereyi yönetir; video ayrı native Media Foundation/Direct3D 11 yolundan gösterilir. Native build başarısı gerçek GPU kullanımı kanıtı değildir.

## Windows bilgisayarda geliştirme

0.1.4 kaynaktan derlemede ayrıca Visual Studio Installer ile Desktop development with C++ ve Windows SDK gerekir. Hazır Windows CI paketini çalıştırmak için bu geliştirme araçları gerekmez.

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

Depo erişimi gerekiyorsa GitHub üzerinden kimlik doğrula; token veya parolayı proje dosyalarına koyma. Kopya zaten varsa yeniden clone yerine o klasörde `git pull --ff-only` kullan. Başarısız pull veya yerel değişiklikte zorla reset yapma.

## Sadece hazırlanan paketi açma

0.1.4 Windows build Actions işinde native DLL dahil geliştirme paketi üretilir. Artifact'in tamamını indir. Windows'a kopyalayıp ZIP'in tamamını çıkar; yalnızca EXE'yi ayırma. .NET 10 SDK yoksa x64 Desktop Runtime gerekir:

```powershell
winget install --id Microsoft.DotNet.DesktopRuntime.10 --exact
```

Çıkarılan klasörde MacBridge.Receiver.exe açılır. Bu paket self-contained değildir; .NET'i her uygulama kopyasına gömmez. İmzasız geliştirme çıktısıdır, kurulum/dağıtım sürümü değildir. Windows build/publish ilk gerçek doğrulamadan sonra alınmalıdır; Mac'te hazırlanan paket bir ön kontroldür.

## İlk Windows kontrolü

- Pencere hatasız açılıyor, eşleştirme ve görüntü alıcısı kontrolleri okunuyor mu?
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

Eski uygulamayı kapat, yeni paketi ayrı klasöre çıkar. Yerel IPv4 listesinden Windows Ethernet adresini seçip “TLS deneyi başlat” düğmesine bas. Gösterilen 64 karakterlik SHA-256 parmak izini Mac tarafına ilet. Süre dolarsa yeniden başlatma yeni pin üretir. Deney gerçek ekran aktarmaz. [Yöntem, sınırlar ve testler](../docs/tls-probe.md). 0.1.1 paketinin adı build/MacBridge.Receiver-tls-probe-win-x64.zip idi; güncel paket aşağıdaki 0.1.2 bölümündedir. Kaynaktan çalıştırma için git pull --ff-only sonrası yukarıdaki dotnet run komutu yeterlidir.


## 0.1.2 — daha uzun deney ve değişen IP

TLS tanılama dinlemesi 15 dakikadır; görüntü dinleyicisi kullanıcı Durdur diyene kadar açık kalır. Sürekli görüntü oturumu için 35 saniyelik kapanış kaldırıldı. Bağlantı başına 5 saniye, aynı anda 1 bağlantı ve toplam 16 deneme sınırı korunur. 16 deneme dolarsa dinleyici kapanır. Durdur ile kapatılabilir; normal pencere kapanışında iptal edilip sunucu kaynakları bırakıldıktan sonra pencere kapanır. OS zorla sonlandırması/logoff bu normal kapanış kontrolünün yerine geçmez.

Laptop/ağ değiştiğinde önce deneyi durdur, “Adresleri yenile” düğmesine bas, doğru yerel IPv4'ü seç ve deneyi tekrar başlat. Manuel yenileme önceki adres hâlâ mevcutsa seçimi korur; sürekli ağ taraması/polling eklenmedi. Her yeniden başlatmada yeni parmak izi oluşur. Yeni IP ve yeni parmak izi Mac tarafına bildirilmelidir; projede kullanıcıya ait adres sabitlenmez.

Akış artık iki platformun kaynaklarının Mac'te güncellenip private GitHub'a pushlanması, Windows'ta pull ve gerçek cihaz testi şeklindedir:

```powershell
git pull --ff-only
dotnet run --project windows/MacBridge.Receiver.csproj -c Release
```

Çalışan eski uygulamayı önce kapat. Yerel değişiklik varsa pull hatasını zorla reset ile geçme. Hazır x64 paketinin güncel adı build/MacBridge.Receiver-0.1.3-win-x64.zip; kaynak koddan denemede ZIP gerekmez.

Bu sürüm Mac'te win-x64 Release olarak derlendi; gerçek Windows arayüzünde yeni yenileme/kapanış davranışı henüz denenmedi. Yerel .NET testinde doğru/yanlış pin, açık bir TCP istemcisi varken iptal, 3 saniyede sunucunun durması, portun yeniden bağlanabilmesi ve yeni kimlikle tekrar başlatma kontrol edilir. 15 dakika boyunca bekleyen süre testi yapılmaz.


### İki cihaz bağlantı sonucu — 6 Kasım 2026

Kullanıcının Wi-Fi bağlı Windows laptopunda çalışan alıcıya Mac uygulamasından pin doğrulamalı TLS deneyi yapıldı; passed=true ve beklenen sabit test yanıtı alındı. Bu, gerçek TLS yolu için başarıdır; görüntü aktarımı, karşılıklı eşleştirme veya bütün Windows UI kontrolleri tamamlanmış sayılmaz. Ayrıntı: [TLS kaydı](../docs/tls-probe.md).


## Güncel 0.1.3 — kalıcı eşleştirme

Yukarıdaki 0.1.1/0.1.2 bölümleri eski davranışın tarihçesidir. Güncel uygulama Windows kimliğini CurrentUser sertifika deposunda korur; her deneyde pin değişmez. Başlat düğmesi, Mac parmak izi açıkça onaylanana kadar kapalıdır. Mac’te de Windows parmak izi onaylanmalıdır. Eski geçici Windows pinini kullanma. Adımlar, saklama sınırları ve test kanıtları: [Eşleştirme rehberi](../docs/pairing.md). Yeni Windows UI, CNG kalıcılığı ve Schannel mTLS kabulü kullanıcı cihazında doğrulanacak.


## 0.1.4 — video deneyi ve native derleme

Yeni “Görüntü alıcısını başlat” düğmesi, kayıtlı Mac kimliğiyle 1080p/30 veya 60 H.264 alır. Günlük aktarım süre sınırı olmadan çalışır; kullanıcı durdurması, bağlantı hatası veya Mac sistem olayıyla sona erer. Media Foundation/Direct3D 11 native DLL için .NET SDK yanında Visual Studio Installer’dan **Desktop development with C++** ve Windows SDK gerekir. `dotnet run` gerekli DLL’yi otomatik derler. Alternatif olarak depodaki elle başlatılan Windows build Actions işinin tüm artifact’i açılabilir; C++ geliştirme araçları o paketi çalıştırmak için gerekmez. Mac çapraz build’i DLL üretmez. [Profil, sınırlar ve gerçek doğrulama kaydı](../docs/video-stream.md).

İlk gerçek video sonucu: Mac’in 10 saniyelik sentetik deneyinde 254 kodlanan/decoder tarafından onaylanan kare ve temiz Mac ekran kapanışı raporlandı. Kullanıcı hareketli test görüntüsünü gördüğünü doğruladı; fiziksel gösterilen kare sayısı, GPU sayaçları ve enerji ölçümü alınmadı. [Gerçek cihaz kaydı](../docs/video-stream.md).

## 0.1.5 — tam görüntü alanı ve 60 FPS

F11 başlık/ayarlar/durum çubuğunu gizleyip videoyu tüm client alanına yayar. Esc veya tekrar F11 eski pencere durumunu geri getirir. Pencere modunda kayıtlı eşin ayarları kapalı başlar; görüntü alıcısı başlatıldığında da kapanır. Alıcı 1080p/30 ve 1080p/60 kabul eder; FPS Mac tarafından seçilir. Yeni Mac varsayılanı 60’tır. Native DLL dahil tüm uygulamayı güncelleyin. [Doğrulama ve sınırlar](../docs/fullscreen-60fps.md).

## 0.1.6 ölçüm sonucu

Oturum sonunda Gelen/Gösterilen yanında decoder çağrısı ortalama/maksimumu, kuyruk ortalaması ve TLS onay yazma süresi görünür. Esc ile tam ekrandan çıkıp sonuç metnini seçerek kopyalayabilirsin. [Sayaç anlamları ve kısa koşu](../docs/video-timing.md). Güncellemeden önce çalışan alıcıyı kapat; `git pull --ff-only` sonrası mevcut Release çalıştırma komutunu kullan.

## 0.1.7 — kısa kodla eşleştirme

1. Çalışan alıcıyı kapatıp güncel paketin **tamamını** aç. MacBridge.Pairing.dll ve ThirdPartyNotices.txt de pakette olmalıdır. Çalıştırmak için mevcut .NET 10 x64 Desktop Runtime yeterlidir; hazır pakette CMake/C++ SDK gerekmez.
2. Windows’ta **Mac ile eşleştir…** seç; Mac’te **Ekran ekle…** açıp Windows cihazını seç.
3. İki ekrandaki altı hane aynıysa iki tarafta **Kod aynı, eşleştir** seç. Kod girme/kopyalama yoktur. Kod farklıysa iptal et. Kayıtlı cihaz varsa yeni eşleştirme onun yerini alır.
4. Windows görüntü alıcısını otomatik açar; Mac alıcının hazır ilanını görünce ilk bağlantıyı tamamlar. Görüntü oturumu kullanıcı durdurana veya bağlantı kesilene kadar devam eder. Süreli geliştirici testleri ayrı kalır.
5. Sonraki bağlantıda Windows’ta görüntü alıcısını açıp Mac’te cihazı seçmek yeterlidir. IP değişse de kayıtlı TLS kimliği doğrulanır.

Eski parmak izi alanları “Cihaz eşleştirme ve tanılama” altında korunur. Keşif ilanı kimlik güveni değildir. Mac ve Windows’un aynı yerel ağda olması, yerel ağ erişimi ve Windows uygulamasının özel ağ güvenlik duvarı izni gerekir. Başarısız izin/keşif durumunda uygulama açık hata verir; güven sessizce kabul edilmez.

Kaynak koddan derleme artık **CMake 3.25+** da ister (Visual Studio Installer → C++ CMake tools for Windows). İlk derleme, commitleri sabit yerel UKEY2 bağımlılıklarını indirir; sonraki derlemeler artımlıdır. Uygulama çalışırken internet/hesap/Google servisi kullanılmaz. [Bileşen ve lisanslar](../pairing/README.md), [kabul kaydı](../docs/easy-pairing.md).

Kaynak koddan ilk 0.1.7 çalıştırmasında C++ bağımlılıkları da derlenir; CI'da bu aşama yaklaşık 8 dakika sürdü, bilgisayara göre değişir. Terminalde `.cc/.cpp/.lib` ilerlemesi uygulamanın yavaş açılması değil derlemedir. Sonraki derlemeler artımlıdır. Hazır paketi çalıştırma bu aşamayı tamamen atlar.

Güncel oturum davranışı ve doğrulama sınırları: [Sürekli aktarım](../docs/continuous-session.md).


## Visual Studio değişiminden sonra eski CMake önbelleği — 3 Aralık 2026

Native video DLL derlenip eşleştirme adımında “Visual Studio 17 2022 / could not find specified instance” çıkarsa, generated `build/pairing-native` ağacı eski Visual Studio kurulumunu tutuyor olabilir. Güncel script video ve eşleştirme için aynı vswhere seçimini kullanır: VS 2022 için v143 / Visual Studio 17 2022, VS 2026 için v145 / Visual Studio 18 2026; x64 ve instance yolu açıkça CMake'e verilir.

Seçilen Visual Studio'nun bundled CMake'i önceliklidir; uygun değilse PATH'teki sürüm kontrol edilir. **VS 2022 için CMake 3.25+, VS 2026 için CMake 4.2+** gerekir. Uygun CMake yoksa Installer'daki Windows için C++ CMake araçlarını kurma/güncelleme mesajı verilir. Kullanıcının PATH'i değiştirilmez.

Önbellekteki generator, platform veya instance farklıysa yalnızca yeniden üretilebilir `build/pairing-native` klasörü temizlenir; FetchContent alt derlemeleri de eski instance tutabildiğinden sadece üst CMakeCache dosyası silinmez. Bu durumda bağımlılıklar tekrar indirilebilir ve ilk derleme uzayabilir. Aynı seçimde sonraki derlemeler artımlıdır; her çalıştırmada temizlenmez. Kaynak dosyaları, Windows sertifika deposu ve eşleştirme kayıtları bu işlemden etkilenmez.

Güncelleme ve çalıştırma:

```powershell
git pull --ff-only
dotnet run --project .\windows\MacBridge.Receiver.csproj -c Release
```

Windows CI'daki isteğe bağlı `verify_cache_migration` kontrolü, geçersiz eski generator/instance ile gerçek native derlemeyi ve ikinci derlemede uyumlu önbelleğin korunmasını sınar. Laptopta gerçek çalıştırma ayrıca doğrulanır. Kaynaklar (3 Aralık UTC): [CMake VS 2026 generator](https://cmake.org/cmake/help/latest/generator/Visual%20Studio%2018%202026.html) desteği 4.2'de başlar ve instance seçimini tanımlar; [CMAKE_GENERATOR_INSTANCE](https://cmake.org/cmake/help/latest/variable/CMAKE_GENERATOR_INSTANCE.html) kuruluma bağlı build ağacını açıklar. Mac/runtime protokolü değişmez.

Doğrulama: `e6e83bf` için [47088933374 Windows CI koşusu](https://github.com/osmanozbk/MacBridge/actions/runs/47088933374) geçti. Gerçek runner Visual Studio 18 2026 x64 ve o kurulumun bundled CMake’ini seçti; geçersiz eski generator/instance ağacı ilk geçişte temizlendi, sonraki derlemelerde uyumlu önbellek/marker korundu. Native decoder, WPF, eşleştirme, soket/protokol ve mevcut yerleşim kontrolleri de geçti. Bu, laptopta uygulamanın/GPU’nun çalıştırıldığının yerine geçmez; kullanıcı cihazı sonucu ayrıca beklenir.


## 3 Aralık — günlük bağlantı ekranı

Kayıtlı Mac için **Bağlantıya hazır ol**, ilk bağlantı için **Mac ile eşleştir…** kullanılır. Mac'te **Ekran ekle…** ile Windows seçilir. Eşleştirme tamamlanınca görüntü alıcısı açılmaya devam eder; video dinlemesi Durdur ile kapatılır. IP seçimi gerekirse **Bağlantı ayrıntıları ve tanılama** altında bulunur.

Oturum sonucu ve Gelen/Gösterilen, decoder, kuyruk, TLS/ACK değerleri artık aynı tanılama bölümündeki seçilebilir metindedir. F11/Esc tam ekran davranışı korunur; oturum bittiğinde veya hata olduğunda durumun okunabilmesi için tam ekrandan çıkılır. Günlük durumda altta sade bağlantı yönergesi gösterilir; hata ayrıntıları açılır. Bu arayüzün gerçek cihaz kabulü, çapraz derlemeden ayrıdır. [Kapsam ve doğrulama](../docs/product-beta.md).


## 3 Aralık — bağlantı sayacı düzeltmesi

Görüntü alıcısında toplam başarılı bağlantı kotası yoktur. Eski 16 toplam deneme sayacı artık video yolunda kayıtlı Mac kimliği doğrulandığında sıfırlanır; normal yeniden bağlantılar bu kotayı tüketmez. Art arda 16 doğrulanmamış bağlantıda durdurma ve TLS tanılamasının 15 dakika/16 toplam deneme sınırı korunur. Günlük video aktarımında 30 dakika kapanışı yoktur. [Limit denetimi ve doğrulama](../docs/continuous-session.md#3-aralık--günlük-kullanım-limitlerinin-denetimi).
