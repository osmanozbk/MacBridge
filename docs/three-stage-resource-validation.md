# Aynı içerikle üç aşamalı Mac kaynak karşılaştırması

10 Kasım 2026. Ölçülen uygulama: `2120b18` imzalı normal Release. Bu işte gönderici/Windows çalışma zamanı değiştirilmedi; ölçüm, test belgesi ve sonuç kaydı hazırlandı. Amaç, yalnızca sanal ekran / yakalama-kodlama / gerçek Windows aktarımı aşamalarını ayırmaktır. Bunlar kısa ön ölçümlerdir; kontrollü enerji veya uzun süreli ürün kabulü değildir.

## Yöntem

Apple M4 Air, 16 GiB, macOS 27.2 (26B123), Xcode 27.2 / Swift 6.4.2, macOS 14 hedefi. Başlangıç ve son kontrolde AC bağlı, pil %80, şarj olmuyor; Low Power Mode kapalı. Parlaklık ve kullanıcı/arka plan işleri sabitlenmedi. Aynı MacBridge süreci kullanıldı. Sıra ekran → kodlama → aktarım; yeni süreçlerle dengelenmiş üç tekrar yapılmadı. Isınma ve framework/allocator önbellekleri bellek farkını etkileyebilir.

Kaynak, [yerel test belgesi](../scripts/fixtures/text-scroll.html): Safari’nin ayrı, yalnızca bu belgeyi içeren penceresinde 120 satır Türkçe metin. CSS ile 20 saniyede toplam 10 saniye duruş, 10 saniye ileri/geri kaydırma. Ağ isteği, kullanıcı verisi veya JS timer yok. Test penceresi 1920 × 1080 MacBridge ekranına taşındı ve Window > Fill ile dolduruldu; konum menüden ve görüntüden doğrulandı. Üç aşamada aynı belge ve boyut kullanıldı. Bu sentetik, tekrarlanabilir metin iş yüküdür; elle TextEdit kullanımının veya sürekli video hareketinin eşdeğeri değildir. Çizim MacBridge dışında Safari/WebKit’te gerçekleşir.

Her geçerli kaynak penceresi yaklaşık 20 saniye / bir tam içerik döngüsü, 1 Hz süreç CPU zamanı/RSS örneklemesi. `%100 CPU` tek çekirdektir. `footprint --pid … --noCategories` başlangıç/son örnekleri CPU penceresinin dışında alındı; bu iki değer footprint tepesi değildir. Debugger, Instruments ve derleyici bağlı/çalışır değildi. CUA gözlem aracı açıktı; geçerli CPU pencereleri sırasında agent UI eylemi yapmadı. Safari/WebKit ve GPU/medya yardımcı süreçleri ayrıca örneklenmedi. WindowServer paylaşılan sistem sürecidir; yükünün tamamı MacBridge’e ait sayılamaz.

İlk yerel kodlama örneğinin son 8 saniyesi deney kapanışına denk geldi; `%5.45` sonucu geçersizdir ve tabloya alınmadı. Örnekleyici tekrar koşusunda önceden kuruldu. Geçerli yerel örnek bittiğinde UI deneyin hâlâ 26. saniyede çalıştığını; aktarım örneği bittiğinde ise 25. saniyede çalıştığını gösterdi. Böylece kapanış sonrası boşta zaman pencereye karışmadı.

## Sonuçlar

| Ölçüm | Yalnızca sanal ekran | Yerel yakalama + H.264 | Windows’a gerçek aktarım |
| --- | ---: | ---: | ---: |
| CPU örnek süresi (sn) | 20.010 | 20.008 | 20.009 |
| MacBridge CPU (% bir çekirdek) | 0.000 | 8.996 | 4.148 |
| MacBridge RSS başlangıç / tepe / son (MiB) | 90.02 / 90.02 / 90.02 | 116.33 / 116.36 / 116.09 | 119.91 / 120.75 / 120.42 |
| MacBridge footprint başlangıç / son (MiB) | 32.49 / 32.49 | 48.28 / 48.22 | 50.25 / 48.61 |
| Paylaşılan WindowServer CPU (% bir çekirdek) | 45.516 | 48.422 | 47.513 |

RSS ve physical footprint farklı ölçülerdir. RSS’ye GPU yüzeyi boyutu ekleyerek sistem toplamı veya pil maliyeti hesaplanmadı. Ekran aşamasındaki %0, ps CPU zamanı çözünürlüğünde gözlenen değerdir; sıfır enerji iddiası değildir. Aynı süreçte sonraki aşamalar önceki framework/allocator önbelleklerini tutabilir; RSS farkı yalnızca aktif tamponların boyutu değildir. Sonlu örneklerde yükselen bellek trendi görünmemesi sızıntısızlık kabulü değildir.

## İşlev ve iş miktarı

Yerel ikinci koşu 60 FPS üst sınırı / 30 saniye: gelen 1726, kodlanan 1628, atlanan 0. Yaklaşık 54.3 kodlanan/sn oturum ortalamasıdır; duruş/kaydırma karışımında sabit FPS garantisi değildir. Deney sonunda ekran açık kaldı.

Aktarım öncesi iki bağlantı, macOS ağ günlüğündeki `unsatisfied (Local network prohibited)` nedeniyle hazır olamadı. Windows ilanı ve TCP portu erişilebilirdi. Kullanıcı MacBridge’in Yerel Ağ iznini verdi; mevcut cihaz kimliği değiştirilmeden mTLS bağlantısı kuruldu. Başarısız denemeler tüketim tablosuna katılmadı. Hata metni şu an genel 10 saniyelik hazır olma zaman aşımını gösteriyor; izin reddini daha anlaşılır gösterme ayrı bir takip işidir.

Windows alıcısı native keşifte `MacBridge-OSMAN`, `192.168.1.4:54433`, video modu ve kayıtlı kimlikle bulundu. Aktarım 60 FPS üst sınırı / 30 saniye: gelen 1208, kodlanan 190, atlanan 103, Windows’un onayladığı 190. Mac UI’da hata olmadan süre tamamlandı ve sanal ekran kaldırıldı. Kredi doluyken gelen ham karelerin bir kısmı güncel kareyle değiştirilir; gelen - kodlanan farkının tamamı “atlanan” sayacına eşit olmak zorunda değildir. Bu koşuda ayrıntılı üretim ağ zamanlaması kapalıydı.

**Aktarımda iş miktarı eşit değil:** 190/30 ≈ 6.3 onay/sn ile bu koşu 50–60 FPS hedefini karşılamadı. Bu nedenle %4.15 CPU, ağ eklemenin CPU’yu düşürdüğü veya optimizasyon kazancı olduğu anlamına gelmez. Tek kredili akışta alıcının onay hızı üretimi sınırlıyor olabilir; mevcut veriler ağ, Windows decoder/gösterim ve ACK maliyetlerini birbirinden ayırmaz. ACK, Windows decoder girdisi kabulüdür; fiziksel gösterim/optik gecikme ölçümü değildir. Kullanıcının paylaştığı Windows ekran görüntüsü Gelen/Gösterilen 190/190 değerini doğruladı: decoder ortalama 2.62 ms / maksimum 113.78 ms; decoder kuyruğu 0.14 ms; TLS onay yazımı 0.36 ms. Bunlar o 190 karelik koşuya aittir. Sonraki ayrıntılı tanılama [ayrı kayıttadır](video-timing.md#10-kasım-2026-aynı-metinle-ayrıntılı-tanılama).

Testin sonunda yalnızca test Safari penceresi kapatıldı; kullanıcının diğer sekmeleri korundu. MacBridge gelişmiş tanılama bölümü kapatıldı ve sanal ekran kapalı bırakıldı.

## Karar ve kalan sınırlar

- Ekran tek başına açıkken gönderici sürekli CPU işi yapmıyor; toplam çizim maliyeti ortadan kalkmıyor. Paylaşılan WindowServer bu iş yükünde yaklaşık %46–48 tek çekirdek CPU gösterdi. Bunu yalnızca MacBridge yükü diye sunmuyoruz.
- Bu iş yükünde yerel yakalama/kodlama yaklaşık %9 tek çekirdek CPU ve 48 MiB footprint düzeyinde kısa örnek verdi. Önceki farklı desenin %17–20 değerlerine karşı tasarruf yüzdesi hesaplanmaz.
- Windows aktarımının düşük CPU değeri, düşük iş miktarıyla birlikte raporlanır. Sıradaki teknik inceleme aynı içerikte Windows decoder/ACK ve ağ zamanlamasını ayırmaktır; kuyruk büyüterek veya güvenliği gevşeterek FPS kovalanmaz.
- Watt, pil ömrü, sistem toplamı unified memory, uzun süreli termal davranış ve tekrarlı standart kabul açık kalır. Önceki [ölçüm planı](performance.md) korunur.

## Yeniden üretme

Depo kökünden `open -a Safari scripts/fixtures/text-scroll.html`; yalnızca bu sekmeyi ayrı pencereye al, MacBridge sanal ekranına taşı ve Fill kullan. MacBridge GUI’de önce yalnızca ekran açık, sonra 60 FPS yerel deney, son olarak kayıtlı alıcıya 60 FPS üst sınırlı gerçek aktarım çalıştır. Aktarımda izni ve hazır alıcıyı kontrol et. Kaynak çizimi aynı kalsın; kimlik/parmak izi değiştirme.

`python3 scripts/measure-process.py --pid PID --seconds 20 --output build/PHASE.json` ile MacBridge ve WindowServer’ı aynı anda örnekle; `footprint --pid PID --noCategories -j build/PHASE-footprint.json` ile CPU penceresi dışında footprint al. 30 saniyelik deneye geç bağlanma: örnekleyiciyi önceden hazırla, başlangıç/kapanış zamanını doğrula ve ölçüm bittiğinde deney hâlâ aktif olsun. Bu çalışmada mevcut örnekleme fonksiyonunu kullanan geçici dış Python sürücüsü iki PID’yi aynı döngüde örnekledi. Yeni çalışma zamanı ölçüm servisi eklenmedi.

Ham sayısal kayıtlar ve footprint JSON’ları ignored `build/three-stage-2026-11-10/` altında yerel kaldı. Test belgesinin SHA-256’sı: `d5a5203b93702c6563c90ffb741aa297f93911a1ea1a86988ea152e902bad8c4`. Tablodaki üç pencerede aynı içerik kullanıldı; farklı aşamalardaki bellek/iş miktarı sınırlamaları yukarıda açıklandı.
