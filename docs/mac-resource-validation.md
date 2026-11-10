# Mac kaynak tüketimi — kısa hareketli/statik kontrol

7 Kasım 2026. Kullanıcı tercihi: şimdilik 50–60 FPS yeterli; sabit 60 uğruna ek kaynak kullanımı öncelikli değil. Mac CPU, RAM ve enerji maliyeti ana hedeftir. Bu kayıt pil/enerji veya uzun süreli ürün kabulü değildir.

## Uygulanan küçük değişiklik

Yerel yakalama ve video CLI deneylerine `--static-pattern` eklendi. Aynı tanılama penceresinde TimelineView animasyon takvimi durdurulur ve çubuk sabit konuma alınır; hareketli deney varsayılandır. JSON raporu `staticPattern` değerini içerir. Böylece statik/hareketli karşılaştırma elle pencere düzenlemeye bağlı kalmaz. Üretim akışı zaten complete olmayan yakalama bildirimlerini kodlamaz; aşağıdaki fark yeni bir üretim optimizasyonunun önce/sonra kazancı değildir.

Donanım zorunlu encoder, NV12 SDR, 1080p, queueDepth 3, en fazla iki encoder girdisi ve ağda tek kredi korunur. Sabit 60 için kuyruk büyütülmedi. Günlük kullanımda ayrıntılı Mac ağ zamanlaması kapalı kalır.

## Yöntem ve sınırlar

M4 Air / 16 GiB / macOS 27.2; Xcode 27.2 (27B52), Swift 6.4.2, macOS 14 hedefi değişmedi. İmzalı Release, 60 hedefli 25 saniyelik koşular. Mac AC gücünde, Low Power Mode kapalı. Hareketli koşu önce, sabit koşu sonra, her biri yeni süreçte. Başlangıçtan yaklaşık 5 saniye sonra 15,3 saniye boyunca saniyede bir `ps` CPU zamanı/RSS örneği alındı. Aktif ölçümlerde debugger/profiler bağlı değildi. Mevcut kontrol uygulaması açık kaldı; yeni deney süreci ayrı örneklendi.

%100 CPU bir çekirdektir. RSS physical footprint veya GPU/IOSurface toplamı değildir. WindowServer sistem genelinde paylaşıldığından ona ait değerler yalnızca bu uygulamaya mal edilemez. Parlaklık, kullanıcı/arka plan işleri sabitlenmedi; tek tekrar ve kısa ısınma. GPU/medya yardımcı süreçleri ve güç watt değeri ölçülmedi. Bu kısa koşullarla pil ömrü, sızıntısızlık veya kararlı FPS garantisi verilmez.

## Ağsız kontrol

| Ölçüm | Hareketli | Sabit |
| --- | ---: | ---: |
| MacBridge CPU (% tek çekirdek) | 17.44 | 2.42 |
| MacBridge örneklenen RSS tepe (MiB) | 105.19 | 110.25 |
| Paylaşılan WindowServer CPU | 36.65 | 17.27 |
| 25 sn kodlanan kare | 1410.00 | 79.00 |
| Kodlanmış veri (bayt) | 787521.00 | 194763.00 |

İki koşu da tamamlandı; hata/atlanan kodlama yok, encoder kapanışında işlemde kare sıfır, termal durum nominal, sanal ekran geri alındı. Statik kaynakta kodlama ve uygulama CPU işi azalıyor. RSS statikte daha düşük çıkmadı; RAM tasarrufu iddiası çıkarılmaz. Statik ekranın ilk açılış/görünüm değişiklikleri toplam kare sayısına dahil.

## Gerçek Windows aktarımı

Aynı 60 hedefli 25 saniyelik hareketli desende kayıtlı Windows laptopa mTLS aktarımı geçti. MacBridge CPU %19.93, örneklenen RSS tepe 112.95 MiB; paylaşılan WindowServer CPU %28.52. Kodlanan/onaylanan 1043/1043; 25.183 saniyelik aktif aralıkta 41.42 onay/sn. Bu daha uzun kısa koşu önceki 54 FPS sonucunu her koşulda garanti etmediğimizi gösterir; kaynakta 1047 tam kare vardı. FPS iyileştirmek için ilave kuyruk eklenmedi. Sanal ekran geri alındı; Windows fiziksel gösterim sayısı bu koşu için ayrıca okunmadı.

Hemen ardından gelen statik koşu Windows dinleme süresi dolunca yarıda kaldı; kullanıcı süre dolmasını doğruladı. O koşu CPU/RAM ve tamamlanma kabulüne alınmadı. Alıcı yeniden açıldıktan sonra statik 25 saniye ölçümü tamamlandı: 68/68 kodlanan/onaylanan, MacBridge CPU %1.84, örneklenen RSS tepe 112.61 MiB; paylaşılan WindowServer CPU %22.10. Sanal ekran geri alındı; encoder işlemde kare sıfır ve hatalı kare sıfır. Son tam yakalama ilk kareden yaklaşık 2.37 saniye sonraydı; kaynak durgunlaşınca kalan sürede yeni kare kodlanmadı/gönderilmedi. Ağdan yeniden gönderim veya yapay 60 FPS üretimi gerekmedi. Statik kaynak için JSON `activeSeconds` değeri son onayda biter; bunu tüm 25 saniyelik oturumun FPS’i diye yorumlamayız. Kullanıcı 25 saniye boyunca sabit görüntünün korunduğunu ve Gelen 68 / Gösterilen 68 olduğunu doğruladı. Böylece bu kısa koşuda gereksiz tekrar kare göndermeden son görüntünün korunması gerçek Windows üzerinde kabul edildi.

## Tahsis analizi — ayrı yerel profil kopyasıyla tamamlandı

İlk normal Release attach denemesi erişim hatasıyla bitmişti. 7 Kasım devamında normal pakete dokunmadan aynı imzalayıcı/kimlikle ayrı `MacBridge-Profile.app` üretildi; yalnızca bu kopyaya `get-task-allow` eklendi. 30 saniyelik yerel hareketli desen koşusuna 10 saniyelik Allocations attach geçti (kayıt 10.776 sn). Koşu 1528 kodlanan, 0 atlanan, kapanışta 0 işlemde kare, nominal termal durum ve ekran geri alımıyla tamamlandı. Profiler etkisindeki FPS/CPU, normal kaynak tablolarına katılmaz.

Instruments Statistics: heap + anonymous VM toplam tahsis hacmi 51.35 MiB, bunun heap kısmı 37.51 MiB. Bunlar süre boyunca kümülatif tahsislerdir; anlık RAM/footprint değildir. Attach öncesi nesnelerin serbest bırakılması nedeniyle net persistent sütunu negatif çıkabilir; sızıntısızlık kanıtı değildir. Call Trees görünümünde ana thread kökü 26.27 MB / %68.8, CoreAnimation transaction flush zinciri 21.38 MB; desenin render zinciri belirgin. `CaptureOutput` içeren zincir 1.05 MB / %2.7 (9264 tahsis), bunun encoder çağrısı altı yaklaşık 610 KB. Yüzdeler bu çağrı ağacı görünümüne aittir; VM toplamının yüzdesi değildir. VideoToolbox/CoreVideo iç tahsisleri de bu zincire dahildir. Kısa sentetik kayıtta metadata erişimini unsafe CF koduna çevirmeyi haklı çıkaran kanıt görülmedi; medya hattı değiştirilmedi.

### Desen olmadan gerçek uygulama içeriği

`--validate-capture --desktop-content` yalnızca bize ait sanal ekranı yakalar, test penceresi/Canvas açmaz. Fiziksel ekranı hedeflemez, piksel kaydı veya ağ gönderimi yapmaz. `--static-pattern` ile birlikte verilirse açık hata üretir; varsayılan desen davranışı korunur. JSON `desktopContent` alanı içerik seçimini belirtir. Üretim UI/encoder/kuyruk mantığı değişmedi.

İmzalı normal Release ile 120 ve 90 saniyelik iki yerel koşu geçti. Kişisel veri içermeyen 200 satırlık test belgesi TextEdit’te açıldı; Window > Move to MacBridge seçildi, hedefin Built-in Retina Display olarak değişmesiyle konum doğrulandı. 90 saniyelik ikinci koşuda belgeye dokunmadan ve birkaç sayfalık yukarı/aşağı kaydırmalar yapılarak ayrı 15 saniyelik pencereler örneklendi. Debugger/profiler veya derleyici çalışmıyordu; CUA gözlem/etkileşim aracı açıktı. İlk koşunun örneklemesi süreç kapanışına denk geldi (1 sn); kaynak sonucu olarak dışlandı.

| İkinci koşu örneği | Belgeye dokunulmadı | Kısa kaydırma dizisi |
| --- | ---: | ---: |
| Örnek süresi (sn) | 15.010 | 15.007 |
| MacBridge CPU (% tek çekirdek) | 8.661 | 8.529 |
| RSS başlangıç / tepe / son (MiB) | 108.83 / 108.84 / 102.22 | 97.91 / 97.92 / 97.67 |

İki pencere arasında macOS `footprint --pid … --noCategories` tek örneği: physical footprint 41,944,048 bayt ≈ 40.00 MiB; aracın yuvarlanmış süreç ömrü tepe bildirimi 41 MB. Bu anlık değer RSS ile aynı ölçü değildir; sistem toplamını, diğer uygulamaları veya tüm GPU/medya yardımcı süreçlerini temsil etmez. Önceki RSS tablolarıyla RAM kazancı diye karşılaştırılmaz.

90 saniye toplamında 4104 complete / 4103 kodlanan, 1 atlanan; en fazla 2 işlemde kare, kapanışta 0, invalid 0, nominal termal durum, ekranlar geri alındı. Belgeye dokunulmazken de kaynak kare üretimi sürdü: tüm sanal masaüstünün değişmediği doğrulanmadığından bu pencere “statik ekran” kabulü değildir. Sürekli kaydırma/50–60 FPS testi de değildir; kısa etkileşim patlamaları ve duraklar içerir. Desenli ölçümle iş yükü eşit olmadığından %8.5 ile önceki %17–20 arasında optimizasyon kazancı hesabı yapılmaz. TextEdit test belgesi sonunda kapatıldı. Bu koşuda Windows/WindowServer/GPU veya pil/enerji ölçülmedi.

### Yeniden üretilebilir profil hazırlığı

```sh
sh scripts/build-macos.sh
python3 scripts/prepare-macos-profile.py
# Ayrı kopyayı süreli CLI deneyiyle aç; onun PID'sine bağlan:
xcrun xctrace record --template Allocations --attach PID --time-limit 10s --output build/allocations.trace
# Desensiz yerel içerik kontrolü (profil bağlamadan normal Release):
open -n -W build/MacBridge.app --stdout /tmp/macbridge-desktop.jsonl --args --validate-capture --fps=60 --duration=120 --desktop-content
```

Profil aracı normal paketin mevcut Apple Development imzalayıcısını kullanır, imzasının değişmediğini ve kopyanın nested imzasını doğrular; varsayılan build’e debug yetkisi eklemez. Normal paket ad-hoc ise açık hata verir. Profil bitince yalnızca üretilen `build/MacBridge-Profile.app` kopyasını kaldır. Bu çalışma sonunda kaldırıldı. Ham `.trace`, export XML/JSON ve test belgesi ignored build altında yerel kaldı; depoya yüklenmedi. xctrace TOC süreç ortamı gibi bilgiler içerebilir; olduğu gibi paylaşılmaz.

Apple [memory-use inceleme rehberi](https://developer.apple.com/documentation/xcode/gathering-information-about-memory-use) ve [notarization/imza rehberi](https://developer.apple.com/documentation/security/resolving-common-notarization-issues) 7 Kasım 2026 UTC tam metinleriyle okundu. İlk kaynak tahsis boyutu/sayısı/yaşam süresini ayırmayı destekler; ikinci kaynak `get-task-allow` yetkisinin debug için olduğunu ve dağıtılan pakette bulunmaması gerektiğini açıklar. Karar: yerel profil kopyası, normal pakette yetki yok, library validation/SIP ayarı değişikliği yok. Xcode 27.2 / Swift 6.4.2 / macOS 14 hedefi değişmedi; yeni runtime API veya SDK geçişi yapılmadı.

## Karar / sonraki sıra

1. Statik içerikte mevcut olay temelli iş azaltımını koru; FPS sabitlemek için tekrar kare gönderme veya bekleme kuyruğu artırma.
2. Gerçek metin/kaydırma iş yükünde CPU/WindowServer ve physical footprint karşılaştırması al; sentetik animasyonun çizim maliyetini gönderici maliyetinden ayır. Kısa tekrarlar sonrası gerekirse standart uzun koşuya geç.
3. İlk ayrı Allocations ve tek footprint kontrolü tamamlandı. Sonraki karşılaştırmada aynı gerçek içerik, tam ekran kaynak ve tekrarlarla tutulan yüzey/trend ayrımını yap; yalnızca kanıtlanmış sıcak noktaya değişiklik uygula.
4. Kontrollü pil/enerji oturumuyla sistem toplamını ölç. Bu tabloyu watt veya pil saati hesabına dönüştürme.
5. [Kullanıcı dostu ilk bağlantı](easy-pairing.md) ve kod istemeden yeniden bağlantı kullanıcı tarafından doğrulandı; yeniden açılış/unutma kabulünü ayrıca tamamla.

## Yeniden çalıştırma

```sh
open -n -W build/MacBridge.app --stdout /tmp/macbridge-static.jsonl --args --validate-capture --fps=60 --duration=25 --static-pattern
```

Hareketli kontrol için son bayrağı kaldır. Gerçek aktarımda `--stream-paired --host=WINDOWS_IP --fps=60 --seconds=25 --static-pattern` kullanılır; kayıtlı kimlik ve açık alıcı gerekir. Ham sayısal raporlar build altında yerel kalır; piksel kaydı alınmaz.

## Kaynak kararları — 7 Kasım 2026

[Apple animation(minimumInterval:paused:)](https://developer.apple.com/documentation/swiftui/timelineschedule/animation(minimuminterval:paused:)) duraklatıldığında takvim güncellemesi üretmez; macOS 12+ API’si mevcut hedefte derlendi. [Apple queueDepth](https://developer.apple.com/documentation/screencapturekit/scstreamconfiguration/queuedepth) minimum/varsayılan üç kareyi ve daha fazla karenin ek belleğini açıklar; üç korundu. Bu kaynaklar belirli bir CPU veya pil kazancı vaat etmez. Sürüm hedefi/yayın kanalı değiştirilmedi; kurulu SDK ile build doğrulandı.

## Doğrulama

Release build/imza geçti. CLI seçenek sınırları iki testte geçti. Gerçek imzalı Mac → donanım H.264 → yerel mTLS ayrıştırıcı sekiz senaryoda geçti: 30/60, statik içerik, gecikmeli/yanlış onay, tıkanma, kopma, yanlış hazır yanıtı. Hepsinde sanal ekran geri alındı. Statik yerel ağ testinde 8 saniyelik oturum 70/70 onayla tamamlandı; bu fake alıcı Windows decoder kabulü değildir. Windows kaynak kodu/protokol değişmedi; mevcut Windows 0.1.6 ile gerçek aktarım kullanıldı.

7 Kasım devam doğrulaması: yeni masaüstü seçeneğinin iki parametre testi, imzalı Release build, ayrı profil hazırlama/imza kontrolü, gerçek 120/90 saniyelik desensiz yakalama ve varsayılan desenin kısa kontrolü. Bu değişiklik video taşıma veya Windows koduna dokunmadığından Windows decoder kabulü tekrarlanmadı.

10 Kasım 2026 son kontrol: yarım kalan varsayılan desen koşusunun sonucu okundu (5 sn, 223 kodlanan / 1 atlanan, invalid 0, işlemde son 0, ekranlar geri alındı). Parametre testleri tekrar geçti. Profil aracı son haliyle çalıştırıldı; normal pakette get-task-allow=false, yalnızca kopyada true ve iki paketin nested imza doğrulaması geçti. Üretilen profil kopyası kaldırıldı. Yeni performans/enerji ölçümü yapılmadı; yukarıdaki sayılar 7 Kasım koşularına aittir.


## 10 Kasım devamı: 56 FPS gerçek aktarımda kaynak kontrolü

Önceki %4.15 aktarım örneği 190/30 karede kaldığı için hedef akıcılığın kaynak bütçesini temsil etmiyordu. Ayrıntılı zamanlamada 1683/1683 ve 55.93 FPS görüldükten sonra, aynı metin iş yüküyle kaynaklar yeniden örneklendi. Kaynak `13ac46d` üzerine yalnızca CLI başlangıç/PID işareti; encoder, bitrate, kuyruk ve Windows çalışma zamanı değişmedi.

### Otomatik ölçüm sınırı

Yeni [dış örnekleyici](../scripts/measure-paired-stream.py) mevcut `measure-process.py` fonksiyonunu kullanır. CLI `desktop-ready` satırında kendi PID’sini, yakalama başladığında bir kez `video-active` satırını verir. Normal GUI’ye sürekli ölçüm eklenmedi. Hazırlık 60 saniye; bu sürenin 35–55. saniyelerinde yalnızca ekran açıkken başlangıç örneği, gerçek `video-active` işaretinden 3 saniye sonra 20 saniyelik aktarım örneği alınır. Footprint okumaları CPU pencereleri dışında yapılır. İşaret okuması 100 ms aralıklıdır ve yalnızca geliştirme aracı çalışırken vardır.

Araç süreç başlangıç kimliğini kontrol eder; başlangıç penceresinin bağlantı hazırlığına, aktif pencerenin 30 saniyelik deney kapanışına taşmadığını doğrular. Başarılı aktarım, ekranın kaldırılması, invalid/işlemde son kare sıfır ve kodlanan/onaylanan eşitliği de gerekir. `validResourceWindow` ile `target50To60Met` ayrı alanlardır: düşük FPS koşusu doğru örneklense bile hedef FPS kabulü verilmez. Bu gerçek koşuda ikisi de true. Tek `video-active` işareti ve desktop-ready ile aynı PID ayrıca doğrulandı.

### Ortam

M4 Air / 16 GiB / macOS 27.2 (26B123), Xcode 27.2 / Swift 6.4.2, macOS 14 hedefi. İmzalı Release, ayrıntılı CLI zamanlamaları açık; üretim GUI’de bu zamanlamalar hâlâ kapalı. Açık kontrol uygulamasından ayrı yeni CLI süreci ölçüldü; bu tablo diğer MacBridge örneklerinin toplam belleği değildir. Başlangıç ve son kontrolde AC bağlı, pil %80 ve şarj olmuyor; Low Power Mode kapalı. Parlaklık, arka plan/kullanıcı işleri sabitlenmedi. Debugger, Instruments ve derleyici ölçüm sırasında çalışmadı.

Aynı [120 satırlık yerel Safari test belgesi](../scripts/fixtures/text-scroll.html), ayrı pencere, Window > Move to MacBridge + Fill, 1920 × 1080. 20 saniyelik duruş/kaydırma döngüsü; önceki tanılama ile aynı belge. Test penceresi başlangıç örneğinden önce yerleştirildi ve gözle kontrol edildi; örnekler sırasında agent UI eylemi yapmadı. Kaynak çizimi Safari/WebKit’tedir; bu süreçlerin CPU’su ayrıca ölçülmedi. Başlangıç ve aktarım aynı PID’de sıralıdır; yeni süreçlerle üç tekrarlı/dengelenmiş standart kabul değildir.

### Sonuç

| Ölçüm | Yalnızca sanal ekran | Gerçek Windows aktarımı |
| --- | ---: | ---: |
| Kaynak örnek süresi | 20.008 sn | 20.009 sn |
| MacBridge CPU (% tek çekirdek) | 0.000 | 14.543 |
| RSS başlangıç / örneklenen tepe / son | 84.92 / 84.92 / 84.88 MiB | 102.19 / 105.55 / 102.81 MiB |
| Physical footprint başlangıç / son | 28.66 / 28.61 MiB | 39.39 / 37.34 MiB |
| Paylaşılan WindowServer CPU (% tek çekirdek) | 44.281 | 45.071 |

Aktif penceredeki 1 saniyelik CPU aralıkları yaklaşık %12–17 tek çekirdek aralığındaydı. `%100` tek çekirdektir; tablo tüm işlemcinin yüzdesi veya watt değildir. Başlangıçtaki %0 ps CPU zamanı çözünürlüğündedir. Footprint yalnızca iki anlık örnektir; tepe, RSS veya sistem toplamı GPU/medya yüzeyi belleği değildir. Ayrıntılı CLI saat/sayaç maliyeti bu örneğe dahildir; normal GUI ile birebir CPU eşitliği iddiası yoktur. WindowServer sistem genelinde paylaşılır; 44.28 → 45.07 farkı tek kısa koşudan yalnızca MacBridge’e nedensel olarak mal edilmez. Önceki farklı içerik/iş miktarındaki %17–20 veya %4.15 ile tasarruf yüzdesi hesaplanmaz.

FPS ve kare sayıları, bu kaynak penceresini içeren **30 saniyelik tüm aktarım oturumuna** aittir: 1693 kodlanan / 1693 Windows decoder girdisi onayı; aktif 30.118 sn, 56.212 onay/sn. Yalnızca 20 saniyelik pencerenin ayrı kare sayısı ölçülmedi. Tam kaynak 1706 / 30.101 sn, kodlanan H.264 12,731,334 bayt. Encoder ortalama yaklaşık 8.64 ms, ACK çevrimi 8.04 ms; bu optik gecikme değildir. En fazla 1 işlemde encoder karesi, kapanışta 0, invalid 0; `passed=true`, `restoredDisplay=true`, stderr boş. Ham kare kredisi reddi 980, güncel ham kare tekrar gönderimi 967, ham kare değiştirmesi 13; bunlar gönderilmiş H.264 kare kaybıyla eş anlamlı değildir. Alıcı bu koşuda 1693 kareyi onayladı; Windows ekranındaki fiziksel gösterim sayısı ayrıca kullanıcıdan okunmadı. Önceki 1683/1683 kullanıcı doğrulaması bu koşunun sayacı diye kullanılmaz.

Sanal ekran temizlendi; test Safari penceresi kapatıldı, diğer kullanıcı sekmeleri korundu. Bu kısa örnekte 50–60 hedefli gerçek aktarımın Mac maliyeti artık ölçülmüş oldu. Pil/watt, uzun kullanımda bellek trendi, yardımcı süreçler ve toplam sistem maliyeti açık kalır; sonraki ana iş kontrollü enerji karşılaştırmasıdır.

### Yeniden çalıştırma ve doğrulama

Windows’ta kayıtlı görüntü alıcısını aç; süreyi yenile. Depo kökünden:

```sh
open -a Safari scripts/fixtures/text-scroll.html
python3 scripts/measure-paired-stream.py --host=WINDOWS_IP --prepare-seconds=60
```

Yalnızca test sekmesini ayrı pencereye al, hazırlığın ilk 35 saniyesinde kendi sanal ekrana taşı ve Fill kullan. Ölçüm bitene kadar içerik/yerleşim sabit kalsın. Araç ignored build altında yeni klasör açar; `result.json` iki kaynak penceresiyle gerçek video sonucunu birlikte saklar. Bu koşunun ham kayıtları `build/paired-resources-rxnpoxn5/` altında yerel kaldı.

Release build/imza, dış aracın Python sözdizimi ve gerçek kayıtlı Windows koşusu doğrulandı. Üç JSON olayının sırası/PID eşliği, kaynak süreleri, hedef FPS, boş stderr, kaynak temizliği ve kapanış sınırları kontrol edildi. Bu değişiklik yalnızca süreli geliştirici CLI işareti ve dış araç olduğundan sekiz medya/protokol senaryosu yeniden çalıştırılmadı; önceki tanılama kaydındaki sonuçlar tarihleriyle korunur.

[Apple processIdentifier](https://developer.apple.com/documentation/foundation/processinfo/processidentifier) tam Markdown/DocC metni 10 Kasım 2026 UTC okundu: mevcut sürecin PID’sini verir (macOS 10.0+). Karar: pgrep sonucundan rastgele MacBridge süreci seçmek yerine kendi CLI PID işareti; örnekleme boyunca süreç başlangıç kimliğini de kontrol et. SDK/dağıtım hedefi ve erişim/güven ayarları değiştirilmedi.
