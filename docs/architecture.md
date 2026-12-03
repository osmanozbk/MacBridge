# Mimari ve kapsam

Durum: sanal genişletilmiş ekran, ScreenCaptureKit → donanım H.264 → pinli mTLS → Windows Media Foundation/Direct3D 11 görüntü yolu uygulanmış ve gerçek iki cihazda doğrulanmıştır. Yerel keşif/kısa kodlu eşleştirme ve sürekli oturum vardır. Uzun kaynak/enerji, bütün sistem olayları ve alıcı kalite kabulü açık kalır. Güncel iş sırası [iki gruplu plandadır](work-plan.md).

## Kullanım

Mac'te ikinci masaüstü alanı oluşturulur. Kullanıcı pencereyi bu alana taşır. İkinci masaüstünün görüntüsü Windows monitöründe gösterilir. Windows uygulaması Mac uygulamalarını çalıştırmaz. Giriş Mac'in kendi klavye ve trackpad'iyle gerçekleşir.

İlk sürüm tek Mac, tek eşleştirilmiş Windows, tek sanal ekran ve aynı yerel ağ içindir. İnternet üzerinden erişim, ses aktarımı, dosya/clipboard paylaşımı, Windows'tan giriş enjeksiyonu, HDR ve çoklu alıcı kapsam dışıdır.

## Teknoloji kararları

| Sorumluluk | Tercih | Durum / sınır |
| --- | --- | --- |
| Mac arayüzü | Swift + SwiftUI, MenuBarExtra | Kontrol penceresi, ilk kullanım/yardım ve kalıcı tercihler var |
| Sanal monitör | CoreGraphics içindeki CGVirtualDisplay | Ayrı Objective-C köprüsü uygulandı; 20 döngülü yerel deney geçti |
| Görüntü yakalama | ScreenCaptureKit | Yalnızca oturumun sanal ekran kimliği; izinli gerçek akış doğrulandı |
| Sıkıştırma | VideoToolbox, donanım H.264 | Hardware-required oturum oluşturma ve sentetik 30/60 profil testleri geçti |
| Yerel taşıma | Network.framework, pinli mTLS/TCP | Tek kare kredili aktarım uygulanmış; uçtan uca gecikme kabulü açık |
| Windows arayüzü | C# + WPF, .NET | Gerçek Windows açılışı, video ve tam ekran doğrulandı; farklı DPI/erişilebilirlik kabulü açık |
| Windows bağlantısı | .NET SslStream | Eşleştirilmiş kimlik doğrulaması gerekli |
| Windows çözme/gösterim | Media Foundation + Direct3D/DXGI | Native C++ DLL ile gerçek görüntü doğrulandı; GPU kullanım ölçümü/netlik/uzun kabul açık |
| Anahtar saklama | Keychain / Windows CurrentUser sertifika deposu | Kalıcı cihaz kimliği ve açık eş güven kaydı uygulandı |

SwiftPM ve Info.plist alt sınırı macOS 14 olarak birlikte güncellendi: oturum durumu için Observation kullanılıyor. İlk iskeletteki macOS 13 desteği korunmuyor. Gerçek sanal ekran testi bu makinenin macOS 27.2 grafik oturumunda geçti; bu sonuç macOS 14–26 uyumluluk doğrulaması değildir. Full ürün desteği yakalama ve izin deneyleri sonrası belirlenecek.

## Veri yolu

```text
Mac sanal ekranı
  → ScreenCaptureKit görüntü tamponu
  → VideoToolbox donanım H.264 kodlayıcı
  → sınırlandırılmış gönderim kuyruğu
  → kimliği doğrulanmış TLS/TCP bağlantısı
  → Windows Media Foundation decoder
  → GPU üzerinde sunum
```

Yerel deney encoder çıktısını sayıp bırakır; 0.1.4 ayrı video eylemi aynı donanım encoder’ını tek kredili mTLS video bağlantısına bağlar. Dosya çıkışı yoktur. Görüntü ancak eşleştirilmiş mTLS oturumu ve video alıcısının hazır cevabından sonra ağa aktarılır. UI bu akışı yönetir; karelerin taşındığı katman olmaz. Ağ işlemleri olay güdümlü çalışır. Kaynakların sahibi oturumdur; bağlantı kapanınca ilgili işler iptal edilir.

Swift tarafında AppDelegate uygulama ömrünü, DisplaySession sanal ekran oturumunu, StatusMenu arayüzü yönetir. Private sistem seçicileri VirtualDisplayBridge hedefinde tutulur; sınıflar dinamik bulunur, kullanılan metotların ABI imzaları kontrol edilir. Bu kontrol private API desteği garantisi değildir. CaptureExperiment akış yaşam döngüsünü, CaptureOutput framework callback’lerini, HardwareEncoder VideoToolbox oturumunu yönetir. EncodingStatistics yalnızca sınırlı sayaç ve süre özeti tutar. ReceiverProbe Mac geliştirici bağlantı deneyini, Windows ReceiverProbeServer süreli TLS dinleyicisini içerir; tanılama yoludur. Ayrı VideoLink ve Windows VideoReceiver, video başlangıç/decoder onayını kullanır.

## Yaşam döngüsü

Mevcut yerel deney: beklemede → oluşturma → hazır olmasını doğrulama → genişletilmiş masaüstü → kaldırma → beklemede. Geçişlerde sınırlı yeniden deneme yapılır; boşta polling çalışmaz. Ekran listesi eski kalırsa boş public CoreGraphics yapılandırmasıyla eşitlenir. Ekran düzeni yalnızca uygulama ömrü için ayarlanır; kalıcı düzen kaydedilmez.

0.1.4 aktarım akışı: beklemede → eşleştirme/kimlik doğrulama → ekran oluşturma → yakalama/kodlama → aktarım → durdurma → beklemede. Şimdiki yerel ekran deneyi bu gelecekteki yetkilendirme şartını kaldırmaz.

Eşleştirme kurulumu sanal ekrana ihtiyaç duymamalı. Başlatma işleminin herhangi bir adımı başarısız olursa o ana kadar alınan kaynaklar geri bırakılır. Oturum durdurma tek bir paylaşılan temizleme göreviyle yürütülür. Aynı anda gelen çağrıların her biri bu görevin bitmesini bekler; temizlik bitmeden yeni oluşturma/yakalama kabul edilmez.

Kopmada yakalama durdurulur, encoder bitirilir, bağlantı/kuyruklar temizlenir ve sanal ekran kaldırılır. macOS'un pencereleri görünür ekrana geri yerleştirme davranışı deneyle doğrulanacak; her uygulamanın pencere konumunu otomatik düzeltebildiğimiz varsayılmayacak. Çökme ve yeniden başlatma da ayrıca sınanacak.

## Bilinçli sınırlamalar

- CGVirtualDisplay, Apple sistemine ait olsa da public ve destek garantili API değildir. Tam ürün için ana teknik geçiş koşuludur. App Store bu aşamada hedeflenmez.
- TLS/TCP basit bir başlangıçtır; paket kaybında yeniden iletim nedeniyle gecikme birikebilir. QUIC/UDP ilk sürüme eklenmez; taşıma değişikliği ölçüm gerektirir.
- H.264, yazı ve renkli ince kenarlarda sıkıştırma bozulması oluşturabilir. Gerçek terminal/editör görüntüsüyle netlik ölçülür. Retina ölçeklendirme işlenecek piksel sayısını artırabilir.
- Windows'taki donanım decoder ve GPU sunumu ayrıca doğrulanmadan tüm maliyetin Windows'a aktarıldığı söylenmez. Mac yine ikinci masaüstünü işler.


## Yerel medya deneyi

Sanal ekranın kimliği DisplaySession tarafından kendi köprüsüne karşı doğrulanır. CaptureExperiment ana/boş ekranı reddeder; ScreenCaptureKit paylaşılabilir ekran listesinde tam kimlik eşleşmesi gerekir. Yanlış veya kayıp ekranda ana ekrana fallback yapılmaz. Ses yakalanmaz.

Görüntü NV12 video-range, SDR/Rec.709 ve 1920 × 1080 olarak istenir. SCK queueDepth 3, encoder tarafında en fazla 2 işlemdeki kare vardır. VideoToolbox görüntü tamponunu gerektiği kadar tutar; uygulama piksel verisini değiştirmez veya kopyalayıp UI'a taşımaz. Kapasite doluysa yeni ham kare kodlamaya alınmaz. Yerel deneyde bekleyen ham kare alanı yoktur. Video modunda kredi doluysa tek en güncel ham yüzey tutulur; kredi açılınca yalnızca bu yüzey kodlanır.

Kodlama/yakalama callback’leri framework'ün istediği tek bir serial mediaQueue üzerinde işlenir. Başlatma ve kapanışın senkron VideoToolbox işleri de bu kuyruğa alınır. Frame başına Task/dispatch işi oluşturulmaz. Media kuyruğu `.workItem` autorelease politikasıyla her sistem callback işi sonunda geçici Objective-C nesnelerini bırakır; ek bir kare kuyruğu kurulmaz. Encoder oturum kilidi ve ayrı sayaç kilidi, senkron veya asenkron completion callback’leriyle kapanışın çakışmasını güvenli tutar. İki @unchecked Sendable sınıfın mutable alanları bu kilitlerle korunur; bu işaret bir thread-safety garantisi yerine geçmez.

UI yalnızca aktif deneyde saniyede bir sayaç özeti alır. Deney 30 saniye sonunda otomatik kapanır. Uyku, ekranın uyuması ve oturumun pasifleşmesi bildirimlerinde yeni kare kabulü kilit altında senkron kapatılır, ardından ortak asenkron oturum temizliği yapılır. Kuyrukta bekleyen callback’ler kapı kapandıktan sonra kodlama başlatmaz. Aktif sanal ekranın kaybolması, yansıtılması veya 1080p boyutundan çıkması ekran değişikliği bildirimiyle oturumu durdurur; sürekli ekran polling’i yoktur. Süreç içi uyku bildirimi ve sanal ekran modu değişimi doğrulandı; gerçek uyku/uyanma henüz denenmedi. Uzun koşuda Mac kilitli gözlendiği halde deney zamanlayıcısı sürdü; bu bildirimler gerçek kilitte tam kapanışı sağlamış sayılmaz ([kayıt](stability-validation.md)). Kilit ekranının tüm OS davranışlarında anında kapandığı iddia edilmez; üretim kabul koşulu olarak açık kalır.


Kontrol penceresi SwiftUI Window sahnesidir; menü çubuğu aynı oturumu yönetmeye devam eder. Sonuç kartı pencerenin üstünde kalır ve sıfır kareyi gizlemez. HasFinished yalnızca gerçek bir akış/encoder oluşturulduysa set edilir; izin/başlatma hatası ayrıca gösterilir. Sonuçlar uygulama yeniden başlatılınca sıfırlanır.

--validate-capture bayrağı yalnızca geliştirme doğrulamasını başlatır. DiagnosticPatternView sanal ekranda uygulamaya ait hareketli bir pencere üretir. CaptureValidationRun normal DisplaySession/CaptureExperiment kod yolunu kullanır, varsayılan 30 saniye, açık seçenekle en fazla 1800 saniye çalışır ve kapanışta başlangıç ekran kümesinin geri geldiğini kontrol eder. Erken duran normal deney tamamlanmış sayılmaz. İsteğe bağlı kesinti modları sistem bildirimi veya yalnızca kendi sanal ekranının modu üzerinden yaşam döngüsünü sınar. Yalnızca sayısal JSON stdout'a yazılır. Bayrak verilmezse bu pencere, hareketli çizim ve doğrulama görevi hiç oluşturulmaz.

0.1.4 tel sözleşmesi, native MSVC gereksinimi ve doğrulama sınırları: [video-stream.md](video-stream.md).


## 3 Aralık — alternatif tarayıcı bağlantısı

Ana ekrandaki Uygulama ile / Tarayıcı ile seçimi iki somut taşıma yolunu ayırır. Uygulama yolu pinli mTLS/Windows Media Foundation hattıdır. Tarayıcı yolu güvenilen LAN için yerel HTTP/WS bootstrap, Mac onayı ve libdatachannel üzerinden DTLS-SRTP H.264 video + DTLS/SCTP gösterim ACK'idir. Tarayıcıda WebCodecs veya ikinci uygulama yoktur. Doğru oturum kodu/Origin ve Mac onayı gelmeden sanal ekran/yakalama başlamaz.

BrowserSharing MainActor UI/dinleme ömrünü; BrowserServer bounded HTTP/WS girişini; BrowserVideoLink tek kare kredisini; BrowserRTC lazy native köprüyü yönetir. Encoder'ın ortak dar VideoFrameSink sözleşmesi iki taşımanın kredi/keyframe/profil ihtiyacını taşır. Browser H.264 Baseline profili, native Windows mevcut Main profili kullanır. Pikseller UI state'ine geçmez. Ortak dinleyici rezervasyonu native bağlantı veya CLI deneyi ile çakışmayı engeller. Browser kapanışında capture/sanal ekran ve peer kaynakları bırakılır; library mapping süreçte kalabilir.

Sıfır maliyet/alan adı/sertifika kurulumu şartıyla HTTP bootstrap'ın aktif ağ saldırganına karşı tam kimlik doğrulaması sağlamadığı kullanıcı tarafından kabul edildi; bu sınır UI'da kısa bir notla açıklanır. Native pinli hat bu istisnayı kullanmaz. Platform, kaynak/crypto bağımlılığı ve test sınırları [köprü kaydında](../browser-rtc/README.md), gerçek durum [tarayıcı deneyindedir](browser-experiment.md).
