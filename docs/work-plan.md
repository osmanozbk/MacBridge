# Güncel iş planı — 3 Aralık 2026

Mac ana bilgisayar, Windows yalnızca görüntü alıcısıdır. Öncelik Mac üzerinde düşük enerji, CPU ve bellek maliyetidir; sabit 60 FPS için tüketim veya kuyruk artırılmaz. Bu aşamada 50–60 FPS yeterlidir. Plan uygulama ile gerçek cihaz kabulünü ayrı tutar.

## Güncel ürün aşaması

Kurulum ve dağıtım kullanıcı kararıyla sonraya bırakıldı. Günlük bağlantı ve ilk kullanım arayüzü sadeleştirildi; Mac GUI ve Windows CI kontrolü geçti; teknik kabul açıkları kapanmadan üretim hazır denmeyecek. [3 Aralık ürün çalışması ve doğrulaması](product-beta.md).

## A — Windows gerektirmeyen işler

| İş | Durum ve kabul |
| --- | --- |
| Belgeleri güncel durumla eşitleme | Bu belge güncel sıralamadır. Eski altı adımlı plan ve roadmap tarihsel aşama kaydı olarak korunur. Sohbet artık MacBridge proje klasöründedir. |
| Mac Release derleme / normal testler | 27 Kasım yeniden geçti; donanım/ekran/interop opt-in testleri bu sonucun içinde geçti sayılmaz. |
| Gerçek donanım H.264 sınır testleri | 5 test ayrıca geçti: 30/60 profil, hatalı girdi, pause, Annex B ve metadata. |
| Sanal ekran / sentetik yaşam döngüsü | 10 test ayrıca geçti; bunların içindeki 20 oluşturma-kaldırma döngüsü ağ bağlantı döngüsü değildir. |
| Yerel mTLS / video hata senaryoları | Localhost üzerinde 8 senaryo geçti. Gerçek Windows GPU, görüntü veya ağ kabulü değildir. |
| Kurulum / paket doğrulama | İmzalı bundle ile 2 geçici kurulum testi ve yeniden üretilen ZIP/salt okunur DMG imza/dosya/manifest eşliği geçti; notarization değildir. |
| Sürekli hareketli yerel yakalamada 30 dakika | 1800 sn tamamlandı; CPU/RSS, üç physical footprint örneği, termal durum, encoder kuyruğu ve ekran temizliği kaydedildi; sonuç [Mac doğrulama kaydında](mac-only-validation.md). Windows veya tam sistem pil kabulü değildir. |
| Footprint artışını ayırma | Yeni 30 dk koşusunda 116→131 MiB; UI etkileşimi/Canvas ve encoder etkisi ayrılmadı. Saf tekrar ve tutulan tahsis profili açık; bellek bütçesi tamamlanmış değildir. |
| Yerel eşleştirme birlikte çalışabilirliği | Native 20 geçici oturum, C# sınırları ve Swift–C# interop geçti; kalıcı cihaz güveni yazılmadı. Sonuç doğrulama kaydında. |
| Gerçek uyku/uyanma, ekran uyuması, oturum değişimi | Windows gerekmez; kullanıcı 27 Kasım'da fiziksel testleri sonraya bıraktı. Sentetik olaylar bunları kapatmaz. |
| Ekran kaydı / yerel ağ izni ret ve geri verme | Kullanıcının macOS güvenlik arayüzünde işlem yapması gerekir; otomatik olarak izin değiştirilmez. Sonraya bırakıldı. |
| Diğer uygulamalar / Spaces / elle ekran düzeni | Safari test penceresini sanal ekrana taşıma/tam ekran modu ve aktif yakalamada Kaldır denendi. Fiziksel ekrana dönüş/Spaces ve Sistem Ayarları üzerinden değişiklikler ayrıca doğrulanmalı. |
| VoiceOver / klavyeyle kullanım | 3 Aralık rehberden cihaz seçimine geçiş ve Esc ile rehber kapatma geçti; tam klavye dolaşımı/VoiceOver açık. AX etiketlerinin varlığı tam VoiceOver kabulü sayılmaz. |
| Yerel A/B enerji karşılaştırması | Windows gerekmez, fakat sabit parlaklık/güç/arka plan ve tekrarlı uzun ölçüm gerekir. Mevcut kısa enerji kaydı yeterli değil. Yönetici powermetrics doğrulaması kullanıcıda kalır. |
| Genel Mac dağıtımı | Windows gerekmez; Developer ID/notarization için uygun imza/Apple hesap erişimi (bu Mac’te Developer ID kimliği 0), Gatekeeper için başka temiz Mac gerekir. Yerel geliştirme imzası yeterli değildir. |

Otomatik kontroller bittiğinde bile kullanıcı katılımı, kontrollü ortam, başka Mac veya imza hesabı gerektiren satırlar açık kalır. Koşul sağlanmadan tamamlandı işaretlenmez.

## B — Gerçek Windows ortamı gereken işler

1. **Tam aktarımın Mac maliyeti:** aynı içerikle kapalı / sanal ekran / yerel kodlama / gerçek Windows aktarımı fazları. [Performans yöntemindeki](performance.md) ısınma, süre ve tekrarlarla sistem etkisi; ayrı şarjdan çıkarılmış pil karşılaştırması. Son CPU/footprint/enerji bütçeleri bundan sonra belirlenir.
2. **Uzun uçtan uca kararlılık:** 3 Aralık Wi-Fi laptopta 1800 sn / 85514 gelen ve gösterilen kareyle tek oturum kontrolü geçti ([30 dk kayıt](wifi-long-validation-20261203.md)); ortalama 47.5 FPS, 50–60 hedefinin altında. Mac footprint 120.88→119.58→121.56 MiB; Windows süreç bellek eğilimi ölçülmedi. Aynı süreçte 20 gerçek bağlantı/kopma döngüsü hâlâ açık. Önceki Ethernet masaüstü kopması farklı cihaz olduğundan çözülmüş sayılmaz ([önceki kayıt](windows-validation-20261127.md)).
3. **ACK / düşük FPS araştırması:** önceki 54 sn zaman aşımı ve değişken 6–47 FPS durumlarını aynı kaynakla tekrar üretme; capture/encoder/ağ/decoder/onay aşamalarını ayırma. Önceki başarılı koşu kök nedenin çözüldüğü anlamına gelmez.
4. **Görüntü kabulü:** metin/kaydırma, renk aralığı, netlik, ölçülmüş uçtan uca gecikme ve gerçek GPU decoder kullanımı. Mac/Windows saatleri doğrulanmadan farklarına gecikme denmez.
5. **Alıcı arayüzü:** farklı DPI, yüksek kontrast, pencere yeniden boyutlandırma, F11/Esc, ekran/GPU değişimi. CI geometrisi gerçek kullanıcı cihazının yerine geçmez.
6. **Güvenin kalıcılığı:** Windows uygulama/OS yeniden başlatması; unutma sonrası iki uçta eski kimliğin reddi; ret/iptal/yanlış kod; başka cihaz/ağda yeniden keşif. Mevcut kayıtlar silinmeden test için onay alınır.
7. **Gerçek bağlantıda kalan sistem olayları:** Mac yerel uyku/izin kabulünden sonra aynı durumların alıcıyla birlikte tekrarı; kilit/kopma sonrası kendiliğinden aktarım başlamaması.
8. **Windows kullanıcı kurulumu:** kaynak kod, SDK veya C++ derleme araçları istemeyen paket; temiz Windows'ta runtime gereksinimi, DLL'ler, ilk ağ izni, açılış/kaldırma ve sürüm bilgisi doğrulaması.

## Şimdilik kapsam dışı

Tarayıcı alıcısı, ses, 4K/HDR/HEVC, internet üzerinden erişim, çoklu alıcı ve otomatik güncelleme bu kabul işlerini kapatmak için gerekli değildir. Yeni runtime, bulut veya telemetri eklenmez.

## Kanıtların okunması

- [3 Aralık 30 dakika Wi-Fi](wifi-long-validation-20261203.md): 85514/85514, temiz kapanış; 47.5 FPS ve kaynak sınırları.

- [3 Aralık Wi-Fi laptop](wifi-laptop-validation-20261203.md): 6 dk ve eşleşen alıcı sayaçları.
- [27 Kasım Mac kontrolleri](mac-only-validation.md): bu çalışma içindeki gerçek sonuçlar ve açık sınırlar.
- [Sürekli oturum](continuous-session.md): önceki gerçek Windows 180 sn ve sabit içerik sonuçları.
- [Enerji kaydı](energy-validation.md): kısa ölçümün neden ürün enerji bütçesi vermediği.
- [Altı adımlı geçmiş](next-steps.md), [aşama geçmişi](roadmap.md): önceki kayıtlar; güncel kalan işler için bu belge esas alınır.
