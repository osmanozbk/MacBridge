# MacBridge’i kullanma

Mac gönderici, Windows ikinci ekran alıcısıdır. Klavye ve trackpad Mac’te kullanılır; Windows’tan uzaktan giriş gönderilmez.

## Aç ve bağlan

Mac’te Applications klasöründeki MacBridge’i, Windows’ta kurulu MacBridge alıcısını aç. Hazır paketler için SDK veya terminal gerekmez. Kaynaktan çalıştırma adımları [geliştirme rehberinde](development.md) ve [Windows rehberinde](../windows/README.md).

1. İlk kullanımda Windows’ta **Mac ile eşleştir…** seç.
2. Mac’te **Ekran ekle…** ile bilgisayarını bul. İki ekrandaki kısa kodu karşılaştırıp ikisinde de onayla.
3. Sonraki kullanımlarda Windows’ta **Bağlantıya hazır ol**, Mac’te **Ekran ekle…** seç. IP/parmak izi taşımana gerek yoktur.
4. Mac pencerelerini ikinci masaüstüne taşı. Windows’ta **F11** tam ekranı açar, **Esc** geri döndürür.
5. Mac’te **Bağlantıyı kes** veya Windows’ta **Durdur** ile oturumu kapat. Mac sanal ekranı da kaldırır.

Mevcut sürüm tek kayıtlı Windows kimliği tutar; farklı cihaz eşleştirmek öncekinin yerini alır.

## İzinler ve pencere davranışı

Mac’te ekran kaydı ve gerekirse yerel ağ iznini macOS üzerinden ver. İzin değişiminden sonra sistem isterse yalnız MacBridge’i kapatıp aç. Karşı cihazda sertifika veya güven kökü kurmak gerekmez.

Mac kontrol penceresini kapatmak uygulamayı kapatmaz. Menü çubuğundan yeniden açabilir veya **Çıkış** seçebilirsin. Kilit, uyku veya bağlantı kopması sonrası aktarım kendiliğinden başlamaz; açıkça yeniden bağlan.

Görünüm tercihi yardım penceresinde Sistem/Açık/Koyu olarak saklanır. Günlük arayüzde FPS ayarı ve tanılama yoktur. Geliştirici araçları için [geliştirme rehberine](development.md) bak.

## Sorun olursa

- Cihaz bulunamıyorsa alıcının hazır ve iki bilgisayarın aynı yerel ağda olduğunu kontrol et. macOS yerel ağ iznini ve Windows ağ iznini kontrol et.
- Ağ/IP değiştiyse Windows’ta **Durdur → Ağı yenile → Bağlantıya hazır ol** sırasıyla yeniden başlat.
- Donma veya kopmada alıcıyı yeniden hazırla ve Mac’ten tekrar bağlan. Kimliği unutmak veya izinleri sıfırlamak ilk çözüm adımı değildir.
- Sorunu bildirirken yaptığın işi, Wi-Fi/Ethernet bilgisini ve iki taraftaki hata metnini ekle. Parola, özel anahtar veya kişisel ekran görüntüsü paylaşma.

[Bilinen sınırlar](work-plan.md), [Mac kurulumu](macos-installation.md), [son uzun aktarım ölçümü](wifi-long-validation-20261203.md).
