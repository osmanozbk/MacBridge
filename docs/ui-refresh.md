# Mac konsept arayüzü — 3 Aralık 2026

## Derin siyah konsept — son uyarlama

Kullanıcı aynı gün ikinci konsepti tekrar referans verdi: daha siyah zemin, köşelerden gelen ışıklı kavisler ve daha özenli bir görünüm istedi. Sistem grisi içerik zemini yerine `StudioBackdrop` eklendi. Koyu görünümde siyaha yakın taban üzerinde iki kesilmiş dairesel yüzey ve ince kenar ışığı vardır; açık görünümde aynı düzen açık nötr tonlarla çalışır. Arka plan native SwiftUI şekil/gradient'lerinden oluşur. Yeni bitmap, image-generation çıktısı, özel shader, blur, animasyon, timer veya sürekli çizim döngüsü eklenmedi. Bu şekillerin sıfır GPU maliyeti olduğu iddia edilmez; yeni enerji ölçümü yapılmadı.

Marka başlığı ve Kablosuz ikinci ekran alt başlığı içerikte belirginleştirildi. Tek monitör/halkalar daha kompakt, üst kenarı ışıklı bir madalyon olarak düzenlendi. Başlık tipografisi sadeleştirildi; durum satırı kısaltıldı. Ana eylemler için native button stiline açık/koyu monokrom tint eklendi; sistem aktif/pasif ve disabled davranışını yönetir. macOS 26+ glass/glassProminent ve eski sürüm bordered fallback'i korunur. Menü paneli de aynı dekoratif zemin ve monokrom eylem dilini kullanır. Pencere başlangıcı 440×660 oldu; kullanıcının sistemce hatırlanan pencere boyutu zorla sıfırlanmaz. Minimum 380×520 ve kaydırılabilir içerik korunur.

Decorative arka plan artırılmış kontrast veya azaltılmış saydamlık tercihinde sade zemine döner; ekran çiziminin dış halkası artırılmış kontrastta güçlenir. Bunlar kaynak seviyesindeki davranışlardır; OS erişilebilirlik tercihleri bu turda değiştirilmedi. İçerik katmanına özel Liquid Glass uygulanmadı; cam native kontrollerde kalır.

Doğrulama: İmzalı Release derlemesi ve codesign doğrulaması geçti. Gerçek uygulamanın koyu ve açık ana pencereleri ekran görüntüsüyle incelendi; yardım açma/kapama, görünüm tercihi ve Ekran ekle sheet'inin açılıp kapatılması denendi. Tercih önceki Sistem değerine geri alındı. Yeni ana pencerede arka plan/başlık/ana eylem/durum satırı göründü. Menü panelinin bu turdaki yeni zemini ayrıca görsel olarak incelenmedi; bütün pencere boyutları, VoiceOver ve yüksek kontrast OS testi tamamlanmış sayılmaz. Stil değişikliği için yeni medya/Windows/enerji koşusu veya göstermelik UI testi eklenmedi. Tarayıcı denemesi kapalı kalır; native aktarım, eşleştirme ve kuyruklar değişmedi.

Kaynaklar 3 Aralık 2026 tarihinde okundu: [Apple HIG Materials](https://developer.apple.com/design/human-interface-guidelines/materials), [RadialGradient](https://developer.apple.com/documentation/swiftui/radialgradient), [ButtonStyle](https://developer.apple.com/documentation/swiftui/view/buttonstyle(_:)). Apple fetch script'i DNS hatası verdiği için resmi Markdown web aracıyla okundu. RadialGradient macOS 10.15+; mevcut macOS 14 hedefi ve Xcode/SDK 27.2, Swift 6.4.2 değiştirilmedi. Native App Builder ve SwiftUI Pro rehberleri kullanıldı. Aşağıdaki Liquid Glass ve önceki uyarlama notları tarihçedir.

## Liquid Glass uyarlaması

3 Aralık 2026 tarihinde Mac arayüzü Apple’ın güncel native tasarım rehberine göre yeniden ele alındı. Cam malzeme içerik kartlarına veya dekoratif ekran çizimine yayılmadı: ana eylemler sistemin `glassProminent`, ikincil eylemler `glass` düğme stillerini kullanır. Ekran ayarları ve yardım standart pencere araç çubuğuna taşındı; özel koyu gradyan yerine semantik pencere zemini kullanılır. Sade halka/monitör çizimi korunur. Menü paneli native MenuBarExtra yüzeyini kullanır; üzerine ikinci bir özel cam katmanı eklenmez.

`NativeActionStyle` içinde macOS 26+ availability kontrolü vardır. macOS 14–25 için native bordered/borderedProminent stillerine dönülür. Xcode 27.2 (27B52), Swift 6.4.2, SDK 27.2 ve macOS 14 deployment target değişmedi. Eski OS dönüş yolu derlendi; eski macOS üzerinde fiziksel çalıştırma yapılmadı. Video, eşleştirme ve 60 FPS üst sınırı değişmedi. Yeni bağımlılık, timer, sürekli animasyon veya özel blur eklenmedi; sistem camının CPU/GPU/enerji maliyeti bu turda ölçülmedi.

Resmi kaynaklar 3 Aralık'ta okundu; fetch script DNS hatası nedeniyle resmi web metinleri kullanıldı:

- [Adopting Liquid Glass](https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass): standart kontrolleri/araç çubuklarını tercih etme, özel arka planları azaltma.
- [HIG Materials](https://developer.apple.com/design/human-interface-guidelines/materials): camı işlevsel kontrol ve gezinme katmanında tutma.
- [GlassButtonStyle](https://developer.apple.com/documentation/swiftui/glassbuttonstyle) ve [GlassProminentButtonStyle](https://developer.apple.com/documentation/swiftui/glassprominentbuttonstyle): macOS 26+ native düğme stilleri.

İmzalı Release derlemesi ve normal Swift test koşusu geçti (37 kayıtlı test; opt-in donanım/ekran testleri atlandı). Gerçek uygulamada açık ve koyu ana pencere, araç çubuğu ve yardım sheet'inin açılıp Esc ile kapanması incelendi. Görünüm tercihi önceki Sistem değerine geri alındı. Menü panelinin yeni düğme stili bu turda ayrıca görüntülenmedi; önceki panel doğrulaması aşağıda kayıtlıdır. Yeni Windows aktarımı, enerji ölçümü, tüm pencere boyutları, VoiceOver ve OS azaltılmış saydamlık/hareket ayarları testi yapılmadı. Native bileşenlerin sistem erişilebilirlik davranışını kullanması bu kontrollerin tamamının geçtiği iddiası değildir.

## Son görsel sadeleştirme

Kullanıcının son seçimine göre Mac ana ekranındaki laptop/monitör ve Wi-Fi çizimi kaldırıldı; referansın ikinci varyantındaki gibi iki ince halka ve tek, monokrom SF Symbols ekran simgesi kullanılıyor. Statik SwiftUI şekilleri; blur, animasyon veya yeni asset yok. Bağlantı/menü akışı, FPS üst sınırı ve geliştirici bayrağı değişmedi. İmzalı Mac Release derlemesi geçti; gerçek ana pencere ekran görüntüsünde sade simge, halkalar, başlık ve ana eylem incelendi. Yalnız dekoratif görünüm değiştiği için yeni medya/bağlantı testi başlatılmadı. Aşağıdaki çift ekran çizimi açıklaması ilk uyarlamanın geçmiş kaydıdır.

## Karar ve uygulama

Kullanıcının `ChatGPT Image Dec 3, 2026 at 04_24_53 PM.png` ve `MacBridge Wireless Display UI Variations.png` görselleri tasarım referansıdır. İkinci konseptin kompakt, tek eylemli yapısı; ilk konseptin laptop/monitör ve mavi vurgu dili uyarlanmıştır. İşlevsiz Genel Bakış/Cihazlar sekmeleri veya sahte kullanılabilir cihaz listesi eklenmedi. Cihazlar yalnız Ekran ekle açıldığında aranır.

- Ana pencere: statik SwiftUI ekran çizimi, sade açıklama, tek bağlantı eylemi; bağlı durumda gerçek seçilen cihaz adı ve Bağlantıyı kes eylemi.
- İlk uyarlamada koyu mat/açık soğuk tonlu zemin vardı; Liquid Glass turunda semantik sistem pencere zeminine geçildi. Sistem/açık/koyu tercihi korunur. Başlangıç boyutu 440×600, minimum 380×520; içerik kaydırılabilir. Önceki pencere boyutunun sistemce hatırlanması mümkündür.
- Menü çubuğu MenuBarExtra window stilinde küçük panel: durum, uygulamayı açma, aktarımı durdurma ve çıkış. FPS, kare sayacı ve deney düğmeleri günlük panelden çıkarıldı.
- Günlük bağlantı yolları açıkça `frameRate: 60` gönderir; `preferredStreamFrameRate` kaydı okunmaz. 30/60 FPS ve yerel deney kodu geliştirici araçlarında/CLI'da korunur; günlük kullanıcıya sunulmaz. Bu 60 FPS üretim garantisi değil üst sınırdır; medya kuyruğu veya ACK süresi büyütülmedi.
- Eski tanılama içerikleri `DeveloperToolsView` ve `DeveloperStatusMenu` içinde korunur. `DeveloperTools.isEnabled` yalnız başlatma ortamındaki `MACBRIDGE_DEVELOPER_TOOLS=1` ile açılır. Varsayılan akış bu görünümleri oluşturmaz. Bu bir yetkilendirme/güvenlik sınırı değildir; pin/mTLS doğrulaması değişmedi.

PNG referansları bundle'a eklenmedi. Çizim SwiftUI şekilleri ve SF Symbols ile statiktir; raster/video asset, blur katmanı, yeni bağımlılık, sürekli animasyon, timer veya tarama yoktur. Pikseller UI state'ine taşınmadı. Ölçülmüş CPU/RAM/pil iyileşmesi iddia edilmez. Windows arayüzü/protokolü bu tasarım değişikliğinde değiştirilmedi.

## Kaynak kararı

Apple Native App Builder ve SwiftUI Pro rehberleri kullanıldı. Product Design Image to Code iş akışı web prototipleri içindir; bu iş native SwiftUI uygulamasında sürdürüldü. Xcode 27.2 (27B52) / Swift 6.4.2 ve macOS 14 deployment target korundu; SDK veya minimum OS yükseltilmedi.

3 Aralık'ta fetch_apple_doc script'i DNS hatası verdi; aşağıdaki resmi Markdown sayfaları web aracıyla okunarak devam edildi:

- [HIG Menus](https://developer.apple.com/design/human-interface-guidelines/menus): sık kullanılan eylemleri öne koyma ve mantıksal gruplama önerisi; günlük menü tanılama yığını olmaktan çıkarıldı.
- [MenuBarExtraStyle.window](https://developer.apple.com/documentation/swiftui/menubarextrastyle/window): macOS 13+ popover benzeri pencere; mevcut macOS 14 hedefinde kullanıldı, harici popover altyapısı eklenmedi.
- [LinearGradient](https://developer.apple.com/documentation/swiftui/lineargradient): macOS 10.15+ statik şekil stili; ekran ve arka plan çizimleri için kullanıldı. Sürekli hareket veya kare tabanlı çizim döngüsü yoktur.

## Doğrulama ve sınırlar

İmzalı Release uygulaması derlendi; normal Swift paketi 37 kayıtlı testle geçti, opt-in donanım/ekran testleri atlandı. Normal ana ekran AX ağacında FPS seçimi/bilgisi ve Araçlar ve tanılama yok. Yardım açma/kapama, Esc, açık ve koyu ana ekran görselleri, yeni eylemden cihaz seçimini açıp kapatma kontrol edildi. Görünüm tercihi deneme sonunda önceki Sistem değerine geri alındı.

Menü ikonuna doğrudan erişim için CUA sistem uygulaması sorguları uzun zaman aşımı/yanıt gecikmesi verdi. Kullanıcı paneli açtıktan sonra uygulamanın kendi AX ağacı ve ekran görüntüsüyle doğrulandı: Bağlantıya hazır durumu, MacBridge’i aç, sürüm ve Çıkış göründü; FPS/tanılama/deney eylemi yoktu. MacBridge’i aç düğmesi ana pencereye döndü. Bağlı panelin durdurma eylemi bu turda gerçek akışta denenmedi. Bütün pencere boyutları, büyük metin ve VoiceOver ayrıca sınanmadı. Yeni uzun test, Windows bağlantısı, izin değişikliği veya eşleştirme yazımı yapılmadı; kullanıcı testini sonlandırdığını bildirdi.

Geliştirici flag'inin açıldığı görünümler derlenir; yeniden kullanılmaları gerektiğinde ilgili yerel kontrol yapılabilir. Kullanıcı güncel tasarımı normal uygulama açılışıyla inceleyebilir. Kurulum/genel dağıtım bu işin dışındadır.

## Windows alıcısı — aynı ürün dili

Kullanıcı Windows için de minimal tasarım ve geliştirme araçlarının varsayılan kapatılmasını istedi. Koyu mat yüzeyler, mavi ana eylem, standart pencere çerçevesi ve statik monitör çizimi kullanıldı. Üçüncü taraf tema/runtime, gölge/blur katmanı veya animasyon eklenmedi. HighContrast açık olduğunda uygulama paleti Windows sistem renklerine döner; bu tercih değiştirilmez. Değişim olayı pencere kapanışında abonelikten çıkarılır.

Normal kullanımda ilk eşleştirme veya kayıtlı Mac için Bağlantıya hazır ol eylemi, aktif dinlemede Durdur, Ağı yenile ve tam ekran vardır. Kayıtlı Mac'i unutma açık onaylı normal ürün işlemi olarak korunur. IP, parmak izi, manuel onay, TLS deneyi, ayrıntılı sayaçlar ve FPS bilgisi günlük görünümde yoktur. `MACBRIDGE_DEVELOPER_TOOLS=1` ortam bayrağıyla eski kontroller açılır; normal başlatmada kapalı ve devre dışıdır. Hata bu bölümü kendiliğinden açmaz. Varsayılan modda saniyelik kare sayacı progress bildirimi de üretilmez; mevcut hata/sonuç tanılama verisi kodda korunur.

Video pikselleri native HwndHost/Media Foundation/Direct3D yolunda kaldı. Karşılama ekranı için native child gizlenir ama oluşturulmuş HWND korunur; Receiving ile görünür olur, bitiş/hata/durdurmada gizlenir. WPF içerik native video üzerine bindirilmez. Tam ekran ve kaynak yaşam döngüsü için mevcut yerleşim kontrolüne görünürlük ve günlük/geliştirici ayrımı senaryoları eklendi. Mac'te çapraz derleme geçti. İlk Windows CI da geçti; görsel incelemede minimum pencerede açıklama kırpılması görüldüğü için çizim küçültüldü ve karşılama içeriğine kaydırma desteği eklendi. Son [Windows CI 47124037566](https://github.com/osmanozbk/MacBridge/actions/runs/47124037566), kaynak `be3f1fe`, bütün adımlarıyla geçti. İlk [47122730565](https://github.com/osmanozbk/MacBridge/actions/runs/47122730565) koşusu da geçmişti; görsel kontrol kırpılma düzeltmesini ayrıca gerektirdi. Son koşuda günlük/dev kontrollerinin ayrımı, gizli native HWND'nin varlığı ve görünürlüğü, Receiving/Completed/Error durum geçişleri, F11/Esc ve önceki normal/büyütülmüş pencere durumuna dönüş, tam client boyutunda native video alanı, minimum pencerede açıklama sınırları ve geliştirici panelinde alt kontrollerin erişilebilirliği geçti. Yerleşim senaryoları geçici UI fixture'ı ve sentetik durum bildirimi kullanır; kullanıcı kimliği/güveni/dinleyicisi açılmaz. Bu fixture'ta günlük eşleştirme düğmesinin pasif görünmesi beklenir.

`layout-idle.png`, `layout-compact.png`, `layout-error.png`, `layout-developer.png` ve `layout-pairing-code.png` görselleri incelendi; son küçük pencere açıklaması tam göründü. RenderTargetBitmap native video piksellerini içermez; gerçek Windows GPU/video kabulü veya OS yüksek kontrast/DPI geçiş testi değildir. HighContrast palet dönüşü kodda vardır, işletim sistemi ayarı bu işte değiştirilmedi. Native decoder derlemesi, mevcut protokol/yerel TLS/eşleştirme testleri de CI'da geçti. Bu aşamada kullanıcının Windows video oturumuna müdahale edilmedi.

Resmi Microsoft kaynakları 3 Aralık'ta okundu: [Button stilleri ve durumları](https://learn.microsoft.com/en-us/dotnet/desktop/wpf/controls/button), [WPF/Win32 airspace](https://learn.microsoft.com/en-us/dotnet/desktop/wpf/advanced/technology-regions-overview), [Visibility](https://learn.microsoft.com/en-us/dotnet/api/system.windows.visibility?view=windowsdesktop-10.0). Basit ControlTemplate fare/odak/basılı/devre dışı durumlarını korur; Hidden yerleşim alanını korumak için, Collapsed geliştirici kontrollerini günlük düzenden çıkarmak için kullanıldı. Native video görüntüsü üzerinde WPF overlay iddiası yoktur.

---

## Önceki arayüz kaydı

# Mac arayüzü — 10 Kasım 2026

Kullanıcı kalan kullanım limitini küçük bir UI iyileştirmesine ayırdı. Kapsam ana kontrol penceresi ve ekran ekleme sheet’inin görünümüdür. Medya protokolü, kuyruk/bitrate/FPS sınırları, cihaz güveni ve keşif yaşam döngüsü değiştirilmedi. Günlük/süresiz oturum geliştirmesi bu işin kapsamına alınmadı.

## Yerleşim

- Native pencere, sade marka başlığı ve tek bağlantı kartı. Ana eylem “Ekran ekle…”, aktarımda aynı yerde “Aktarımı durdur”. Süreli aktarımın 30 saniye olduğu aktif metinde belirtilir.
- 1080p bilgisi ve 30/60 FPS üst sınırı ana ekranda. Kaynak durum etiketi, izin gereksinimi, hata ve kısa son oturum özeti görünür kalır.
- Sanal ekran, yerel deney, manuel IP ve parmak izi araçları varsayılan kapalı “Araçlar ve tanılama” bölümündedir; işlevler korunur. Ekran kaydı izni yerel ağ izni gibi sunulmaz.
- Ekran ekleme sheet’inde cihaz bulunamadığında boş liste yerine açıklama; cihaz satırlarında daha net hiyerarşi. Kod karşılaştırma/onay ve kayıtlı cihaz güven kuralları korunur.
- Semantik sistem renkleri/fontları, SF Symbols ve native GroupBox/button/segmented kontroller. Yeni sürekli animasyon, blur/efekt katmanı, timer, tarama servisi veya bağımlılık yok. Yeni enerji/CPU kazancı ölçülmedi ve iddia edilmez.

## Kaynak kararı

Apple Native App Builder ve SwiftUI Pro rehberleri kullanıldı. [Apple Windows HIG](https://developer.apple.com/design/human-interface-guidelines/windows) ve [GroupBox API](https://developer.apple.com/documentation/swiftui/groupbox) güncel metinleri 10 Kasım 2026 UTC okundu: sistem pencere çerçevesi/aktif-pasif görünümü ve değişen boyuta uyum korunur; ilgili içerik native gruplarla ayrılır. GroupBox macOS 10.15+; mevcut macOS 14 hedefi, Xcode 27.2 / Swift 6.4.2 değişmedi. Pencere başlangıç boyutu 480 × 620, minimum içerik 440 × 540; taşan tanılama içeriği kaydırılır.

## Doğrulama

İmzalı Release derlendi. CUA ile önceki ve yeni ana ekran, yeni cihaz bulunamadı sheet’i incelendi; kırpılan ana metin/eylem görülmedi. Sheet kapatma, araçları açma/kapama, 30→60 FPS seçimi, kayıtlı kimliği okuma ve sanal ekran oluşturma/kaldırma denendi. Sonunda ekran kapalı, araçlar kapalı ve 60 FPS seçili bırakıldı. Uygulama son paketle yeniden açıldı.

Medya/eşleştirme mantığı değişmediği için yeni Windows aktarımı veya enerji deneyi başlatılmadı; düşük etkili sunum değişikliği için uygulamayı taklit eden test eklenmedi. Aktif aktarım/hata/ilk izin/kod onayı görünümleri gerçek oturumla yeniden oynatılmadı. Sistem görünüm ayarları değiştirilmedi; koyu mod, büyük metin ve tüm pencere boyutları ayrıca görsel olarak doğrulanmadı. Semantik renk kullanımı bu kontrollerin geçtiği iddiası değildir.
