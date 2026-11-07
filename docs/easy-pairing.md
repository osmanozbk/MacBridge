# Sayısal onayla ilk bağlantı — geliştirme kaydı

7 Kasım 2026. Kullanıcı QR/bağlantı aktarımı yerine iki ekranda aynı kısa kodu görüp onaylama akışını seçti. Önceki QR araştırması aşağıda tarihçe olarak korunur. Kod ve yerel sınır testleri hazır; gerçek Mac/Windows kullanıcı kabulü tamamlanınca sonuç ayrıca yazılır.

## Yeni akış

1. Windows’ta “Mac ile eşleştir…” açılır; dinleme/ilan en fazla 15 dakika sürer.
2. Mac’te “Ekran ekle…” açılır; keşif yalnızca bu sheet açıkken çalışır.
3. Windows cihazı seçilir; iki ekranda aynı altı hane karşılaştırılıp “Kod aynı, eşleştir” seçilir. Kod hiçbir yere yazılmaz veya kopyalanmaz. Bu istek boyunca toplam 90 saniye, UKEY2 mesajlaşması için ilk 10 saniye sınırı vardır.
4. İki onay sonrası kimlikler UKEY2/D2D kanalından aktarılır; mevcut güven depolarına kaydedilir. Windows görüntü alıcısını açar.
5. Mac, yeni eşleştirilen alıcının hazır ilanını görünce ilk görüntü bağlantısını otomatik tamamlar; sabit aralıklı yoklama yapılmaz. Mevcut sürümde görüntü oturumu hâlâ 30 saniyelik geliştirme deneyidir. Sonraki bağlantıda kayıtlı kimlik eşleşiyorsa kod karşılaştırma tekrarlanmaz; gerçek video sertifikası mTLS ile doğrulanır.

Eski parmak izi alanları gelişmiş tanılama altında korunur. Kimlik değişimi otomatik güven oluşturmaz. Kayıtlı cihazı değiştirme, kod ekranlarında açıkça belirtilir. İzin reddi, mDNS engeli ve gerçek Windows güvenlik duvarı kabulü fiziksel testin parçasıdır.

## Hazır bileşen kararı

Ortak native kısa kod state machine’i yerine kullanıcı koşullu onayıyla yerelde Google UKEY2 C++ uygulaması denendi. Hesap/bulut veya Nearby SDK kullanılmadı. [Bileşen, sürüm pinleri, lisanslar ve sınırlar](../pairing/README.md). Kütüphane Mac’te ilk eşleştirme sırasında yüklenir; video ve boşta yoluna yeni sürekli iş eklenmez.

## Şu ana kadarki doğrulama

- Mac C++/BoringSSL/Protobuf/Abseil Release derlemesi, yaklaşık 1,8 MB dylib; sadece Apple sistem dinamik bağımlılıkları.
- 20 UKEY2 oturumunda ve 256 bozuk paket girdisinde aynı kod/commitment bütünlüğü, kullanıcı onayı olmadan şifreli kanalın açılmaması, D2D kimlik verisi, tekrar oynatma ve boyut sınırları geçti.
- C# bağlama/framing, hatalı boyut, eksik gövde, ret, yanlış rol ve iptal kontrolleri geçti.
- Swift istemci ↔ C# alıcı gerçek loopback TCP görüşmesi: aynı kod, geçici sertifika aktarımı, macOS sertifika politikası ve karşılıklı şifreli alındı geçti; kullanıcı güven depolarına dokunulmadı.
- [Windows CI 42370132197](https://github.com/osmanozbk/MacBridge/actions/runs/42370132197) geçti: MSVC/native + WPF, UKEY2/C# sınırları, gerçek Windows DNS-SD ilan/kaldırma/iptal ve F11/Esc video geometrisi. Gerçek Mac → Windows keşfi ve ilk eşleştirme kullanıcı tarafından aşağıdaki kabul kaydında doğrulandı; sonraki bağlantı/yeniden başlatma kontrolleri açık.

## API/kaynak kararı

7 Kasım 2026’da Apple NWBrowser/NWTXTRecord/Bonjour descriptor ve HIG Sheets metinleri; Microsoft DnsServiceConstructInstance/Register/DeRegister/callback/cancel yapı sözleşmeleri okundu. NWBrowser ve TXT API’leri macOS 10.15+, proje hedefi macOS 14 korundu. Mevcut Xcode 27.2 / Swift 6.4.2 ile derlendi; .NET 10 hedefi korundu. Tek sheet ve açık iptal eylemi HIG rehberine göre seçildi. İlanlar en fazla 64 UI kaydına indirilir; özel IPv4/protokol/port/boyut sınırları doğrulanır. DNS ilanı kendiliğinden kimlik güveni vermez.

Kaynaklar: [NWBrowser](https://developer.apple.com/documentation/network/nwbrowser), [NWTXTRecord](https://developer.apple.com/documentation/network/nwtxtrecord), [Sheets](https://developer.apple.com/design/human-interface-guidelines/sheets), [DNS-SD Register](https://learn.microsoft.com/en-us/windows/win32/api/windns/nf-windns-dnsserviceregister).

---

# İlk bağlantıyı kolaylaştırma — araştırma ve öneri

7 Kasım 2026. Kullanıcı Mac kaynak tüketimini birinci öncelik olarak belirledi. Bu belge uygulanmış özellik değil, sonraki ürün akışı önerisidir. Mevcut çift yönlü parmak izi girişi geliştirici doğrulaması olarak kalır.

## Önerilen kullanıcı akışı

1. Windows: “Mac’e ekran olarak bağlan” → alıcıyı aç.
2. Mac: “Ekran ekle” → aynı ağdaki Windows cihazını listeden seç.
3. İlk seferde Windows’un gösterdiği QR’ı okut veya tek kullanımlık eşleştirme bağlantısını Mac’e aktar. Teknik sertifika alanları normal kullanıcıdan gizlenir.
4. Windows’ta gelen Mac isteğini açıkça onayla. Güvenli kurulum tamamlanınca iki kimlik kalıcı kaydedilir.
5. Sonraki sefer cihazı seçip bağlan. IP değişmesi yeniden eşleştirme gerektirmez; kimlik değişirse yeniden onay gerekir. Her iki tarafta “Cihazı unut” bulunur.

QR kullanımı kamera izni ve ekranı kameraya gösterme gerektirir; masaüstü cihazlar için tek bağlantı aktarımı alternatif olmalıdır. İlk küçük uygulama adımı tek kullanımlık bağlantı olabilir; QR aynı verinin sonraki sunum biçimidir. Yeni bir mobil uygulama, hesap veya bulut gerekmez.

## Bulma ve güven ayrı sorumluluklar

Bonjour/mDNS ile adres ve cihaz adı bulunabilir. Bunlar güven kanıtı değildir; ağdan gelen bir adı veya ilan edilmiş parmak izini kendiliğinden onaylamayız. Mac için native `NWBrowser`, Windows için `DnsServiceRegister` uygun adaylar; Windows 10+ API desteği belgelenmiştir. VLAN, misafir Wi-Fi, multicast engeli ve güvenlik duvarı nedeniyle keşif her ağda çalışmayabilir; elle bağlantı alternatifi korunur.

Araştırma sonucu önerilen kurulum paketi: receiver kimliği + adres/profil sürümü + güçlü rastgele, kısa ömürlü, tek kullanımlık yetkilendirme verisi. Bu paketin güvenilir biçimde kullanıcı tarafından aktarılması, mevcut TLS kimlik denetimine başlangıç güveni sağlar. Alıcı kimliği TLS sırasında paketteki kimlikle doğrulanmalı; eşleştirme isteği aynı şifreli oturuma ve Mac’in özel anahtar sahipliği kanıtına bağlanmalı. Token sadece bellekte kalmalı, log/TXT kaydına girmemeli ve kullanımda iptal edilmeli. İstek sayısı ve süre sınırlı olmalı. Kullanıcı onayı olmadan kalıcı güven ve video başlamamalı.

Bu bir güvenlik protokolü uygulaması veya denetlenmiş tasarım iddiası değildir. Mevcut video mTLS doğrulaması gevşetilmez. Ayrı ilk kurulum yolu, token çalma/yeniden oynatma, eşzamanlı istek yarışı, yanlış cihaz onayı ve iptal testleriyle tasarlanıp incelenmeden ürün özelliği sayılmaz. Özel kriptografi yazılmaz; standart TLS ve sistem CSPRNG kullanılır. Altı haneli bir kodu sertifika doğrulamasının yerine koymak seçilmedi; böyle bir parola akışı istenirse doğrulanmış standart PAKE çözümü ayrıca değerlendirilmelidir.

## Mac tüketimine etkisini sınırlama

Keşif yalnızca “Ekran ekle” görünümü açıkken veya kullanıcının başlattığı kısa yeniden bağlanma sırasında yapılır; pencere kapanınca browser iptal edilir. Sürekli ağ taraması, IP aralığı yoklama, arka plan daemon’u ve bulut bağlantısı eklenmez. Eşleşmiş cihazın kayıtlı kimliği ile keşiften gelen güncel adres birleştirilir. Aynı anda en fazla bir eşleştirme ve bir kullanıcı onayı gösterilir.

## Öncelik ve kabul

Önce Mac’in hareketli/statik kaynak bütçesi ve temizlik kontrolleri; sonra cihaz bulma ve ilk kurulum UX’i. Kabul: ilk bağlantıda kullanıcı SHA-256 metni karşılıklı taşımamalı; ikinci bağlantıda yalnızca cihaz seçmeli. IP değişimi, kimlik değişimi, unutma, izin reddi, süre dolması, yanlış/tekrar kullanılan token ve sahte mDNS ilanı ayrı sınanmalı. Mac’in ilk kimliğini üretmek için gereken mevcut .NET geliştirici yardımcısı da ürün dağıtımından önce native ilk kurulumla değiştirilmelidir.

## Resmi kaynaklar / 7 Kasım 2026

- [Apple NWBrowser](https://developer.apple.com/documentation/network/nwbrowser): servis keşfi ve iptal API’si, macOS 10.15+. Mevcut macOS 14 alt sınırını artırmak gerekmez.
- [Apple TN3179](https://developer.apple.com/documentation/technotes/tn3179-understanding-local-network-privacy): Bonjour servis türleri `NSBonjourServices` içinde bildirilmeli, yerel ağ kullanım açıklaması olmalı; macOS 15+ yerel ağ izni ve ret akışı ele alınmalı. Mevcut izin ayarları bu araştırmada değiştirilmedi.
- [Microsoft DnsServiceRegister](https://learn.microsoft.com/en-us/windows/win32/api/windns/nf-windns-dnsserviceregister): sistem DNS-SD kaydı ve süreç ömrüne bağlı temizliği. Windows üzerinde ilan/keşif henüz uygulanmadı veya denenmedi.

Kaynaklar API uygunluğunu destekler; yukarıdaki ürün akışı ve kurulum taslağı proje değerlendirmesidir.

## Mac kaynak kontrolü

Mac app açılıp cihaz ekleme sheet’i açıldı/kapatıldı; AX ve ekran görüntüsüyle boş keşif görünümü ve kapatma eylemi doğrulandı. Bu görsel kontrol henüz gerçek kod ekranı kabulü değildir. Kapalı sheet sonrası `lsof` görüntüsünde pairing dylib yüklenmemişti. Ayrı 10,012 sn ps örneği %0,00 CPU (%100 tek çekirdek) ve 88,25 MiB sabit RSS verdi; sıfır CPU zamanı çözünürlüğü sıfır enerji anlamına gelmez, ek maliyet için önce/sonra enerji karşılaştırması yapılmadı.

C++ test yürütücüsünün 20 oturumu ayrı kısa ölçümde yaklaşık 0,02 sn duvar saati / 0,01 sn kullanıcı CPU, 6,16 MiB tepe RSS verdi. Bu küçük test süreci ölçümüdür; Mac uygulamasının eşleştirme sırasında artan RAM’i veya pil maliyeti değildir. Sürekli video/yakalama yoluna kripto modülü eklenmedi.

İlk Windows CI, bağımlılıklar arasındaki /MD–/MT farkından bağlama hatası verdi. Abseil’in statik runtime seçeneği de açıkça eşitlendi; Windows CI 42370132197 ile düzeltme doğrulandı. Eski yavaş CI koşusu iptal edildi. Protoc, aynı sürümün resmi SHA-256 doğrulanan derleme aracıyla değiştirildi; yalnızca build süresini azaltır.

Mac entegrasyonunda, BoringSSL'nin process/thread callback'leri nedeniyle ilk kullanım sonrası image `RTLD_NODELETE` ile süreç ömrüne bağlandı. Oturum ve bağlantılar kapatılır; kütüphane kodu ilk kullanım sonrası mutlaka bellekten çıkar iddiası yoktur. Karar SDK dlfcn.h/dlopen(3) ve pinli BoringSSL kaynaklarına dayanır. Bu, normal video yolunda çalışan bir kripto işi eklemez; ilk kullanım sonrası gerçek uygulama RSS farkı henüz ölçülmedi.

## Windows 0.1.7 hazır paket / son UI kontrolü

[42371431619](https://github.com/osmanozbk/MacBridge/actions/runs/42371431619) koşusu `9b70bb7` için başarılıdır. Native/C# eşleştirme sınırları, gerçek Windows DNS-SD yaşam döngüsü, F11/Esc video geometrisi ve kod penceresinin Esc ile ret eylemi geçti. Kod penceresinin CI ekran görüntüsü gözle incelendi; metin, altı hane ve iki buton görünür, kırpılma yok.

[Windows 0.1.7 win-x64 paketi](https://github.com/osmanozbk/MacBridge/actions/runs/42371431619/artifacts/13574021397) indirildi. EXE, Video DLL ve Pairing DLL PE/x64 olarak kontrol edildi; sekiz dosyalı ZIP bütünlüğü ve utf8_range dahil lisans metinleri doğrulandı. Yerel yeniden paketlenen ZIP 1.021.744 bayt. Artifact 7 gün tutulur; çalışma için .NET 10 x64 Desktop Runtime gerekir. C++/CMake hazır paketi çalıştırmak için gerekmez.

Bu kabul fiziksel iki cihazdaki mDNS ve kullanıcı onayı testi yerine geçmez; gerçek test sonucu ayrıca kaydedilir. Son Mac değişiklikleri yalnızca kütüphane ömrü ve hazır ilanı sonrası tek seferlik otomatik ilk bağlantıdır; Windows protokol/binary kaynakları bu CI başından sonra değiştirilmedi.

## Gerçek iki cihaz kabulü — 7 Kasım 2026

Kullanıcı Windows'ta güncel kaynağı pull edip Release çalıştırdı; ilk native derleme sonrası uygulama açıldı. Kullanıcı kendi Mac ve Windows cihazında testi yaparak aşağıdaki üç davranışı açıkça doğruladı:

- Windows cihazı Mac listesinde otomatik bulundu; IP/parmak izi taşınmadı.
- İki ekranda aynı kısa kod görüldü ve iki tarafta onaylandı.
- Onay sonrası görüntü bağlantısı otomatik kuruldu.

Bu, kullanıcı tarafından gözlenen gerçek cihaz kabulüdür; bu koşunun kare sayısı, CPU/RAM, enerji veya gecikme ölçümü alınmadı. Bağlantıyı durdurup tekrar seçmede kod istememe aşağıda doğrulandı; uygulamaları/Windows'u yeniden açma sonrası kalıcılık ve ret/unutma senaryoları ayrıca doğrulanacak.

### Kayıtlı cihazla yeniden bağlantı

Aynı gün kullanıcı Windows'ta Durdur → Görüntü alıcısını başlat, ardından Mac'te Ekran ekle → kayıtlı cihazı seç adımlarını uyguladı ve yeniden kod istenmeden bağlantının kurulduğunu doğruladı. Aynı uygulama oturumunda yeniden bağlantı kabulü geçti. Uygulamaları/işletim sistemini yeniden başlatma, kimlik değişimi ve unutma/ret kontrolleri bu sonuçla tamamlanmış sayılmaz.
