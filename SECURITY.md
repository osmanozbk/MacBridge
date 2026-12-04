# Güvenlik bildirimi

MacBridge kişisel kullanım/önizleme aşamasındadır. Güvenlik düzeltmeleri güncel `main` için yapılır; eski sürümler için ayrı bakım veya yanıt süresi taahhüdü yoktur.

Güvenlik açığının ayrıntılarını, özel anahtarları veya ekran içeriğini public issue'ya koyma. GitHub deposunda **Security → Advisories → Report a vulnerability** seçeneği görünüyorsa özel bildirim için onu kullan. Bu seçenek kapalıysa, hassas ayrıntı paylaşmadan bir issue üzerinden özel iletişim kanalı iste.

Bildirimde etkilenen commit/sürüm, platform, saldırganın başlangıç erişimi, beklenen davranış ve küçük bir yerel tekrar örneği yeterlidir. Gerçek kullanıcı verisi yerine sentetik içerik ve geçici kimlikler kullan. Başkasının cihazında veya paylaşılan ağda izinsiz test yapma.

## Kapsam ve sınırlar

Sanal ekranın gizliliği, eşleştirme onayı, kalıcı kimlikler, TLS doğrulaması, paket sınırları ve kaynak yaşam döngüsü önceliklidir. Aynı yerel ağ güvenilir sayılmaz. İşletim sisteminin ele geçirilmesi ve fiziksel ekranın başkası tarafından görülmesi uygulamanın sağlayabileceği korumanın dışındadır.

Tasarım ve bilinen kabul sınırları [docs/security.md](docs/security.md) içindedir. Bir incelemede bulgu çıkmaması güvenlik garantisi değildir. Private CGVirtualDisplay kullanımı, üçüncü taraf ilk eşleştirme bileşenleri ve platform medya sürücüleri ayrıca uyumluluk/bakım gerektirir.
