# Wi-Fi laptop — 30 dakika aktarım, 3 Aralık 2026

## Ortam ve yöntem

MacBook Air M4 / 16 GiB, macOS 27.2.1 (26B131); mevcut imzalı `build/MacBridge.app`, Mac sürümü 0.1.8. Depo HEAD'i `2e9dc41` (belge), son uygulama değişikliği `a8fea2e` (Windows tam ekran durum dönüşü), Mac arayüz kaynağı `8591b69`. Yeni kaynak değişikliği yapılmadı. Kullanıcı Windows'ta yeni sürümü pull/run yaptığını ve Bağlantıya hazır ol'a bastığını bildirdi; Windows binary commit'i bağımsız okunmadı.

Kayıtlı Wi-Fi laptop `MacBridge-OSMAN`, 192.168.1.15:54433; video hattı mevcut pinli mTLS. Yeni güven kaydı veya izin değişikliği yapılmadı. Windows GPU/sürücü/OS sürümü ve güç modu ayrıca kaydedilmedi. Başlangıçta Mac AC bağlı / %80 / şarj olmuyor. Parlaklık, arka plan yükü ve ağ sinyali kontrollü sabitlenmedi.

Önceki ilk başlatma alıcı henüz hazır değilken 10 sn'de başarısız oldu; 0 kare, ekran temizliği başarılı. Bu girişim 30 dakikalık koşuya dahil edilmedi (`build/product-long-20261203-0_kvz19i`). Kullanıcı hazır olduğunu bildirdikten sonraki bağımsız süreç aşağıdaki sonucu verdi.

`--stream-paired --host=192.168.1.15 --fps=60 --continuous-test --seconds=1800`. Yalnız uygulamanın sanal ekranındaki sentetik hareketli şerit gönderildi; gerçek doküman/video/netlik deneyi değildir. 1080p SDR NV12, hardware-required VideoToolbox H.264, 12 Mbit/s hedef, SCK queueDepth 3, encoder kapasitesi 2 ve tek ağ kare kredisi korundu. ACK sınırları değiştirilmedi.

Dış örnekleyici 1 Hz CPU/RSS topladı; modele dönük özet beş dakikada bir üretildi. İlk 120 sn ısınma ayrıldı. Footprint 120/900/1700 sn'de okundu. Test süreciyle sınırlı caffeinate -i boşta sistem uykusunu engelledi ve sonunda kaldırıldı; kalıcı güç ayarı değiştirilmedi. Windows alıcısının ön planda ve ekranın açık tutulması istendi; tüm süre için ayrıca gözlem teyidi alınmadı. Kullanıcı bitiş sayaçlarını paylaştı. Sürekli insan gözüyle izleme iddiası yoktur.

## Sonuç

| Ölçüm | Sonuç |
| --- | ---: |
| Mac aktif aktarım | 1800.073 sn |
| Mac kodlanan / onaylanan | 85514 / 85514 |
| Windows Gelen / Gösterilen | 85514 / 85514 |
| Ortalama onaylı kadans | 47.506 FPS |
| Mac ACK ort / maks | 8.46 / 208.45 ms |
| Encoder ort / maks | 7.82 / 43.90 ms |
| Windows decoder ort / maks | 1,82 / 104,64 ms |
| Windows decoder kuyruğu ort / maks | 0,09 / 9,14 ms |
| Windows TLS onay yazımı ort / maks | 0,44 / 1,20 ms |
| Son kare / son yazılan onay sırası | 85513 / 85513 |
| Windows son kuyruk / decoder / TLS | 0,08 / 1,86 / 0,56 ms |
| Windows alım→onay yerel süre son / maks | 2,51 / 106,83 ms |
| Tepe encoder işlemde / kapanışta işlemde | 1 / 0 |

`passed=true`, `continuousTest=true`, `manualStopRequested=true`, `restoredDisplay=true`; failureDiagnostic/hata yok. Süreli testin açık durdurması gerçekleşti, sanal ekran kaldırıldı. Sıfır tabanlı son sıra 85513, 85514 toplam kare ile tutarlı. Windows aşaması “sonraki kare bekleniyor”.

Aktarılan kare sayıları eşleşti; bu hiç kaynak karesi atlanmadığı anlamına gelmez. Mac 97671 sample aldı, 7558 sample'ı ignored olarak sınıfladı, 90113 complete sample gördü; 15212 ağ kredisi reddi/skip, 10613 bekleyen ham kare yeniden sunumu ve 4579 bekleyen ham kare değişimi kaydetti. Bunlar birbirinden bağımsız sayaçlardır, toplanarak kaynak veya ağ kaybı yüzdesi üretilmez. Hatalı sample 0.

ACK süresi saf ağ RTT veya fiziksel uçtan uca gecikme değildir. Windows alım→onay yalnız Windows'un yerel saatinde ölçülür. Aşama maksimumları farklı karelerden gelebilir; toplanmaz. Gösterilen sayacı fiziksel panelin bütün yenilemelerini kanıtlamaz.

## Mac kaynakları

İlk 120 sn sonrası 1680 sn boyunca CPU ort **%22.70** (100%=bir çekirdek); RSS ort **76.13 MiB**, başlangıç **93.89**, son **71.63 MiB**. Tüm koşuda RSS tepe **107.61 MiB**. İlk/son bağımsız yaklaşık beş dakikalık pencerelerde CPU %20.54 / %24.59; RSS ort 91.46 / 67.02 MiB. Canvas test kaynağı çizimi, yakalama/kodlama/aktarım ve etkin tanılama bu sürece dahildir; saf encoder maliyeti değildir.

Physical footprint 120/900/1700 sn'de **120.876 / 119.579 / 121.564 MiB**. İlk-son fark yaklaşık **+0.69 MiB**; bu örneklerde tek yönlü belirgin artış yoktur. Tek koşu, sızıntı olmadığını veya bütün içeriklerde bellek bütçesini kanıtlamaz. RSS düşüşü optimizasyon kazancı olarak yorumlanmaz.

Paylaşılan WindowServer CPU ort %36.95, RSS tepe 268.92 MiB; baz çizgi olmadığı için MacBridge'e atfedilmez. Watt/pil, Windows süreç kaynakları ve ayrı termal örnekler alınmadı. Önceki koşuyla kontrollü A/B yapılmadı; kaynak tüketiminde iyileşme yüzdesi verilmez.

## Kabul ve kalanlar

**Bu Wi-Fi laptop ve sentetik içerikte 30 dakikalık tek oturum kararlılık kontrolü geçti.** Ortalama 47.5 FPS, kullanıcının bu aşama için kabul ettiği 50–60 aralığının altındadır; akıcılık kabulü geçti sayılmaz. Kaynak sınırlarını artırıp sabit 60 zorlanmadı.

Bu sonuç önceki Ethernet masaüstü kopmasının kök nedenini kapatmaz. Aynı süreçte 20 gerçek bağlantı döngüsü, gerçek içerik/netlik/gecikme, kontrollü kaynak/enerji/pil karşılaştırması ve uyku/izin kabulü açık kalır. Windows'ta bitişte tam ekrandan otomatik çıkış kullanıcı tarafından ayrıca teyit edilmedi.

Ham sayısal kayıtlar, video JSONL, footprint ve kullanılan orchestrator: `build/product-long-20261203-trqjgxt6` (git dışında). Windows değerleri kullanıcının metin yanıtıdır. [Güncel plan](work-plan.md), [ürün aşaması](product-beta.md), [önceki 6 dakika](wifi-laptop-validation-20261203.md).
