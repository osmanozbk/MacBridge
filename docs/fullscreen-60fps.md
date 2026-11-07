# Tam ekran video ve 60 FPS profili — 0.1.5

7 Kasım 2026. Kullanıcının Windows ekran görüntüsünde F11 ile pencere büyümüş, eşleştirme paneli açık kaldığından video yalnızca yaklaşık 860 × 480 alanda gösterilmişti. Sorun kaynak H.264 çözünürlüğünden önce pencere yerleşimiydi. Aynı görüntüde Gelen/Gösterilen 254/254 okunuyor; bu, ilk 10 saniyelik koşunun uygulama sayaçlarını ayrıca destekler.

## Yerleşim

- F11 artık başlığı, bağlantı/eşleştirme bölümünü ve durum çubuğunu gizler; dış boşluk sıfırlanır ve video dört Grid satırının tamamını kaplar. Esc veya tekrar F11 önceki boyutu/konumu ve normal ya da büyütülmüş pencere durumunu geri getirir.
- Pencere modunda eşleştirme/tanılama bir Expander içindedir. Kayıtlı eş varsa kapalı başlar; yeni eş kurulurken açıktır. Görüntü alıcısı başlatıldığında da kapanır. Bağlantı adresi/Başlat/Durdur kontrolleri pencere modunda erişilebilir kalır.
- Native renderer kaynak 16:9 oranını korur; farklı oranlı monitörde yalnızca gerekli siyah şeritler kalabilir. Görüntü kenarlara ulaşsın diye metni/geometriyi bozacak esnetme eklenmez.
- Tam ekranda kontroller gizlidir; alıcıyı durdurmak için önce Esc ile pencereye dönülür. Sessiz otomatik tam ekran veya klavye kısayolu değişikliği yoktur.

## FPS

Varsayılan video/test profili artık 1920 × 1080 / 60 FPS üst sınırıdır. Mac video bölümünde 30 ve 60 seçilebilir; 30 seçeneği pil/karşılaştırma için korunur. Yerel tanılama ve video doğrulamasında 60 varsayılandır; --fps=30 ile eski profil açıkça seçilir.

60 değeri yalnızca etikete yazılmadı: ScreenCaptureKit minimum kare aralığı, VideoToolbox beklenen hız ve kare süresi, MBV1 başlangıç alanı, Windows profil doğrulaması, native decoder medya tipi/kare süresi ve D3D11 video processor hızı aynı değeri kullanır. Alıcı yalnızca 30/60 kabul eder; 120/bozuk codec/reserved alanı reddedilir. Eski 30 FPS başlangıç mesajı uyumludur. Eski native giriş noktası korunur; yeni FPS parametresi ayrı isimli giriş noktasındadır, eski DLL ile yanlış argüman sayısında çağrı yapılmaz. 60 için iki platform da güncellenmelidir.

Bitrate 12 Mbit/s olarak bırakıldı; bir seferde FPS değişkeni değiştirilir. Mevcut tek kredi, bir en güncel ham yüzey ve 2 MiB access-unit sınırı korunur. Ağ, encoder ve decoder çevrimi yetişmezse kaynak kareler birikmez; ham kareler atlanabilir. Bu sürümde aktarım penceresi büyütülmedi. Tek kredi gerçek Wi-Fi throughput'unu sınırlayabilir; gerçek laptop FPS ölçümü sonraki koşuda yapılacaktır.

60 FPS istenmesi sabit 60 görüntü/s garantisi değildir. Enerji/CPU ve netlik etkisi ayrıca ölçülür. İlk kodlama/sürücü ısınması, test çizimi ve ağ gecikmesi sayımlara dahildir; sağlık/ergonomi sonucu çıkarılmaz.

## Doğrulama

- Swift profil ve donanım encoder testleri: 30/60 ilanı, diğer FPS reddi, gerçek 60 yapılandırması ve bozuk AVCC/pause kontrolleri geçti (5 test).
- Yerel imzalı Mac → donanım H.264 → mTLS → .NET ayrıştırıcı: 60 hedefli 5 saniyede 264/264, 30 hedefli koşuda 145/145 onay görüldü. İlk testle aynı sırada kısa donanım testleri de çalıştığından bu sayılar eş koşullu performans karşılaştırması değildir.
- Gecikmeli onay, yanlış onay, tıkanma, kopma ve yanlış hazır cevabı testleri geçti; yedi koşuda da sanal ekran kaldırıldı. Bunlar gerçek Windows decoder testleri değildir.
- Windows UI regresyonu, gerçek WPF penceresi ve native child HWND boyutlarını kontrol eder: tam ekranda video client alanı tüm pencere client alanına eşit olmalı; F11/Esc boyut ve önceki maximize durumunu geri getirmeli. Test kimlik/güven kaydı veya dinleyici açmaz.
- Windows MSVC, WPF ve UI regresyonunun sonucu tamamlanınca aşağıya kaydedilir. Fiziksel laptopta yeni tam ekran düzeni ve 60 FPS görüntü henüz görülmedi.

## Kaynaklar ve kararlar

7 Kasım 2026'da güncel resmi kaynaklar okundu. Proje hedefi macOS 14, .NET 10 ve mevcut SDK'lar korunur.

- [Apple ExpectedFrameRate](https://developer.apple.com/documentation/videotoolbox/kvtcompressionpropertykey_expectedframerate): bu değer bir encoder ipucudur, gerçek hız garantisi değildir. Capture aralığı ve sample süreleri de 60'a taşındı; sonuç sayımı ayrı tutuldu.
- [WPF WindowState](https://learn.microsoft.com/en-us/dotnet/api/system.windows.window.windowstate?view=windowsdesktop-10.0): restore/maximize ve RestoreBounds davranışı. F11 girişinde önceki durum/boyut kaydedilir.
- [WPF Grid.RowSpan](https://learn.microsoft.com/en-us/dotnet/api/system.windows.controls.grid.rowspan?view=windowsdesktop-10.0): video tam ekranda tüm satırlara yayılır; yalnızca WindowState değiştirmekle yetinilmez.
- [WPF Expander](https://learn.microsoft.com/en-us/dotnet/api/system.windows.controls.expander?view=windowsdesktop-10.0): kapalı ayar bölümüne sabit Height verilmez; içerikte sınırlı ScrollViewer kullanılır.

## Tamamlanan Windows ve Mac kontrolleri

[Windows CI 42359380637](https://github.com/osmanozbk/MacBridge/actions/runs/42359380637) 1d471f3 kaynağı için başarıyla tamamlandı. MSVC native DLL, WPF publish, 30/60 protokol sınırları, native giriş noktaları ve gerçek WPF/native child pencere boyutları geçti. Normal → F11 → Esc ve maximize → F11 → F11 dönüşleri doğru boyut/durumla doğrulandı. CI tam ekran client alanı 1024 × 768 idi; native video alanı aynı boyuttaydı.

CI’nın 960 × 640 pencere ve 1024 × 768 tam ekran WPF görüntüleri indirildi ve incelendi: pencere modunda ayarlar katlanmış, video baskın; tam ekranda bütün alan video arka planıdır. Bu görüntüler test fixture’ının WPF düzenini gösterir; GPU’dan gelen gerçek H.264 görüntüsü bu screenshot yönteminde yakalanmaz. Fiziksel Windows laptopta yeni tam ekran/60 FPS kabulü hâlâ kullanıcıyla yapılacak.

[Hazır 0.1.5 Windows paketi](https://github.com/osmanozbk/MacBridge/actions/runs/42359380637/artifacts/13568748474) native DLL dahil altı dosyadır. Yerel build/MacBridge.Receiver-0.1.5-win-x64.zip için PE x64, gerekli dosyalar ve ZIP bütünlüğü kontrol edildi. Native Windows kaynağı bu CI sonrasında değiştirilmedi.

Mac arayüzü light görünümde görsel/AX kontrolünden geçti: video ve yerel deney seçeneklerinde 60 seçiliydi. Yerel capture doğrulama CLI’si de 60 varsayılana alındı; açık --fps=30 uyumluluğu korundu ve seçenek testleri geçti. [Picker](https://developer.apple.com/documentation/swiftui/picker) ve [HIG segmented controls](https://developer.apple.com/design/human-interface-guidelines/segmented-controls) resmi Markdown/DocC okundu; seçim tipleri aynı Int tag ile bağlanır ve aktarım sırasında kilitlenir. Xcode 27.2/Swift 6.4.2/.NET 10.0.301 aynı kaldı; deployment target yükseltilmedi.

## İlk fiziksel Windows 60 FPS hedefli koşu — 7 Kasım 2026

Kullanıcı güncel görüntü alıcısını başlattığını bildirdi. Mac imzalı uygulama, kayıtlı kimliklerle 192.168.1.15 hedefine --stream-paired --seconds=10 --fps=60 kullanarak kendi sentetik sanal ekranını gönderdi. JSON: frameRate=60, encodedFrames=398, acknowledgedFrames=398, passed=true, restoredDisplay=true. stderr boştu.

398/10 yaklaşık 39,8 kare onayı/saniye eder; bu kısa koşu sabit 60 FPS hedefinin sağlandığını göstermez. Onay decoder girdisinin işlendiğini belirtir, fiziksel ekran sunum sayısı veya uçtan uca gecikme ölçümü değildir. Windows Gelen/Gösterilen sayıları ve yeni tam ekranın kullanıcı görsel kabulü ayrıca istenmiştir; bu satır yazılırken henüz bildirilmedi.

Tek kredinin çevrim süresi, encoder ve ağ/decoder süreleri ayrı ölçülmeden darboğazın kesin kaynağı seçilmedi. Bu sonuçtan enerji/pil kazancı veya sağlık/ergonomi sonucu çıkarılmaz. Testte yalnızca uygulamanın sentetik penceresi kullanıldı; bitişte sanal ekran temizlendi.

Kullanıcı daha sonra “oldu, gelen:398 gösterilen:398” yanıtıyla yeni tam ekranın görüntüyü doldurduğunu ve Windows sayaçlarının 398/398 olduğunu doğruladı. Böylece fiziksel laptopta tam ekran düzeltmesi ve bu kısa koşuda native sunum sayaçları kabul edildi. Gösterilen sayaç değeri uygulamanın başarılı Present çağrılarını ifade eder; optik ölçüm veya sabit 60 FPS kanıtı değildir. Yaklaşık 40 kare/s düzeyindeki nominal kısa koşu nedeniyle sabit 60 hedefi açık kalır.

0.1.6 aşama sayaçları, 508 onaylı kısa koşu ve ölçüm sınırları: [Video zamanlaması](video-timing.md).
