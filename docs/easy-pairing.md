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
