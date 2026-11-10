# Enerji karşılaştırması — 10 Kasım 2026

Durum: kısa tahmini güç ön kontrolü tamamlandı; bu koşuda MacBridge’in izole ek enerji maliyeti ayrıştırılamadı. Önceki CPU/RSS sonuçları watt veya pil saati değildir.

## Kapsam ve araç seçimi

Mac AC bağlı, pil %80, şarj olmuyor; Low Power Mode kapalı. Aynı güç bağlantısı, parlaklık ve test içeriği korunacak. Kayıtlı Windows alıcısına 60 üst sınırlı gerçek aktarım, mevcut 30 saniyelik deney sınırı içinde kalacak. Uzun enerji kabulü için [standart yöntem](performance.md) hâlâ açıktır.

Kurulu Apple `powermetrics --help` ve yerel man sayfası okundu: CPU/GPU/ANE değerleri tahmindir; aynı cihazdaki optimizasyon karşılaştırmasında kullanılabilir, farklı cihazları karşılaştırma veya kesin güç ölçeri yerine geçmez. CPU + GPU + ANE toplamı tüm Mac, ekran, Wi-Fi, DRAM veya medya motorlarının eksiksiz elektrik tüketimi diye sunulmayacak. Prizdeki pil akımı tüm cihaz gücü olarak yorumlanmayacak.

[Apple Power Profiler rehberi](https://developer.apple.com/documentation/xcode/measuring-your-app-s-power-use-with-power-profiler) tam Markdown/DocC metni 10 Kasım 2026 UTC okundu. Rehber kullanılabilirliği iPhone/iPad olarak tanımlar; bunu Mac için doğrulanmış toplam sistem watt aracı gibi kullanmıyoruz. Mac için bu koşuda kurulu powermetrics kapsamı tercih edildi. Yeni runtime bağımlılığı, servis, telemetri veya sistem ayarı eklenmedi.

## İzin ve hazırlık

Parola istemeyen bir saniyelik `sudo -n powermetrics` denemesi `a password is required` ile başlamadı; güç örneği elde edilmedi. Bu, otomatik onay reddi değil macOS yönetici doğrulaması gereksinimidir. Kullanıcıya yalnızca Apple sistem ikilisini çalıştıran, 240 örnek / yaklaşık dört dakika ile sınırlı komut verildi. Parola yalnızca kullanıcının Terminal’ine girilecek; sohbet veya kodda saklanmayacak. Komut görev/process örnekleyicisi açmadan CPU/GPU/ANE, pil ve termal bilgileri yerel ignored build klasörüne yazar.

Dış kaynak örnekleyicisine UTC başlangıç/son sınırları ve monotonic faz sınırları eklenmiştir. Böylece güç örnekleri hazırlık, bağlantı ve kapanışla karıştırılmadan gerçek 20 saniyelik başlangıç/aktarım pencerelerine eşlenebilir. Yalnızca pencere içinde bütünüyle kalan güç örnekleri kabul edilecek; birim veya zaman bilgisi çözümlenemezse watt sonucu üretilmeyecek.

Plan: aynı yerel Safari metin/kaydırma belgesini kendi sanal ekranda tut, başlangıçta yalnızca ekranı, ardından 50–60 aralığında doğrulanan aktarımı karşılaştır. Güç toplama her iki fazda da açık kalmalı. Bu tek kısa sıralı koşu üç tekrarlı/10 dakikalık standart kabul veya 30–60 dakikalık pil testi değildir. Aşağıdaki sonuç bu kısa ön kontrole aittir; standart enerji/pil kabulü açık kalır.


## Gerçek kayıt ve koşu kabulü

Kullanıcı Terminal’de tam komutu yönetici doğrulamasıyla çalıştırdı ve Windows alıcısını yenilediğini bildirdi. Çıktı tazeliği kontrol edildi. Toplam 240 örnek toplandı; ilk başlık 15:53:46, son başlık 15:57:49 (+03:00). Süreli toplayıcı tamamlandı. İlk gerçek aktarım yaklaşık 24 saniyede `Windows kareyi zamanında onaylamadı` hatasıyla durdu (1221 kodlanan / 1220 onay); `validResourceWindow=false` oldu. Bu koşunun güç veya CPU değeri karşılaştırma sonucu sayılmadı.

İkinci koşu aynı güç kaydı altında ve aynı protokol/bitrate/kredi sınırlarıyla tamamlandı. Hazırlık 45 sn; test penceresi örnekleme başlamadan önce aynı sanal ekrana taşınıp Fill ile doğrulandı. Kaynak imzalı Release `243fede`, dış örnekleyicide UTC/monotonic sınır kaydı eklemesi. Aktarım 30 sn / 60 FPS üst sınırı; 1598 kodlanan / 1598 Windows onayı, 52.929 onay/sn. `passed`, `restoredDisplay`, `validResourceWindow`, `target50To60Met` true; invalid 0, encoder kapanışında işlemde 0. Ağ/encoder/Windows çalışma zamanı değiştirilmedi.

İkinci koşunun CPU kaynak pencereleri (yerel saat): yalnızca ekran 15:56:37.100–15:56:57.117, aktarım 15:57:05.738–15:57:25.762. MacBridge CPU sırasıyla %0.40 / %15.04 tek çekirdek; paylaşılan WindowServer %45.52 / %42.82. Aktif RSS tepe 108.94 MiB. Bunlar güç toplayıcısı açıkken alınmıştır; önceki toplayıcısız CPU örneklerine karşı optimizasyon kazancı sayılmaz. Diğer uygulamalar/WebKit ve medya yardımcı süreçleri süreç bazında ayrılmadı. Parlaklığı ve şarj bağlantısını değiştirmemesi kullanıcıdan istendi. Başlangıç/son AC, %80, şarj olmuyor; Low Power Mode başlangıçta kapalı. Sayısal backlight alanı bu çıktıda yoktu; parlaklığın ölçümle sabit olduğu iddia edilmez.

## Güç örneklerini seçme

[Yerel analiz aracı](../scripts/summarize-power.py) gerçek çıktı formatındaki açık `mW`/`W` birimini okuyup watt’a dönüştürür. Tarihteki +0300 ile UTC kaynak pencerelerini eşler. Powermetrics başlıkları tam saniye çözünürlüğünde olduğundan iki sınırda birer saniyelik güven payı bırakılır; örneğin tüm ölçüm aralığının pencere içinde kalması gerekir. Bu yüzden her 20 saniyelik kaynak penceresinden 17 güç örneği kaldı: başlangıçta 17.301 sn, aktarımda 17.272 sn. Kenar kırpması sonrası tam 20 saniyelik animasyon döngüsü korunmuş değildir; iki parçanın duruş/hareket oranı tam eşit sayılmaz.

CPU/GPU/ANE ortak özeti ve raporlanan Combined Power alanı kullanılır. Ayrı GPU sampler aynı blokta GPU’yu küçük yuvarlama farkıyla tekrar edebilir; ikinci GPU değeri yeniden eklenmez veya ortak özetin yerine geçirilmez. Her fazın ortalaması gerçek örnek süreleriyle ağırlıklandırılır. Birim/zaman/alan eksikse, yeterli pencere kapsaması yoksa, video kabulü veya hedef FPS başarısızsa araç sonuç üretmez. İlk başarısız koşu bu kuraldan geçirilmez.

| Tahmini güç, sistemde raporlanan raylar | Yalnızca sanal ekran | Gerçek aktarım |
| --- | ---: | ---: |
| CPU ortalaması | 1.710 W | 1.245 W |
| GPU ortalaması | 0.379 W | 0.547 W |
| ANE ortalaması | 0.000 W | 0.000 W |
| Raporlanan CPU + GPU + ANE ortalaması | 2.089 W | 1.792 W |
| Raporlanan toplam min–maks | 1.083–6.346 W | 1.294–2.507 W |

İki fazın seçilen tüm örneklerinde termal durum Nominal ve pil yüzdesi 80. ANE’de 0 raporlanması tüm medya motorlarının güç tüketiminin 0 olduğu anlamına gelmez. Bu tablo yalnızca raporlanan tahmini rayları içerir; tüm Mac tüketimi, doğrudan MacBridge gücü veya priz/pil ölçeri değildir.

## Yorum ve açık kalan iş

Ham ortalama farkı aktarım − başlangıç = −0.297 W; GPU farkı +0.167 W, CPU farkı −0.464 W. **Bundan MacBridge’in enerji tasarrufu yaptığı, sıfır ek maliyetli olduğu veya ek maliyetinin 0.297 W olduğu çıkarılamaz.** Başlangıçta 6.346 W’a ulaşan örnek vardı; tek kısa, sıralı koşuda değişen arka plan yükü, kaynak içerik evresi, ısınma ve güç tahmin belirsizliği izole edilmedi. Bir açıklama doğrulanmadığı için yüksek örnek sonradan çıkarılmadı. Sonucun yönüne göre pencere veya filtre değiştirilmedi.

Bu ön kontrol, enerji kaydı/UTC eşleme hattını doğruladı; güvenilir sayısal ek güç bütçesi veya pil süresi kabulü vermedi. Sonraki enerji işi, sakin/eş arka plan koşulları ve tam içerik döngüleriyle daha uzun, A/B/A/B veya dengelenmiş tekrardır. Mevcut 30 saniyelik video sınırı standart 10 dakikalık kesintisiz enerji kabulüne izin vermiyor; sırf bu kısa ön ölçüm için sınır/güvenlik/kuyruk gevşetilmedi. Gerçek pil karşılaştırması ayrıca şarjdan çıkarılmış eş koşullu oturum gerektirir.

## Doğrulama / yerel çıktılar

İki Python testi geçti: mW dönüşümü, UTC/+0300 ve pencere kenarı dışlama, tekrarlı GPU alanının çift sayılmaması; bilinmeyen birim ve başarısız/hedef dışı kaynak koşusunun reddi. Güncellenen dış örnekleyici gerçek iki koşuda çalıştı: ilkini reddetti, ikinciyi kabul etti. UTC ve monotonic sınırlar JSON’da saklandı. Test Safari penceresi kapatıldı ve diğer kullanıcı sekmeleri korundu; sanal ekran kaldırıldı.

Ham güç dosyası ignored `build/energy-check-2026-11-10/power.txt`, türetilen sayısal kayıt `summary.json`; başarısız kaynak kaydı `build/paired-resources-i296wo0b/`, kabul edilen kaynak kaydı `build/paired-resources-u_0tgoxm/`. Ham sistem dosyaları veya parolalar depoya eklenmedi.

```sh
python3 scripts/summarize-power.py --power-log build/energy-check-2026-11-10/power.txt --resource-result build/paired-resources-u_0tgoxm/result.json
python3 -m unittest discover -s tests -p test_power_summary.py
```
