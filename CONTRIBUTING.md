# Katkıda bulunma

MacBridge, Mac masaüstünü Windows ekranına genişleten native bir uygulamadır. Önce [README](README.md), ardından değiştireceğin alanın [mimari](docs/architecture.md), [güvenlik](docs/security.md) veya [performans](docs/performance.md) belgesini oku.

Küçük, tek amaca yönelik pull request'ler tercih edilir. Sorunu, değişen davranışı ve gerçekten çalıştırdığın kontrolleri açıkla. Yeni bir runtime bağımlılığı, protokol, bulut hizmeti veya büyük mimari değişiklik öncesinde öneriyi bir issue'da tartışalım.

## Geliştirme ilkeleri

- Mac gönderici, Windows görüntü alıcısıdır. Kullanıcı girişi Mac'te kalır.
- Mac'in pil, CPU ve bellek maliyeti önceliklidir. Daha yüksek FPS için kuyruk büyütme; performans değişikliğini aynı iş yüküyle karşılaştır.
- Video karelerini UI state'inden geçirme. Sınırsız kuyruk, kare başına Task veya ana thread'de kodlama ekleme.
- Sertifika pinlerini, karşılıklı TLS'yi ve iki taraflı ilk eşleştirme onayını koru. Gerçek cihaz anahtarlarını veya ekran içeriğini paylaşma.
- Kod isimleri İngilizce, proje belgeleri Türkçe olsun. Yorumlar kodu tekrar etmek yerine gerekçeyi, sözleşmeyi veya eşzamanlılık kuralını açıklasın.
- Private sanal ekran API'si için hata ve kaynak temizliği yollarını koru. Derleme alt sınırı, bütün macOS sürümleri için çalışırlık garantisi değildir.

## Kontroller

Depo kökünde, kurulu platform araçlarıyla:

```sh
swift test --package-path macOS --configuration release
python3 -m unittest discover -s tests -p 'test_*.py'
dotnet run --project tests/ReceiverProbeChecks -c Release -- --video-protocol
dotnet run --project tests/ReceiverProbeChecks -c Release -- --video-listener
```

Son komut geçici kimliklerle localhost TLS bağlantıları açar; kullanıcı eşleştirmesine yazmaz. Mac'te kripto API erişimi gerekebilir. Gerçek ekranı değiştiren veya donanım kullanan testler açıkça etkinleştirilir; [geliştirme rehberine](docs/development.md) bak.

Mac uygulamasını `sh scripts/build-macos.sh` ile derle. Windows değişikliklerinde Windows build işini ve ilgili testleri çalıştır; Mac çapraz derlemesi gerçek WPF/GPU/Schannel doğrulaması değildir. Atlanan veya çalıştırılamayan kontrolleri PR'da belirt. Paket ayrıştırma, yetkilendirme veya yaşam döngüsü mantığı değişiyorsa ilgili riski sınayan regresyon testi ekle; basit UI değişiklikleri için kodu tekrar eden test yazma.

Katkılar ana projenin [MIT lisansı](LICENSE) kapsamında sunulur. Üçüncü taraf kaynaklarının kendi lisans ve bildirimleri korunur. Güvenlik açığı bildirimi için [SECURITY.md](SECURITY.md) yönergesini kullan.
