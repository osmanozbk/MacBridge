# Geliştirme ve doğrulama

## Ortam

6 Kasım 2026 tarihinde yerel komut çıktıları: Xcode 27.2 (27B52), Swift 6.4.2, arm64 macOS 27.2 hedefi, .NET SDK 10.0.301. Bunlar bu makinede gözlenen değerlerdir; tümü için ayrıca stable/beta yayın kanalı doğrulanmadı. Proje herhangi bir beta özelliği gerektirecek şekilde tasarlanmadı.

Mac uygulaması Swift tools 6.2 ve macOS 14+ derleme hedefi kullanır; Observation nedeniyle ilk iskeletin 13.0 alt sınırı yükseltildi. Full ürün desteği private sanal ekran deneyi sonrası kesinleşecek. Windows uygulaması ertelendi; şu an .NET kurulumu gerekmez. Windows sürümü, GPU modeli/sürücüsü ve monitör bilgisi alıcı aşamasında kaydedilecek.

## Mac

Proje kökünde:

```sh
swift build --package-path macOS --configuration release
sh scripts/build-macos.sh
open build/MacBridge.app
```

Swift paketi Xcode'da macOS/Package.swift ile de açılabilir. Script, Release binary'sini basit bir .app içine koyar ve yerel ad-hoc imza atar. Uygulama menü çubuğunda sanal ekran oluşturma/kaldırma, ekran ayarları ve çıkış öğelerini sunar. Ekran ana ekranın sağına yerleştirilir; çıkış oturumu durdurur. Cihaz listesi ve yayın başlatma işlevi henüz yoktur.

Şimdiki Info.plist yalnızca başlangıç kimliğini ve menü uygulaması davranışını içerir. Ekran yakalama eklenmeden önce kararlı bundle/signing kimliği, ilgili izinler ve gerçek app target gereksinimi değerlendirilir. SwiftPM iskeleti dağıtım paketi veya kalıcı izin yönetimi çözümü olarak sunulmaz. Gerektiğinde sade bir Xcode app target'a geçilir; proje üretim aracı bağımlılığı sırf bu amaçla eklenmez.

## Windows — sonraki aşama

Şu anda Windows projesi yoktur. Mac'teki sanal ekran, yakalama ve donanım kodlama deneyleri tamamlandıktan sonra alıcı geliştirilecek. WPF, TLS ve donanım decoder entegrasyonunun gerçek çalıştırma testi Windows bilgisayarda yapılır. Bu Mac üzerinde Windows uygulamasını çalıştırabildiğimiz varsayılmaz.

İlk Mac deneyleri için Windows gerekmez: ikinci ekran oluşturma/kaldırma, pencere taşıma, yakalama, donanım encoder seçimi ve yerel kaynak tüketimi burada sınanabilir. Windows olmadan uçtan uca gecikme, alıcıdaki netlik ve toplam sistem davranışı doğrulanmış sayılmaz.

## Çalışma biçimi

Küçük, tek amaca yönelik değişiklikler yap. İlgili platformun derlemesini al. Basit UI için ek mimari katman ekleme. Önemli iş mantığı UI dışına çıktığında dosya bazında ayır; gerçekten gerekmeden generic arayüz, servis container veya ortak modül oluşturma.

Testleri riskli davranışlara yönelt: kısmi paket okuma, aşırı boyut, kimlik reddi, timeout, kesilen oturum, tekrar durdurma ve kaynak temizliği. Sanal ekran köprüsü ve oturum yaşam döngüsü için odaklı Swift Testing testleri eklendi. Gerçek ekranı değiştirdikleri için açıkça etkinleştirilir ve aynı test grubunda sırayla çalışırlar.

```sh
MACBRIDGE_DISPLAY_TEST=1 swift test --package-path macOS --configuration release
```

Test 20 kez ekran oluşturup kaldırır; masaüstü kısa süreli yeniden düzenlenebilir. Varsayılan `swift test` bu donanım testlerini atlar; atlanmış test başarılı donanım doğrulaması sayılmaz. Test çalışırken uygulamadaki sanal ekran kapalı olmalı, başka ekran takılıp çıkarılmamalı.

## Doğrulama sınırları

İlk iskeletin derlenmesi, sanal ekranın veya aktarımın çalıştığı anlamına gelmez. Performans testi ancak gerçek pipeline olduğunda anlamlıdır. Başlangıç doğrulaması sonuçları docs/sources.md içinde tutulur. UI açma, VoiceOver ve karanlık/açık görünüm kontrolü yapılmadıysa açıkça belirtilir.

Geliştirme derlemesinin .build ve build çıktıları .gitignore kapsamındadır. Kaynak arşivi paylaşılırken bunlar eklenmez. Eşleştirme anahtarları, ekran görüntüleri ve Instruments izleri repoya konmaz; gerekiyorsa anonimleştirilmiş ölçüm özeti eklenir.
