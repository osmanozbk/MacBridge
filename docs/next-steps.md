# Kalan işler — altı adım

> 27 Kasım 2026: Bu belge önceki aşamaların tarihsel kaydıdır; eski açık kutular tek başına güncel eksik listesi değildir. Güncel durum ve Windows bağımlılığı için [güncel iş planına](work-plan.md) bak.

6 Kasım 2026. Ayrıntılı aşama geçmişi [roadmap.md](roadmap.md), mevcut ölçümler [stability-validation.md](stability-validation.md) içindedir. Buradaki sıra kullanıcının onayladığı çalışma planıdır; Windows aşaması ayrıca kullanıcı tarafından başlatılır.

## Güncel öncelik — 7 Kasım 2026

Kullanıcı bu aşamada 50–60 FPS aralığını yeterli kabul etti. Sabit 60 için ek yük/kuyruk oluşturmak yerine Mac CPU, bellek ve enerji maliyeti önceliklidir. Bu tercih tüm koşularda 50 FPS doğrulandığı anlamına gelmez. Önce [Mac kaynak ön ölçümü](mac-resource-validation.md); ardından [kolay ilk bağlantı](easy-pairing.md). Uzun enerji ve kararlı bellek kabulü açık kalır.

## 1. Kilit ve oturum yaşam döngüsü — çalışılıyor (gerçek kilit kontrolü geçti)

- [x] Bu Mac üzerinde kullanıcı tarafından oluşturulan gerçek kilitte yakalama/kodlama ve sanal ekran kaynaklarını kapatma.
- [ ] Uyku/uyanma, ekran uyuması ve oturum değişimini doğrulama.
- [ ] Ekran kaydı izni geri çekildiğinde durdurma.
- [x] Otomatik yeniden başlatmama ve yeni kullanıcı eyleminde izin kontrolü uygulandı/test edildi.
- [x] Gerçek Windows aktarımında aynı Mac sürecinde kilit açılması, otomatik başlamama ve açık Bağlan eylemiyle 80/80 yeniden aktarım. [Yöntem ve mesaj düzeltmesi](session-lifecycle.md#11-kasım--gerçek-windows-aktarımında-aynı-süreçte-kilit-açma).
- [x] Başlatma/kapanış sırasında gelen olaylar, bağımsız engeller ve birden fazla durdurma için otomatik testler.

Uygulama ve doğrulama sınırları: [session-lifecycle.md](session-lifecycle.md).

Kabul: gerçek sistem olayında kaynaklar bırakılır, kendiliğinden yakalama başlamaz. Sentetik bildirim testi tek başına gerçek kilit kabulü sayılmaz.

## 2. Mac performansını doğru ölçme — kısa ön ölçüm alındı

- [x] Dört durumu ayıran kısa CPU/RSS ön örnekleri alındı.
- [ ] Aynı durumları standart süre/ısınma ve eş koşullarla doğrulama.
- [ ] Kesintisiz hareketli içerikle uzun koşu ve eş koşullu tekrarlar.
- [x] Aynı metin/kaydırma içeriğinde ekran, yerel kodlama ve gerçek Windows aktarımını kısa CPU/RSS/footprint ve paylaşılan WindowServer örnekleriyle ayırma. [Üç aşamalı sonuç ve düşük aktarım hızı sınırı](three-stage-resource-validation.md).
- [x] Aynı metinde ayrıntılı ilk ağ/decoder/ACK ayrımı: 1683/1683, 55.93 FPS; [yöntem ve önceki 190 karelik koşunun açıklanamayan farkı](video-timing.md#10-kasım-2026-aynı-metinle-ayrıntılı-tanılama).
- [ ] Önceki 6.3 FPS durumunu yeniden üretme ve eş koşullu tekrarlar; son tanılama bu durumu tekrarlamadı.
- [x] Hedef akıcılıkta kaynak örneği: 1693/1693, 56.21 FPS; 20 sn aktif CPU ~%14.54, RSS tepe 105.55 MiB. [Sınırlar ve yöntem](mac-resource-validation.md#10-kasım-devamı-56-fps-gerçek-aktarımda-kaynak-kontrolü).
- [x] Kısa tahmini CPU/GPU/ANE güç kaydı ve UTC eşleme ön kontrolü; [sonuç ek güç bütçesini ayrıştıramadı](energy-validation.md).
- [ ] Kontrollü uzun/tekrarlı enerji ve gerçek pil ölçümü; kısa ön kontrol bu kabulün yerine geçmez.

## 3. Ölçümün gösterdiği noktaları optimize etme — ilk profil/düzeltme yapıldı

- [x] Kısa CPU iziyle test kaynağındaki gereksiz sabit metin çizimi bulundu ve ayrıldı.
- [x] Ayrı yerel profil kopyasıyla ilk Allocations tahsis incelemesi; gerçek TextEdit içeriğinde kısa CPU/RSS ve tek physical footprint örneği. [Yöntem ve sınırlar](mac-resource-validation.md).
- [ ] Aynı gerçek içerikle tekrarlı footprint/trend ve sistem toplamı enerji karşılaştırması.
- [x] Sabit sentetik içerikte kodlama ve uygulama CPU azalmasının kısa ön kontrolü; günlük kullanım/enerji kabulü açık.
- [ ] 50–60 hedefli akışta netlik/tüketim dengesini seçme; sabit 60 ince ayarı final aşamasına ertelendi.

- [x] Windows olmadan yerel CPU/Allocations incelemesi; metadata koleksiyon dönüşümünü tek durum okumasına daraltma. [Profil, ölçüm dalgalanması ve kazanç sınırları](local-metadata-optimization.md).

Ölçüm olmadan ek katman veya optimizasyon eklenmez.

## 4. Mac kullanım senaryolarını tamamlama — temel kontroller geçti

- [x] TextEdit boş test penceresini taşıma ve ekran kaldırılınca fiziksel ekrana dönüş.
- [ ] Diğer uygulamalar ve tam ekran/Spaces örnekleri.
- [x] Public API ile gerçek konum, çözünürlük ve yansıtma değişikliği kontrolleri.
- [ ] Sistem Ayarları üzerinden elle, aktif yakalama sırasında değişiklikler.
- [x] Tekrarlı oluşturma/kaldırma, yinelenen çağrılar ve ekran yapılandırma hatasından sonra aynı oturumda tekrar başlatma.

## 5. Windows alıcısı — kullanıcı başlattı, ilk iskelet hazır

- [x] Sade WPF alıcı projesi, F11/Esc kontrolleri, Windows kurulum rehberi ve Mac üzerinde win-x64 çapraz derleme.
- [x] Gerçek Windows açılışı ve F11/Esc tam ekran kontrolü kullanıcı tarafından doğrulandı.
- [ ] DPI/yüksek kontrast ve farklı pencere durumları.
- [x] Süreli, sertifika parmak izi doğrulamalı TLS tanılaması ve yerel doğru/yanlış pin kontrolleri.
- [x] Mac → Wi-Fi bağlı Windows laptop arasında pin doğrulamalı gerçek TLS tanılaması geçti.
- [x] Karşılıklı kimlik doğrulama ve kalıcı eşleştirme kodu, yerel yetkilendirme/ret testleri.
- [x] Kayıtlı kimliklerle gerçek Mac → Windows laptop mTLS bağlantısı. [Yöntem ve sonuç](pairing.md).
- [x] İki ekranda kısa kod onayı ve native cihaz keşfi uygulaması; yerel Swift/C# ve Windows CI kontrolleri. [Akış ve kabul](easy-pairing.md).
- [x] Gerçek iki cihazda otomatik keşif, aynı kısa kodun iki tarafta onayı ve ardından otomatik görüntü bağlantısı; kullanıcı doğruladı.
- [x] Aynı uygulama oturumunda durdur/başlat sonrası kayıtlı cihazla kod istemeden yeniden bağlantı; kullanıcı doğruladı.
- [ ] Windows yeniden açılışında kimlik kalıcılığı, gerçek iki cihazda unutma sonrası ret ve kopma senaryoları.
- [x] Sınırlı H.264 taşıma, alıcı ayrıştırma ve Media Foundation/Direct3D 11 gösterim kodu.
- [x] Native Windows derleme ve ilk gerçek görüntünün kullanıcı tarafından görülmesi (10 sn, 254 decoder girdisi onayı). [Video deneyi](video-stream.md).
- [ ] Gerçek GPU kullanım ölçümü, metin/renk netliği ve video alanıyla F11/Esc kabulü.
- [ ] İki cihazla netlik, gecikme, kopma ve tüketim testleri.

## 6. Günlük kullanım ve dağıtım

- [x] Günlük akışı süreli tanılama testlerinden ayıran sürekli oturum uygulaması. [Davranış ve doğrulama sınırları](continuous-session.md).
- [x] Ethernet masaüstünde 45 saniyelik açık durdurmalı aktarım: Windows 1919/1919, Mac kuyruğu boş ve ekran kaldırıldı; ardından normal arayüzde kodsuz yeniden bağlantı ve 41. saniyede düğmeyle durdurma geçti.
- [x] Uzun tekrarın bulduğu 120 sn paket zaman damgası sınırını Mac/C#/native decoder boyunca düzeltme; taşma/sınır testleri ve Windows CI geçti.
- [x] Güncel Windows sürümüyle 180 sn gerçek tekrar: kullanıcı 8490/8490, kaynaklar temiz; 120 sn sınırı aşıldı. 60 sn sabit içerik Mac raporu 69/69, CPU örneği %1.175. [Sonuç ve sınırlar](continuous-session.md).
- [x] Gerçek Windows Durdur ve Ethernet kablo kopmasında Mac ekran/yakalama kapanışı; kablo geri geldiğinde otomatik başlamama ve açık eylemle kodsuz yeniden bağlantı. [Yöntem, CPU ve süre sınırları](disconnection-validation.md).
- [ ] Uzun kararlılık/bellek eğilimi; ilk 54 sn koşusundaki ACK zaman aşımı ve masaüstü şerit koşusundaki düşük FPS açık.

- [ ] Son kaynak bütçelerini belirleme.
- [x] Mac 0.1.8 ilk açılış/yardım, kalıcı UI tercihleri, simge, kişisel kurulum ve DMG/ZIP paketleme. [Yöntem ve dağıtım sınırı](macos-installation.md).
- [ ] Genel dağıtım için Developer ID, notarization ve temiz Mac Gatekeeper kabulü.
- [x] Sohbet–proje bağlantısı düzenlendi; aynı sohbet MacBridge çalışma klasörüne taşındı (11 Kasım).


2. adımın kısa sonuçları: [performance-short-validation.md](performance-short-validation.md). Süre/kullanım limiti nedeniyle uzun ve tekrarlı kabul ile pil ölçümü açık tutuldu.

3. adımın ilk bulgusu ve kısa karşılaştırması: [optimization-validation.md](optimization-validation.md). Test kaynağı kazancı üretim aktarım kazancı sayılmaz.

4. adımın yöntem ve sınırları: [usage-validation.md](usage-validation.md).

Windows aşaması 6 Kasım 2026 tarihinde kullanıcı tarafından başlatıldı. [Kurulum ve doğrulama](../windows/README.md).
