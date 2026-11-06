# Mac kullanım senaryoları — 6 Kasım 2026

4. adımın temel kontrolleri. Windows/ağ geliştirilmedi; uzun performans testi başlatılmadı. Üretim kodunda sorun gözlenmediği için bu çalışmada yeni çalışma zamanı mantığı eklenmedi.

## Programatik ekran kontrolleri

Üç yeni test mevcut `VirtualDisplayLifecycleTests` sıralı grubuna eklendi. Ayrı test gruplarının aynı anda global ekran listesini değiştirmemesi için ortak serialized grup korundu. Gerçek ekran testleri yalnızca MACBRIDGE_DISPLAY_TEST=1 ile etkinleşir.

- Kendi sanal ekranımız public CGConfigureDisplayOrigin ile ana ekranın üstüne taşındı. Yeni konum gözlendi; 1080p genişletilmiş oturum kapatılmadı. Sonunda ekran kaldırıldı.
- Kendi sanal ekranımız 1280 × 720 moduna alındı; değişiklik işleyicisi oturumu kaldırdı. Aynı DisplaySession ile yeniden oluşturma 1920 × 1080 ve yansıtmasız durumda geçti; eski hata temizlendi.
- Kendi sanal ekranımız public CGConfigureDisplayMirrorOfDisplay ile ana ekranı yansıtacak şekilde ayarlandı. Yansıtma gözlendi; işleyici oturumu kaldırdı. Aynı oturumla yeniden oluşturma 1080p genişletilmiş durumda geçti.

Yapılandırmalar `.forAppOnly`; kalıcı ekran düzeni kaydedilmedi. Testler fiziksel ekran kimliğini hedef almadı; yansıtma master'ı mevcut ana ekrandı. Bu testlerde medya yakalaması çalışmıyordu; doğrudan DisplaySession işleyicisi çağrıldı. Sistem Ayarları arayüzünden aktif yakalama sırasında elle yansıtma/yerleşim değişikliği tamamlanmış sayılmaz. Önceki gerçek capture + mod değişikliği koşusu ayrı [kararlılık kaydındadır](stability-validation.md).

## Başka uygulama penceresi

CUA ile TextEdit açıldı; başlangıçtaki Open penceresinden New Document seçilerek yalnızca test için boş Untitled pencere oluşturuldu. Hiçbir kullanıcı dosyası açılmadı veya metin yazılmadı.

MacBridge kontrolünden 1080p sanal ekran oluşturuldu. TextEdit Window menüsünde Move to MacBridge seçildi. Sonraki menüde hedefin Move to Built-in Retina Display olarak değiştiği gözlendi; pencerenin sanal ekrana geçtiği doğrulandı. Pencerenin ekran görüntüsü incelendi.

MacBridge kontrolünden ekran kaldırıldı. TextEdit penceresi kalan fiziksel ekranda görüntülendi ve erişilebilir kaldı; ilgili ekran taşıma seçenekleri menüden kalktı. Boş test penceresi Command-W ile kapatıldı; belge oluşturulup kaydedilmedi. MacBridge sanal ekranı kapalı bırakıldı.

Bu sonuç bir TextEdit penceresine aittir. Her uygulama, tam ekran/Spaces, sekmeli pencere veya çökme durumunda bütün pencerelerin geri geleceği garantisi değildir. Uygulamaların pencere konumlarını izleyen veya zorla düzelten bir servis eklenmedi; geri yerleştirmeyi macOS yaptı.

## API dayanakları

6 Kasım 2026'da güncel resmi Markdown/DocC metinleri okunmuştur:

- [CGConfigureDisplayOrigin](https://developer.apple.com/documentation/coregraphics/cgconfiguredisplayorigin(_:_:_:_:)): global koordinatta ana ekranın başlangıcı (0,0); konum istenene en yakın, boşluksuz/örtüşmesiz uygulanabilir. Test istenen değer varsayımı yerine üst tarafta gerçek konumu gözledi.
- [CGConfigureDisplayMirrorOfDisplay](https://developer.apple.com/documentation/coregraphics/cgconfiguredisplaymirrorofdisplay(_:_:_:)): ekranı bir yansıtma kümesine ekler; null master yansıtmayı kapatır. Test gerçek mirror durumunu kontrol etti.

İlk eksik URL 404 verdi; resmi arama ve parent symbol çözümlemesiyle doğru sayfalar alındı. Derleme alt sınırı macOS 14, yerel test macOS 27.2 / Xcode 27.2 / Swift 6.4.2. Yeni SDK veya sürüm desteği iddiası yok; stable/beta kanalı ayrıca doğrulanmadı.

## Açık kalanlar

- Sistem Ayarları üzerinden elle, aktif yakalama sırasında yerleşim/yansıtma değişiklikleri.
- Başka uygulamalar, tam ekran/Spaces ve çoklu pencere dönüşü.
- 1–3. adımlardaki uyku/izin, uzun ölçüm ve tahsis/enerji kontrolleri korunur; bu aşama onları kapatmaz.

## Son test kaydı

MACBRIDGE_DISPLAY_TEST=1 MACBRIDGE_MEDIA_TEST=1 swift test --package-path macOS --configuration release: 20 test, 6 suite, 0 hata; test süresi 59,624 saniye. 20 oluşturma/kaldırma döngüsü de tamamlandı. Ayrı public ekran listesi son kontrolünde başlangıçtaki fiziksel ekran kaldı: ID 1, 1470 × 956, (0,0), main=true, mirror=0; başlangıçla aynıydı. Donanım encoder testlerinin kare sayıları eşzamanlı test yükünde işlev kontrolüdür, performans ölçümü sayılmaz.
