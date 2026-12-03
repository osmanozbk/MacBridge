# Wi-Fi laptop — 6 dakikalık tekrar, 3 Aralık 2026

## Kapsam ve ortam

MacBook Air M4 / 16 GiB, macOS 27.2.1 (26B131), Mac uygulaması 0.1.8. Kaynak HEAD'i `5fb5edf`; son runtime tanılaması `1d0b22d`, VS 2026 build düzeltmesi `e6e83bf`. İmzalı `build/MacBridge.app` kullanıldı. İmza kısıtlı ortamda trust hatası verdi; aynı doğrulama kullanıcı bağlamına erişen salt okunur çalıştırmada geçti. İmza veya güven ayarı değiştirilmedi.

Kullanıcı kaynak kodu pull/run ile Wi-Fi bağlı Windows laptopta çalıştırdı. Keşif adı `MacBridge-OSMAN`, güncel servis adresi 192.168.1.15:54433. Windows GPU/sürücü/RAM/OS derlemesi ve güç modu ayrıca alınmadı. Mac AC bağlı / %80 / şarj olmuyor; parlaklık, arka plan yükü ve ağ bandı/sinyali kontrollü sabitlenmedi.

Kullanıcı kısa kod onayını verdiğini bildirdi; sonraki Mac arayüzünde görüntü aktarımının kurulduğu görüldü. Yeni laptop kaydı önceki masaüstü eşleştirmesinin yerini aldı. İlk normal, çoğunlukla sabit masaüstü bağlantısı 34 sn sonra kontrollü durduruldu (258 kodlanan); bu FPS ölçümü değildir. IP/parmak izi kullanıcı tarafından taşınmadı. Sonraki raporlu koşu kayıtlı kimlikle mTLS kullandı.

Önceki [Ethernet masaüstü koşusu](windows-validation-20261127.md) 302 sn'de ACK hatasıyla durmuştu. Bu tekrar **başka Windows cihazı ve Wi-Fi** ile yapıldı; önceki hatanın giderildiği veya Ethernet/Wi-Fi performans farkının ölçüldüğü anlamına gelmez.

## Yöntem

`--stream-paired --host=192.168.1.15 --fps=60 --continuous-test --seconds=360`. Yalnız uygulamanın kendi sanal ekranındaki hareketli şerit gönderildi; görüntü dosyası yoktur. 1080p, SDR NV12, hardware-required VideoToolbox H.264, 12 Mbit/s hedef, SCK queueDepth 3 / encoder kapasitesi 2 / tek ağ kare kredisi korunur. İlk ACK 2 sn, sonraki ACK 250 ms; hiçbir sınır gevşetilmedi.

Alıcının ön planda ve ekran açık tutulması istendi; kullanıcı bütün süre için bu koşulu ayrıca teyit etmedi. Son Windows sayaçlarını metin olarak paylaştı. Kesintisiz insan gözüyle izleme veya fiziksel scan-out ölçümü iddia edilmez. Mac arayüzüne koşu sırasında dokunulmadı. Dış örnekleyici saniyede bir Mac/WindowServer CPU ve RSS topladı, ilk 120 sn ayrıldı; 120/300 sn'de footprint okundu. Süreli caffeinate -i yalnız test için boşta sistem uykusunu engelledi ve sonunda bırakıldı; kalıcı güç/izin ayarı değişmedi.

## Akış sonucu

| Ölçüm | Sonuç |
| --- | ---: |
| Dış süreç kaynak penceresi | 360.005 sn |
| Mac kodlanan / paket hazırlanan / onaylanan | 19429 / 19428 / 19428 |
| Windows kullanıcı sonucu Gelen / Gösterilen | 19428 / 19428 |
| Onaylanan kadans | 53.97 FPS |
| Mac ACK ort / maks | 6.98 / 87.81 ms |
| Encoder ort / maks | 7.79 / 42.56 ms |
| Windows decoder ort / maks | 1,63 / 69,29 ms |
| Windows decoder kuyruğu ort / maks | 0,09 / 11,70 ms |
| Windows TLS ACK yazımı ort / maks | 0,45 / 0,88 ms |
| Windows son kare / son yazılan ACK sırası | 19427 / 19427 |
| Windows son kuyruk / decoder / TLS | 0,10 / 1,68 / 0,29 ms |
| Windows alım→ACK yerel süre son / maks | 2,06 / 70,32 ms |
| Tepe encoder işlemde / kapanışta işlemde | 1 / 0 |

`passed=true`, `manualStopRequested=true`, `restoredDisplay=true`, hatalı frame 0. 360 sn zamanında açık durdurma gerçekleşti, timeout/hata yok; bekleyen kaynaklar temizlendi. Sonlandırmada 19429. encoder çıktısı için paket hazırlama sayacı artmadı; ağa hazırlanmış 19428 kare, Mac onayı ve Windows girdisi eşleşiyor. Son encoder karesini aktarım sırasında kayıp paket diye saymıyoruz. Windows aşaması “sonraki kare bekleniyor” ve son sıfır tabanlı sıra 19427, toplam 19428 kare ile tutarlı.

Mac ACK süresi TLS/ağ/receiver zamanlaması/decoder-sunum çağrısını içerir; saf RTT veya optik uçtan uca gecikme değildir. Windows alım→ACK kendi Stopwatch saatinden ölçülür; iki cihazın saatleri çıkarılmaz. Ayrı aşamaların maksimumları aynı kareden gelmeyebilir ve toplanarak gecikme üretilmez. Gösterilen sayacı fiziksel ekrandaki her yenilemeyi kanıtlamaz.

## Mac kaynakları ve sınırlar

İlk 120 sn sonrası 240.0 sn örnekte uygulama CPU ort **%22.19** (100%=bir çekirdek); RSS ort 100.00 MiB, başlangıç 101.97, tepe/son 103.91/103.91 MiB. Bütün koşuda RSS tepe 104.17 MiB. Canvas test kaynağı çizimi ve tanılama sayaçları bu CPU'ya dahildir.

Physical footprint 120 sn'de 118.126, 300 sn'de 118.173 MiB; iki örnek arası yaklaşık 0.047 MiB. Bu kısa pencerede büyük footprint artışı görünmedi; 30 dakikalık eğilim/sızıntı kabulü değildir. Ham ilk/son pencere alanları 240 sn'lik aynı aralığı içerir, iki bağımsız uzun tekrar değildir.

Paylaşılan WindowServer CPU ort %37.69, RSS 138.70→150.50 MiB. Baz çizgi yoktur; bütün değeri MacBridge'e atfetmiyoruz. Önceki farklı cihaz/içerik/süre koşularıyla yüzde optimizasyon karşılaştırması yapılmaz. Windows süreç CPU/RAM/GPU veya watt/pil ölçümü yoktur.

## Kanıt ve kalan iş

Ham sayısal kayıt/örnekler/footprint ve kullanılan dış script: `build/wifi-repeat-20261203-8rqrv4ch` (git dışında). Windows değerleri kullanıcının metin yanıtıdır. Bu işte üretim kodu değişmedi.

50–60 hedefi bu 6 dakikalık sentetik koşuda karşılandı. Önceki Ethernet kopmasının kök nedeni hâlâ açık; farklı alıcıyla başarılı tekrar çözüm kanıtı değildir. 30 dakika gerçek aktarım, aynı süreçte 20 bağlantı döngüsü, Windows kaynak/GPU ölçümü, gerçek içerik netliği/gecikme ve kontrollü Mac enerji/pil kabulü ayrıca yapılacak. [Güncel plan](work-plan.md).
