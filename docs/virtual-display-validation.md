# Sanal ekran doğrulaması — 6 Kasım 2026

## Uygulanan bölüm

Mac menüsünde sanal ekran oluşturma/kaldırma ve ekran ayarlarına geçiş var. Ekran 1920 × 1080, 1×, 60 Hz moduyla oluşturulur; bu değer video aktarımında 60 FPS elde edildiği anlamına gelmez. Public CoreGraphics işlemi ekranı ana ekranın sağına genişletilmiş masaüstü olarak alır. Fiziksel ekranın çözünürlüğü bilerek değiştirilmez. Oluşturma sırasında macOS geçici olarak yansıtma seçebildiğinden kısa bir yeniden düzenleme görülebilir.

Private sistem sınıfları ve kullanılan ABI imzaları önce kontrol edilir. Hata kullanıcıya menü durumunda gösterilir. Ekran nesnesi ARC ile oturum boyunca tutulur; kaldırmada bırakılır. Ana ekran düzeni kalıcı kaydedilmez. Çıkış kodu oturumu durduracak şekilde uygulandı; menüden çıkışın görsel doğrulaması henüz yoktur.

## Gerçek test ortamı ve sonuç

- Yerel arm64 macOS 27.2 grafik oturumu, Xcode 27.2 / Swift 6.4.2, Release derleme.
- 20 oluşturma/kaldırma döngüsü başarıyla tamamlandı. Her döngüde 1080p boyut, yansıtma olmaması, yalnızca bir ek ekran, çift başlatmanın aynı ekranı koruması, çift kaldırmanın güvenli olması ve online ekran kümesinin başlangıç durumuna dönmesi kontrol edildi.
- CoreGraphics'in aynı süreçte eski ekran listesini döndürdüğü durum, ayrı bir yerel süreçten ekran listesi okunarak karşılaştırıldı. Gerçek sistem durumu ve yerel önbellek ayrımı doğrulandı.
- Kalıcı arka plan taraması eklemek yerine oluşturma/kaldırma geçişlerinde sınırlı boş public yapılandırma işlemiyle eşitleme uygulandı. Tek başına nesne referansını bırakmak bu sürümde güvenilir yerel durum doğrulaması sağlamıyordu.
- Menü oturumunun anında iptal edilmesi ve normal başlat/durdur akışı da geçti. Son doğrulama: 3 Swift Testing testi başarılı, toplam yaklaşık 33 saniye; 20 döngü bu test grubunun içindedir.

## Henüz doğrulanmayanlar

Arayüz kontrol aracı iki denemede zaman aşımına uğradı. Uygulama açılış komutu başarılı olsa da menü görünümü, VoiceOver, açık/koyu görünüm, Sistem Ayarları ekranı, gerçek pencere taşıma/geri dönüş, uyku/uyanma ve çökme senaryoları görsel olarak doğrulanmadı.

20 döngü sonucu bellek sızıntısızlığı veya düşük enerji tüketimi garantisi değildir. CPU, fiziksel bellek, WindowServer ve pil karşılaştırması yapılmadı. Bu kayıt sanal ekran aşamasına aittir. Sonraki adımda yerel yakalama/kodlama kodu eklendi; güncel doğrulama sınırları capture-validation.md içindedir. Ağ aktarımı henüz yoktur. Kullanılan sistem dışındaki macOS sürümleri test edilmedi.

## Elle kontrol

1. Uygulamayı aç, menüden “Sanal ekran oluştur” seç.
2. “Ekran ayarlarını aç…” ile MacBridge ekranının ayrı masaüstü olduğunu kontrol et; düzeni gerekirse ayarla.
3. Deneme için boş bir pencereyi sağa taşı; Windows alıcısı henüz olmadığı için o penceredeki içerik başka cihazda görünmeyecek.
4. “Sanal ekranı kaldır” seç; pencerenin görünür ekrana dönüşünü kontrol et.
5. Tekrar oluşturup menüden “Çıkış” yap; MacBridge ekranının kaldırıldığını kontrol et.

İlk denemelerde kaydedilmemiş önemli iş pencereleri yerine boş bir pencere kullanmak, pencere konumunu geri kontrol etmeyi kolaylaştırır.


## Sonraki doğrulama güncellemesi

Aynı gün kontrol penceresi eklendikten sonra arayüz aracı çalıştı. Sistem Ayarları’nda MacBridge → Use as: Extended display ve 1920 × 1080 (Default) görüldü. Kaldırınca yalnızca Built-in Display kaldı. Normal 30 saniyelik deney, kalıcı sonuç özeti, Cmd+Q ve yeniden açılış kontrol edildi. Yeniden açılışta sanal ekran kapalı ve ekran kaydı izni hazırdı. Önceki “görsel kontrol yapılamadı” notu ilk denemelerin tarihçesidir; bu kontroller artık tamamlandı. Başka uygulama pencereleri, çökme, uyku/kilit ve uzun süreli bellek kontrolleri hâlâ yapılmadı.
