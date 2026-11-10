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
