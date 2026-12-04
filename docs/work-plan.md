> **4 Aralık 2026, 0.1.9:** İlk Mac kimliği uygulama içinde hazırlanır; derleme çıktısı `.noindex` klasöründedir. Windows self-contained installer/ZIP hazır; Mac Developer ID imzası ve Apple noter onayı tamamlandı. Windows paketleri imzasızdır. Güncel akış ve doğrulama: [kurulum sürümü](installation-release.md). Aşağıdaki tarihli kayıtlar eski sürümlerin durumunu anlatır.

> **3 Aralık 2026 — kullanıcı kararı:** Tarayıcı/WebRTC denemesi iptal edildi. Kullanıcı bağlantı kararsızlığını ve Mac'te daha fazla ısınma hissettiğini bildirdi; kontrollü enerji karşılaştırması yapılmadı. Aktif ürün native Mac gönderici + Windows alıcısıdır. Tarayıcı kodu `codex/browser-receiver-experiment` dalında iptal edilmiş deney olarak arşivlendi. Native geri dönüş noktası `checkpoint/native-before-browser-20261203` (`d7caf5b`). Kullanıcı yeniden istemedikçe tarayıcı yolu geliştirilmez veya test edilmez.

# Kişisel kullanım planı — 3 Aralık 2026

Kullanıcı kararı: uzun test kampanyasını burada durdurup mevcut sürümü kişisel günlük kullanımda değerlendireceğiz. Bu planın ardından 0.1.9 kurulum paketleri tamamlandı; güncel dağıtım durumu [paket kaydında](installation-release.md). Önceki kabul listesi artık bu kişisel sürümü kullanmaya başlamanın ön koşulu değildir; yapılmamış kontroller geçmiş sayılmaz.

## Şimdi

- Günlük bağlantı, kısa kodla eşleştirme, genişletilmiş ekran, tam ekran ve durdurma mevcut haliyle kullanılır. [Kısa kullanım rehberi](personal-use.md).
- Yeni özellik, refactor veya arka plan servisi eklenmez. Sabit 60 FPS için kuyruk, timeout veya kaynak tüketimi artırılmaz. Mac'in düşük pil/CPU/bellek maliyeti öncelik olarak kalır.
- Kullanımda karşılaşılan somut hata ele alınır; aşağıdaki bütün kontrollerin peşinen tamamlanması beklenmez. Günlük bağlantı 60 FPS üst sınırındadır; FPS tercihi/bilgisi gösterilmez. Tanılama kodu korunur, varsayılan gizlidir.

## Bu aşamanın sonucu

Kullanıcının iki konseptiyle kompakt Mac penceresi, statik çift ekran çizimi ve sade menü paneli uygulandı. Windows alıcısı aynı koyu ürün diline uyarlandı; geliştirici kontrolleri iki tarafta varsayılan gizli, kodları korunuyor. Windows günlük/dev görünürlük ve tam ekran kontrolü CI'da geçti. [Tasarım ve doğrulama kaydı](ui-refresh.md). Kullanıcı gerçek günlük kullanımının akıcı ve sorunsuz olduğunu bildirdi; ölçülmüş FPS/gecikme/pil kabulü yerine geçmez.

Mac/Windows günlük arayüzü sadeleştirildi; Mac GUI ve Windows CI geçti. Wi-Fi laptopta [30 dakikalık aktarım](wifi-long-validation-20261203.md) 85514/85514 kare ve temiz kapanışla tamamlandı. Ortalama 47.5 FPS; 50–60 hedefinin biraz altında. Bu kayıt pil ömrü garantisi veya genel ürün desteği değildir.

## Kişisel kullanım sırasında bakılacaklar

1. Kopma/donma olursa ağ türünü, ne yaparken olduğunu ve Windows tanılama sonucunu not et; önceki Ethernet masaüstü kopmasının nedeni açık.
2. Gerçek iş yükünde rahatsız eden pil/ısı/bellek maliyeti veya yazı netliği sorunu görülürse o senaryoyu ölçüp düzelt.
3. Uyku/uyanma, izinler, yeniden eşleştirme ve farklı ekranlarda karşılaşılan sorunları günlük kullanımda kaydet.

20 bağlantı döngüsü, kontrollü uzun enerji/pil karşılaştırması, kapsamlı DPI/VoiceOver/GPU/netlik/gecikme ve güven kalıcılığı kampanyası bu turda yapılmayacak. Genel dağıtıma karar verilirse ilgili kabul maddeleri yeniden açılır.

<details>
<summary>Önceki ayrıntılı kontrol listesi — ertelenen işler ve geçmiş kanıtlar</summary>

## A — Windows gerektirmeyen işler

| İş | Durum ve kabul |
| --- | --- |
| Belgeleri güncel durumla eşitleme | Bu belge güncel sıralamadır. Eski altı adımlı plan ve roadmap tarihsel aşama kaydı olarak korunur. |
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

</details>

## Şimdilik kapsam dışı

Tarayıcı alıcısı, ses, 4K/HDR/HEVC, internet üzerinden erişim, çoklu alıcı ve otomatik güncelleme bu kabul işlerini kapatmak için gerekli değildir. Yeni runtime, bulut veya telemetri eklenmez.

## Kanıtların okunması

- [3 Aralık 30 dakika Wi-Fi](wifi-long-validation-20261203.md): 85514/85514, temiz kapanış; 47.5 FPS ve kaynak sınırları.

- [3 Aralık Wi-Fi laptop](wifi-laptop-validation-20261203.md): 6 dk ve eşleşen alıcı sayaçları.
- [27 Kasım Mac kontrolleri](mac-only-validation.md): bu çalışma içindeki gerçek sonuçlar ve açık sınırlar.
- [Sürekli oturum](continuous-session.md): önceki gerçek Windows 180 sn ve sabit içerik sonuçları.
- [Enerji kaydı](energy-validation.md): kısa ölçümün neden ürün enerji bütçesi vermediği.
- [Altı adımlı geçmiş](next-steps.md), [aşama geçmişi](roadmap.md): önceki kayıtlar; güncel kalan işler için bu belge esas alınır.
