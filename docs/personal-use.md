# MacBridge — kişisel kullanım

Mevcut sürüm günlük kişisel kullanım için sabitlendi. Mac gönderici, Windows ikinci ekran alıcısıdır. Kurulum/genel dağıtım işi bu aşamada yapılmadı.

## Aç ve bağlan

**Mac:** mevcut derlenmiş uygulamayı aç. Depo klasöründeki Terminal'den:

```sh
open build/MacBridge.app
```

**Windows:** repo klasöründe mevcut komutu çalıştır:

```powershell
dotnet run --project .\windows\MacBridge.Receiver.csproj -c Release
```

Kod güncellemesi gönderildiğinde önce eski uygulamayı kapat, `git pull --ff-only` yap, ardından çalıştır. Günlük açılışta pull veya yeniden eşleştirme gerekmez. Kaynaktan Windows çalıştırma mevcut .NET/C++ geliştirme araçlarını kullanır; araç gerektirmeyen dağıtım paketi bu aşamanın dışındadır.

1. Aynı yerel ağdaki Windows'ta **Bağlantıya hazır ol**'a bas.
2. Mac'te **Ekran ekle…** ile kayıtlı bilgisayarını seç.
3. Mac'teki pencerelerini ikinci masaüstüne taşı. Klavye ve trackpad Mac'te kullanılır.
4. Windows'ta **F11** tam ekran, **Esc** geri dönüştür. Mac'te **Bağlantıyı kes** (menüde **Aktarımı durdur**) sanal ekranı da kaldırır.

İlk kez veya farklı Windows bilgisayarla bağlanırken önce Windows'ta **Mac ile eşleştir…** seç; Mac'te cihazı bulup iki taraftaki kısa kodu karşılaştır ve onayla. Aynı kayıtlı cihazda tekrar kod/IP/parmak izi taşıman gerekmez. Mevcut sürüm tek kayıtlı Windows kimliği tutar; farklı cihaz eşleştirmek öncekinin yerini alır.

Ekran kaydı veya yerel ağ izni istenirse macOS üzerinden ver. Mac kontrol penceresini kapatmak uygulamayı kapatmaz; menü çubuğundan yeniden açabilir veya **Çıkış** seçebilirsin. Kilit/uyku/kopma sonrası paylaşım kendiliğinden başlamaz; yeniden bağlan.

## Tercihler

Günlük bağlantı 60 FPS üst sınırıyla çalışır; FPS seçimi veya bilgisi arayüzde gösterilmez. Gerçek kadans içerik ve ağa göre değişir; sabit 60 garantisi verilmez. Görünüm tercihi yardım penceresinde Sistem/Açık/Koyu olarak korunur.

Geliştirici araçları normal arayüzde gizlidir. Kodu silinmedi; gerektiğinde uygulama kapalıyken Terminal'den açıkça etkinleştirilebilir:

```sh
MACBRIDGE_DEVELOPER_TOOLS=1 ./build/MacBridge.app/Contents/MacOS/MacBridge
```

Bu yalnız o başlatmaya aittir; normal açılışta araçlar yine gizlidir. Menü çubuğundaki küçük panel durum, uygulamayı açma, aktarımı durdurma ve çıkış eylemlerini içerir. Süreli deneyler normal günlük bağlantıdan ayrıdır.

## Sorun olursa

- Bulunamıyorsa Windows alıcısının hazır ve iki cihazın aynı ağda olduğunu kontrol et. IP değiştiyse Windows'ta **Bağlantı ayrıntıları ve tanılama → Adresleri yenile**, ardından alıcıyı yeniden hazırla.
- Donma/kopmada Mac'ten durdurup Windows alıcısını yeniden hazırla ve tekrar bağlan. Kimliği unutmak veya izinleri sıfırlamak ilk çözüm adımı değildir.
- Not almak yeterli: **ne yapıyordun, Wi-Fi/Ethernet, iki taraftaki hata, Windows tanılama sonuç metni**. Parola/özel anahtar paylaşma; görüntü kaydı almana gerek yok.

Kalan uzun kontroller kişisel kullanıma bırakıldı; yapılmış sayılmıyor. [Kısa plan ve ertelenen işler](work-plan.md), [son gerçek aktarım sonucu](wifi-long-validation-20261203.md).
