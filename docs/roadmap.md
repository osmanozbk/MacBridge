# Aşamalar ve tamamlanma koşulları

> 27 Kasım 2026: Bu belge önceki aşamaların tarihsel kaydıdır; eski açık kutular tek başına güncel eksik listesi değildir. Güncel durum ve Windows bağımlılığı için [güncel iş planına](work-plan.md) bak.

Her aşama küçük, ölçülebilir bir sonuç üretir. Bir sonraki aşamaya geçmek için temel belirsizlik kapanmış olmalıdır. Takvim veya performans garantisi verilmez.

## 0 — Temel yapı

- [x] Sade Mac proje yapısı.
- [x] Küçük SwiftUI menü uygulaması.
- Windows uygulaması bu aşamada oluşturulmaz; Mac deneylerinden sonra ele alınır.
- [x] Mimari, optimizasyon, güvenlik ve geliştirme belgeleri.
- [x] Kontrol penceresi, tamamlanan sonuç, izin durumu ve normal çıkış/yeniden açılış görsel kontrolü.

Derleme sonucu ayrı kayıtta belirtilir. Bu aşama ekran aktarmaz.

## 1 — Sanal ekran uygulanabilirlik deneyi

- [x] Mevcut macOS sürümünü kaydet; CGVirtualDisplay oluşturma/yok etme yöntemini doğrula.
- [x] Sistem Ayarları’nda MacBridge, Extended display ve 1920 × 1080 (Default) olarak görüldü.
- [x] Programatik olarak kendi sanal ekranımızın çözünürlüğünü değiştirmede güvenli durdurma.
- [ ] Kullanıcının elle farklı ekran düzeni/yansıtma senaryoları.
- [x] Uygulamanın hareketli test penceresi sanal ekranın NSScreen sınırlarında gösterilip yakalandı; yalnızca yansıtma olmadığı doğrulandı.
- [ ] Başka bir uygulamanın kullanıcı penceresini elle taşıma ve geri dönüş kontrolü.
- [x] Tekrarlı oluşturma/kaldırma, çift oluşturma/çift kaldırma ve anında iptal için programatik testler.
- [x] Normal Cmd+Q çıkışı ve yeniden açılış kontrolü; izin hazır, sanal ekran kapalı.
- [x] Kendi test penceremizin görünür ekrana dönüşü ve SIGKILL sonrası ekranların eski küme/boyut/konuma dönmesi.
- [ ] Diğer uygulamaların pencereleri ve farklı çökme/yeniden başlatma türleri.
- [ ] Yalnızca sanal ekranın WindowServer ve toplam sistem etkisi ölçülür.

Mevcut sonuç: 20 programatik döngü, Sistem Ayarları’nda genişletilmiş 1080p ekran, uygulamaya ait hareketli pencere ve normal kullanıcı akışı geçti. Süreç içi uyku bildirimi, sanal ekran modu değişikliği ve ani sonlandırmada temizlik de geçti. Başka uygulama pencereleri, farklı çökme türleri ve gerçek güç olayları açık.

Geçiş koşulu: bu Mac'te tekrarlanabilir oluşturma/kaldırma ve kullanıcı akışının doğrulanması. Private API uyumsuzsa geliştirmeyi büyütmeden sonuç kaydedilir ve alternatif yaklaşım kullanıcıyla değerlendirilir.

## 2 — Yerel yakalama ve donanım kodlama

- [x] Bu makinede yerel Apple Development imzası, doğru paketle izin kaydı ve yeniden derlemede korunan erişim.
- [ ] Diğer makine/sertifika koşullarında izin kimliği ve dağıtım doğrulaması.
- [x] Yalnızca oturumun sanal ekran kimliğine bağlı yakalama kodu; ana/boş ekran reddi testi.
- [x] İzinli gerçek sanal ekran görüntüsünü hareketli 30/60 profillerinde 30 saniye yakalama deneyi.
- [x] Donanımı zorunlu kılan VideoToolbox oturumu, 30/60 profilinde gerçek sentetik kodlama testleri.
- [x] İki kare kapasitesi, eşzamanlı yük ve tekrar kapanış kontrolleri.
- [x] Gerçek yakalama → encoder yolu, otomatik test ve normal kontrol penceresi üzerinden doğrulandı.
- [x] Kısa işlev karşılaştırması: 30 hedefinde 873, 60 hedefinde 1654 kodlanan kare.
- [ ] Uzun ve tekrarlı akıcılık ölçümü; sabit 60 hedefi henüz karşılanmış sayılmaz.
- [ ] Sabit ve hareketli içerikte frame, süre, bellek ve enerji etkisi kaydedilir.
- [x] İki kare sınırı, hatalı veri reddi, tekrar kapanış, gerçek akış sonrası 0 işlemdeki kare ve ekran temizliği.
- [x] 30 dakika karışık aktif/kilitli kaynak koşusu: CPU/RSS, kuyruk sınırı ve ekran temizliği kaydı.
- [ ] 30 dakika kesintisiz hareketli kaynak, tekrarlı bellek/enerji karşılaştırması.

Mevcut durum: yerel medya kodu, izin/imza ve gerçek akışın ilk doğrulaması tamamlandı. Karışık uzun koşunun bellek/CPU değerleri kaydedildi; gerçek kilitte oturumun tam durmaması gözlendi. Sürekli hareketli performans/enerji bütçesi ve kilit/uyku senaryoları nedeniyle üretim kabulü açık.

Geçiş koşulu: ağ eklenmeden Mac pipeline'ı kararlı ve maliyeti biliniyor. Sürekli yerel preview açık tutulmaz.

## 3 — Windows alıcısı ve güvenli bağlantının başlangıcı

Kullanıcı bu aşamayı 6 Kasım 2026 tarihinde başlattı. İlk uygulama iskeleti windows klasöründedir.

- [x] Sade .NET 10/WPF alıcı projesi, tam ekran kontrolleri ve Windows kurulum adımları; Mac win-x64 çapraz derleme/publish.
- [ ] İlk derleme, açılış ve arayüz davranışı gerçek Windows bilgisayarda doğrulanır.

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


## Güncel çalışma — yaşam döngüsü

[Altı adımlı plan](next-steps.md) uygulanıyor. 17 otomatik test ve kullanıcı tarafından oluşturulan gerçek kilitte bu Mac’in ekran/yakalama temizliği geçti. Uyku/uyanma, izin geri çekme ve kaçırılmış kilit bildirimi/başlangıçta kilitli oturum sınırı açık; üretim kabulü tamamlanmış sayılmaz. [Kanıt ve kararlar](session-lifecycle.md).


## Mac kullanım senaryolarının sonraki doğrulaması

TextEdit boş penceresinin sanal ekrana taşınması ve normal kaldırmada fiziksel ekrana dönüşü CUA ile doğrulandı. Public API üzerinden konum, çözünürlük ve yansıtma değişimi / aynı oturumda tekrar başlatma testleri eklendi. Aktif yakalama sırasında Sistem Ayarları ile elle değişiklikler ve diğer pencere türleri açık: [kullanım kaydı](usage-validation.md).
