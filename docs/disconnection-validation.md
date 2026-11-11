# Gerçek alıcı kapanması ve fiziksel kopma kontrolü — 11 Kasım 2026

## Kapsam ve ortam

MacBook Air M4 gönderici → `MacBridge-DESKTOP-V6L85SV` Ethernet alıcısı, kayıtlı kimliklerle mTLS, 1920 × 1080 / 60 FPS üst sınırı. Kod `fdc8fdf` (120 sn sınırını düzelten sürüm), belge HEAD'i `0e608fe`. Mac'in normal kontrol arayüzü ve aynı uygulama süreci (PID 88214) kullanıldı. İçerik çoğunlukla boş/sabit sanal masaüstüdür; bu bir FPS testi veya sentetik şerit koşusuyla eş koşullu kaynak karşılaştırması değildir.

Kaynak/ACK/kuyruk davranışında değişiklik yapılmadı. Bu adım mevcut uygulamanın gerçek iki cihazdaki yaşam döngüsünü sınar. Birim test, yerel sahte alıcı ve gerçek Ethernet kopması birbirinin yerine sayılmaz.

## Alıcının kullanıcı tarafından durdurulması

1. Mac'in Ekran ekle → kayıtlı masaüstü → Bağlan eylemiyle gerçek aktarım kuruldu.
2. Kullanıcı Windows'ta Esc sonrası Durdur'a bastığını doğruladı. Mac'te durdurma düğmesine basılmadı.
3. Mac arayüzünde `Windows video bağlantısını kapattı veya geçersiz onay verdi` hata metni ve 50 sn / 36 kodlanan kare sonucu görüldü. Araçlar bölümünde `Sanal ekran: Kapalı`, Oluştur etkin, Kaldır ve yerel yakalama başlatma devre dışı; 36 Windows onayı görüldü. Hata metni birden fazla bağlantı hatasını kapsar; bu kullanıcı eyleminde neden alıcının kapatılmasıdır.
4. Aynı süreçte sonraki 10.010 sn CPU/RSS örneği tamamlandı: CPU zaman sayacı artmadı, ort %0.0 (bir çekirdek=100, ölçüm çözünürlüğünde); RSS 109.80→109.83 MiB. Bu, enerji/pil/physical footprint veya bütün yardımcı süreçlerin ölçümü değildir. Ham dosya `build/receiver-stop-idle-process.json` (git dışında).
5. Bekleme sonrasında ekran Kapalı kaldı. Kullanıcı Windows alıcısını yeniden başlattıktan sonra da Mac hâlâ bağlantıya hazır, ekran Kapalı durumundaydı. Otomatik yeniden yakalama gözlenmedi.
6. Mac'ten yeni açık Bağlan eylemi, kısa kod/parmak izi istemeden aynı kayıtlı alıcıya yeniden bağlandı.

Kullanıcı eylemi ile Mac gözlemi arasındaki saat farkı/tepki gecikmesi ölçülmedi. 50 sn, kopma algılama gecikmesi değil, oturum sayacıdır. Native encoder içi kaynaklar tek tek profiler ile sayılmadı; arayüzdeki yakalama/ekran kapanışı ve boşta süreç örneği kanıttır.

## Ethernet kablosunun çıkarılması

1. Mac'ten açık Bağlan eylemiyle aktarım yeniden kuruldu. Kullanıcı Windows Ethernet kablosunu çıkarıp geri taktığını doğruladı; sonradan 30 saniyeden biraz uzun beklemiş olabileceğini belirtti. Kablo çıkarma/takma anları zaman damgasıyla ölçülmedi. Bu testin kesin 30 sn sürdüğü veya kopmanın belirli milisaniyede algılandığı iddia edilmez.
2. Mac, `Windows kareyi zamanında onaylamadı; aktarım durduruldu` hatasıyla durdu. Son arayüz sonucu 31 sn oturum sayacı, 86 kodlanan / 85 Windows onayı; sanal ekran Kapalı, Kaldır ve yerel yakalama başlatma devre dışıydı. 31 sn, kopma algılama gecikmesi değildir. Bu kez kare ACK sınırı çalıştı; tamamen sessiz bağlantıda keepalive'in tek başına devreye girdiği veya TCP probe zamanlaması doğrulanmadı.
3. Aynı Mac sürecinde 10.015 sn boşta örnek tamamlandı: CPU ort %0.1 (bir çekirdek=100), RSS 111.19→110.98 MiB. Ham yerel örnek `build/ethernet-disconnect-idle-process.json` (git dışında). Ölçüm ekran/yakalama kapanışından sonra alındı; bütün sistem enerjisini veya bellek sızıntısını ölçmez.
4. Kullanıcı kabloyu geri taktığını bildirdikten sonra Mac hâlâ hata sonucu ve sanal ekran Kapalı durumundaydı. Kendiliğinden yeniden yakalama gözlenmedi.
5. Yeni Ekran ekle eylemi masaüstünü otomatik keşifte buldu. Açık Bağlan eylemi, yeni kod/parmak izi veya güven değişikliği istemeden bağlantıyı kurdu. Windows alıcısını kablo testinden sonra ayrıca yeniden başlatması istenmedi.
6. Yeniden bağlantıda kareler ilerledi; 16 sn sonra Mac arayüzündeki Aktarımı durdur ile test kapatıldı. Sonuç 46 kodlanan / 46 Windows onayı, hata yok, sanal ekran Kapalı ve bağlantıya hazır. Uygulama boşta bırakıldı.

Yeniden bağlantı sonucu Mac'in alıcı ACK sayacına dayanır; Windows son metninin kullanıcıdan bağımsız ikinci kopyası veya test boyunca kesintisiz görsel gözlem alınmadı. Önceki gerçek Windows 8490/8490 ve sabit 69/69 doğrulamaları [sürekli oturum kaydında](continuous-session.md) ayrıdır.

## Açık kapsam

Tekrarlı çok sayıda kopma döngüsü, paket kaybı/gecikme enjeksiyonu, bütün farklı ağ cihazları ve gerçek kilit/uyku sonrası aynı süreçte yeniden başlatma ayrı kabul konularıdır. Önceki tekil 54 sn ACK hatasının kök nedeni bu kontrollerle kendiliğinden açıklanmış olmaz.
