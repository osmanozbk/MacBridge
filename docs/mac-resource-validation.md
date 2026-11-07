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

## Tahsis analizi sınırı

Ayrı bir koşuda `xctrace` Allocations 10 saniyelik attach denendi. Araç “Failed to attach to target process” ile döndü (exit 2); tahsis sayısı veya sızıntı sonucu yoktur. Bu profiler koşusunun kare/CPU sayıları yukarıdaki tablolara katılmadı. Sonraki tahsis çalışması için ayrı yerel profil derlemesi/araç erişimi hazırlanmalı; dağıtılan uygulamanın imzası sırf profil için gevşetilmemeli.

## Karar / sonraki sıra

1. Statik içerikte mevcut olay temelli iş azaltımını koru; FPS sabitlemek için tekrar kare gönderme veya bekleme kuyruğu artırma.
2. Gerçek metin/kaydırma iş yükünde CPU/WindowServer ve physical footprint karşılaştırması al; sentetik animasyonun çizim maliyetini gönderici maliyetinden ayır. Kısa tekrarlar sonrası gerekirse standart uzun koşuya geç.
3. Ayrı profil derlemesinde Allocations/footprint ile tutulan yüzey ve tahsis kaynaklarını bul; kanıtlanmış sıcak noktaya küçük değişiklik yap, aynı içerikle önce/sonra karşılaştır.
4. Kontrollü pil/enerji oturumuyla sistem toplamını ölç. Bu tabloyu watt veya pil saati hesabına dönüştürme.
5. Kaynak bütçesi oturduktan sonra [kullanıcı dostu ilk bağlantı](easy-pairing.md) akışını uygula.

## Yeniden çalıştırma

```sh
open -n -W build/MacBridge.app --stdout /tmp/macbridge-static.jsonl --args --validate-capture --fps=60 --duration=25 --static-pattern
```

Hareketli kontrol için son bayrağı kaldır. Gerçek aktarımda `--stream-paired --host=WINDOWS_IP --fps=60 --seconds=25 --static-pattern` kullanılır; kayıtlı kimlik ve açık alıcı gerekir. Ham sayısal raporlar build altında yerel kalır; piksel kaydı alınmaz.

## Kaynak kararları — 7 Kasım 2026

[Apple animation(minimumInterval:paused:)](https://developer.apple.com/documentation/swiftui/timelineschedule/animation(minimuminterval:paused:)) duraklatıldığında takvim güncellemesi üretmez; macOS 12+ API’si mevcut hedefte derlendi. [Apple queueDepth](https://developer.apple.com/documentation/screencapturekit/scstreamconfiguration/queuedepth) minimum/varsayılan üç kareyi ve daha fazla karenin ek belleğini açıklar; üç korundu. Bu kaynaklar belirli bir CPU veya pil kazancı vaat etmez. Sürüm hedefi/yayın kanalı değiştirilmedi; kurulu SDK ile build doğrulandı.

## Doğrulama

Release build/imza geçti. CLI seçenek sınırları iki testte geçti. Gerçek imzalı Mac → donanım H.264 → yerel mTLS ayrıştırıcı sekiz senaryoda geçti: 30/60, statik içerik, gecikmeli/yanlış onay, tıkanma, kopma, yanlış hazır yanıtı. Hepsinde sanal ekran geri alındı. Statik yerel ağ testinde 8 saniyelik oturum 70/70 onayla tamamlandı; bu fake alıcı Windows decoder kabulü değildir. Windows kaynak kodu/protokol değişmedi; mevcut Windows 0.1.6 ile gerçek aktarım kullanıldı.
