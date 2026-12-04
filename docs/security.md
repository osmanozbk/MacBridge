# Güvenlik ve gizlilik

Bu belge güncel native Mac gönderici / Windows alıcısı içindir. Tarayıcı denemesi iptal edilmiştir ve `main` üzerinde bulunmaz. Güvenlik bildirimi: [SECURITY.md](../SECURITY.md).

## Tehdit modeli

Sanal ekrandaki içerik, kalıcı cihaz anahtarları, eş güven kayıtları ve uygulamanın kaynakları korunur. Aynı yerel ağ güvenilir kabul edilmez. Bir ağ katılımcısı keşif ilanı taklit edebilir, dinlenen portlara bağlanabilir veya bozuk veri gönderebilir. İşletim sisteminin ele geçirilmesi ve fiziksel ekranın görülmesi bu korumanın dışındadır.

Uygulama internete port açmaz; UPnP, bulut, telemetri ve uzaktan güncelleme yoktur. Windows dinleyicisi kullanıcı eylemiyle seçilen özel IPv4 adresinde açılır. Firewall kuralı otomatik eklenmez. Özel IP kontrolü kimlik doğrulama yerine geçmez.

## Keşif ve ilk eşleştirme

DNS-SD yalnızca cihaz bulma içindir. İlandaki isim, IP ve parmak izi güven kanıtı değildir. Mac keşfi Ekran ekle penceresi açıkken çalışır; sonuç sayısı ve metadata boyutları sınırlanır.

İlk eşleştirme TCP 54434 üzerinde yerel UKEY2 bileşenini kullanır. İki ekrandaki altı haneli kod karşılaştırılıp iki tarafta açıkça onaylanır. Sertifikalar UKEY2'nin şifreli kanalında aktarılır; şifreli tamamlanma alındısı gelmeden güven kaydı yazılmaz. Sayı doğrudan TLS anahtarı veya erişim token'ı değildir. Kimliklerin özel anahtarları karşı tarafa gönderilmez.

Windows eşleştirme dinlemesi en fazla 15 dakika, seçilen eşleştirme oturumu en fazla 90 saniye, ilk kriptografik görüşme 10 saniyedir. Mac eşleştirme işlemi 90 saniyeyle sınırlanır. Mesajlar gövde tahsisinden önce 16 KiB ile sınırlandırılır. İlk eşleştirme ve bağımlılık sınırları: [pairing/README.md](../pairing/README.md), [easy-pairing.md](easy-pairing.md).

## Günlük video bağlantısı

Video TCP 54433 üzerinde pinli karşılıklı TLS kullanır. Mac, kayıtlı Windows yaprak sertifikasının SHA-256 özetini ve platform SSL politikasını doğrular. Windows kayıtlı Mac sertifikasının pinini, geçerliliğini ve client-auth politikasını doğrular. Platform trust değerlendirmesinde yalnız onaylı yaprak sertifikaya özel güven verilir; sistemin güvenilir kök deposu değiştirilmez. Ağdan sertifika indirme kapalıdır. Kimlik doğrulamasını atlayan callback kullanılmaz.

Video işleyicisine geçmeden mTLS doğrulaması, ardından sabit profil ve decoder-hazır cevabı gerekir. Sertifika değişirse sessizce kabul edilmez; yeniden eşleştirme gerekir. Keşif ilanında doğru pinin görünmesi tek başına video yetkisi vermez.

Günlük alıcının toplam süre veya bağlantı sayısı kotası yoktur. Yetkisiz denemeler alıcıyı kalıcı olarak kapatmaz. Aynı anda tek bağlantı işlenir; `Start(1)` accept backlog isteği, beş saniyelik TLS görüşmesi ve denemeler arasında iptal edilebilir 250 ms bekleme korunur. Bu sınırlar LAN'daki sürekli trafik saldırısına karşı kesintisiz erişim garantisi değildir. Geliştirici TLS tanılaması ayrı olarak 15 dakika ve 16 toplam denemeyle sınırlıdır.

## Kimlik saklama ve unutma

Mac kimliği ve eş güven kaydı Keychain'dedir. Windows özel anahtarı CurrentUser sertifika/anahtar deposunda; herkese açık eş pin kaydı kullanıcının LocalApplicationData dizinindedir. Eş kaydı yerel kimliğin pinine bağlanır; başka yerel kimliğe ait kayıt reddedilir. Kimlik süresi dolarsa sessizce yeni kimlik üretilmez.

Mevcut sürüm tek kayıtlı karşı cihaz tutar. Yeni eşleştirme eskisinin yerini alır. Unutma güven kaydını kaldırır; özel anahtarı veya işletim sistemi izinlerini sıfırlamaz. Sonraki bağlantıda mevcut pin tekrar doğrulanır. İki farklı cihazın diskine atomik yazma garantisi yoktur; tek tarafta kayıt hatası yeniden eşleştirme gerektirebilir.

## Veri ve kaynak sınırları

[MBV1 protokolü](video-stream.md) sürüm, tip, uzunluk, sıra ve zaman alanlarını doğrular. H.264 access unit en fazla 2 MiB'dır; gövde ayrılmadan uzunluk kontrol edilir. Kısmi başlık/gövde, bilinmeyen NAL türü, uygunsuz SPS/PPS/IDR ve geçersiz zaman/sıra reddedilir. Native decoder boyut/zaman ve 1080p çıktı sınırlarını ayrıca denetler; çıktı döngüsü sınırlıdır.

Göndericide tek kare kredisi ve en güncel tek bekleyen ham yüzey tutulur. ScreenCaptureKit queueDepth 3, encoder kapasitesi en fazla iki işlemdeki karedir. Windows decoder kanalı iki kareyle sınırlıdır. Süresiz iş veya kare başına UI görevi oluşturulmaz. Kare onayı ilk karede iki saniye, sonraki karelerde 250 ms sınırına tabidir; bu, toplam oturum kotası değildir.

## Yakalama, izinler ve yaşam döngüsü

Normal bağlantı yalnız uygulamanın oluşturduğu sanal ekranı yakalar. Boş/ana ekran kimliği, kayıp ekran, yansıtma veya beklenmeyen boyut reddedilir; fiziksel ana ekrana fallback yapılmaz. Görüntü/ses dosyası oluşturulmaz ve ses yakalanmaz. Klavye/trackpad Mac'te kaldığından Accessibility veya Windows giriş enjeksiyonu izni gerekmez.

Ekran kaydı izni kullanıcının açık eylemiyle macOS'tan istenir. TCC veritabanı, güvenlik ayarları ve başka uygulama izinleri kodla değiştirilmez. İmza kimliğinin değişmesi yeniden izin gerektirebilir. Ad-hoc imza, Developer ID/notarization veya kararlı dağıtım kimliği yerine geçmez.

Kilit, uyku, oturum pasifliği, ekran yapılandırma değişimi ve kopmada yeni kare kabulü kapatılır; bağlantı, encoder, yakalama ve sanal ekran temizlenir. Kendiliğinden yeniden aktarım başlamaz. Gerçek kilit ve Ethernet kopması denendi; tüm OS sürümlerindeki gerçek uyku/uyanma, izin geri çekme ve çökme davranışı kabul edilmiş sayılmaz. Kilit bildirimlerinin bir kısmı belgelenmemiştir ve kimlik doğrulama sınırı değildir. [Yaşam döngüsü](session-lifecycle.md), [güncel eksikler](work-plan.md).

## Tanılama ve kabul sınırları

Geliştirici araçları normal arayüzde gizlidir; `MACBRIDGE_DEVELOPER_TOOLS=1` yalnız arayüz tercihi olup güvenlik sınırı değildir. Açıkça başlatılan süreli yerel yakalama deneyi, alıcı yokken yakalama yapılmaması kuralının geliştirme istisnasıdır. CLI sentetik testler kendi sınırlarına sahiptir. Kimlik import aracı özel malzemeyi stdin üzerinden taşır; komut satırına veya dosyaya yazmaz.

Varsayılan loglar piksel, özel anahtar veya kullanıcı ekran içeriği taşımaz. Yine de hata/yerel ölçüm raporları cihaz adı, IP ve yerel dosya yolu içerebilir; paylaşmadan önce kontrol edilmelidir. Derleme ve ham ölçüm çıktıları Git dışında tutulur. Bağımlılık bildirimleri uygulamalarla paketlenir; ana projenin MIT lisansı bu bileşenlerin lisanslarının yerine geçmez.

4 Aralık 2026 kaynak incelemesinde yetkisiz denemelerin günlük alıcıyı durdurması düzeltildi. İnceleme platform decoder internallerini ve bütün upstream bağımlılıklarını denetlemedi; kaynak incelemesi güvenlik garantisi değildir. Geçmiş ölçümler ile güncel durum [açık kaynak hazırlık notunda](open-source.md) ayrılır.
