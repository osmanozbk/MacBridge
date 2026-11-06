# Aşamalar ve tamamlanma koşulları

Her aşama küçük, ölçülebilir bir sonuç üretir. Bir sonraki aşamaya geçmek için temel belirsizlik kapanmış olmalıdır. Takvim veya performans garantisi verilmez.

## 0 — Temel yapı

- [x] Sade Mac proje yapısı.
- [x] Küçük SwiftUI menü uygulaması.
- Windows uygulaması bu aşamada oluşturulmaz; Mac deneylerinden sonra ele alınır.
- [x] Mimari, optimizasyon, güvenlik ve geliştirme belgeleri.
- [ ] Mac uygulamasını açarak görsel kontrol.

Derleme sonucu ayrı kayıtta belirtilir. Bu aşama ekran aktarmaz.

## 1 — Sanal ekran uygulanabilirlik deneyi

- [x] Mevcut macOS sürümünü kaydet; CGVirtualDisplay oluşturma/yok etme yöntemini doğrula.
- [ ] 1920 × 1080 sanal ekran Sistem Ayarları'nda görünür; ekran düzeni ayarlanabilir.
- [ ] Bir pencere gerçekten ikinci masaüstüne taşınabilir; yalnızca yansıtma yapılmaz.
- [x] Tekrarlı oluşturma/kaldırma, çift oluşturma/çift kaldırma ve anında iptal için programatik testler.
- [ ] Menüden çıkış ve uygulamayı tekrar başlatma görsel olarak kontrol edilir.
- [ ] Kaldırmada pencere erişilebilirliği ve uygulama çökmesi sonrası durum denenir.
- [ ] Yalnızca sanal ekranın WindowServer ve toplam sistem etkisi ölçülür.

Mevcut sonuç: 20 programatik oluşturma/kaldırma döngüsü geçti; 1080p genişletilmiş ekran doğrulandı. Sistem Ayarları ve pencere taşıma görsel doğrulaması bekliyor.

Geçiş koşulu: bu Mac'te tekrarlanabilir oluşturma/kaldırma ve kullanıcı akışının doğrulanması. Private API uyumsuzsa geliştirmeyi büyütmeden sonuç kaydedilir ve alternatif yaklaşım kullanıcıyla değerlendirilir.

## 2 — Yerel yakalama ve donanım kodlama

- [ ] Kararlı uygulama kimliği ve ekran kaydı izni akışı kurulur.
- [ ] ScreenCaptureKit yalnızca sanal ekranı yakalar.
- [ ] VideoToolbox H.264 donanım encoder kullanımı çalışma anında doğrulanır.
- [ ] 1080p 30 FPS ölçülür; 60 FPS ile karşılaştırılır.
- [ ] Sabit ve hareketli içerikte frame, süre, bellek ve enerji etkisi kaydedilir.
- [ ] Sınırlı tamponlar ve tekrar durdurma/başlatma temizliği doğrulanır.

Geçiş koşulu: ağ eklenmeden Mac pipeline'ı kararlı ve maliyeti biliniyor. Sürekli yerel preview açık tutulmaz.

## 3 — Windows alıcısı ve güvenli bağlantının başlangıcı

Bu aşama kullanıcı Windows geliştirmesini başlattığında açılır.

- [ ] Sade WPF alıcı projesi oluşturulur; ilk derleme ve açılış Windows bilgisayarda doğrulanır.

- [ ] TLS iki platformda kurulur; peer doğrulaması ve yetkilendirme tanımlanır.
- [ ] Manuel ilk kimlik onayı, kayıtlı cihaza yeniden bağlantı ve güven kaydını silme çalışır.
- [ ] Anahtarlar Keychain / uygun Windows korumalı depolamasında tutulur.
- [ ] Yanlış kimlik, süre aşımı ve eşleştirilmemiş bağlantı reddedilir.
- [ ] Sınırlı mesaj çerçeveleme sözleşmesi yazılır, parser sınır testleri geçer.

Geçiş koşulu: gerçek ekran içeriği gönderilmeden yetkisiz erişim testleri geçer. İzole deneylerde sentetik veri kullanılabilir.

## 4 — Windows görüntüsü

- [ ] Windows Media Foundation decoder ve GPU üzerinde sunum uygulanır.
- [ ] Gerçek donanım çözme desteği kontrol edilir; başarısızlık açık gösterilir.
- [ ] Yetkili oturumda Windows monitöründe 1080p görüntü ve tam ekran çalışır.
- [ ] H.264 yapılandırma/anahtar kare bilgisiyle ilk bağlantı ve yeniden eşitleme çalışır.
- [ ] Metin netliği, uçtan uca gecikme, ağ tıkanması ve bellek ölçülür.
- [ ] Windows'ta uygulamadan/tam ekrandan çıkış erişilebilir kalır.

Geçiş koşulu: gerçek Windows makinede okunaklı ve kararlı ikinci ekran. Sadece network throughput testi yeterli değildir.

## 5 — Optimizasyon ve günlük kullanım

- [ ] Durgun içerikte gereksiz kodlama ve aktarım azaltılır.
- [ ] 30/60 FPS seçimi ve ölçümle gerekçelendirilmiş uyarlanabilir çalışma eklenir.
- [ ] docs/performance.md senaryoları yürütülür; sayısal ürün bütçeleri belirlenir.
- [ ] 30 dakikalık kullanım ve 20 bağlantı döngüsünde sızıntı/birikim kontrol edilir.
- [ ] Uyku/uyanma, ekran kilidi, izin iptali ve kopma durumları tamamlanır.
- [ ] Eşleştirme sonrası tekrar bağlanma sınırlı geri çekilme ve iptalle çalışır.

Otomatik cihaz bulma, HEVC, daha yüksek çözünürlük ve ses ancak gerçek ihtiyaç ve ölçümle sonraki kapsam olarak değerlendirilir. İlk sürümü tamamlamak için gerekli değillerdir.
