# Mimari ve kapsam

Durum: başlangıç iskeleti. Buradaki aktarım mimarisi planlanmıştır; henüz uygulanmamıştır.

## Kullanım

Mac'te ikinci masaüstü alanı oluşturulur. Kullanıcı pencereyi bu alana taşır. İkinci masaüstünün görüntüsü Windows monitöründe gösterilir. Windows uygulaması Mac uygulamalarını çalıştırmaz. Giriş Mac'in kendi klavye ve trackpad'iyle gerçekleşir.

İlk sürüm tek Mac, tek eşleştirilmiş Windows, tek sanal ekran ve aynı yerel ağ içindir. İnternet üzerinden erişim, ses aktarımı, dosya/clipboard paylaşımı, Windows'tan giriş enjeksiyonu, HDR ve çoklu alıcı kapsam dışıdır.

## Teknoloji kararları

| Sorumluluk | Tercih | Durum / sınır |
| --- | --- | --- |
| Mac arayüzü | Swift + SwiftUI, MenuBarExtra | Başlangıç kodu var |
| Sanal monitör | CoreGraphics içindeki CGVirtualDisplay | Private API; uygulanabilirlik deneyi gerekli |
| Görüntü yakalama | ScreenCaptureKit | Yalnızca seçili sanal ekran |
| Sıkıştırma | VideoToolbox, donanım H.264 | Gerçek donanım kullanımı çalışma anında kontrol edilecek |
| Yerel taşıma | Network.framework, TLS/TCP | İlk tercih; gecikme ölçümüyle değerlendirilecek |
| Windows arayüzü | C# + WPF, .NET | Sonraki aşama için tercih; proje henüz oluşturulmadı |
| Windows bağlantısı | .NET SslStream | Eşleştirilmiş kimlik doğrulaması gerekli |
| Windows çözme/gösterim | Media Foundation + Direct3D/DXGI | Native interop deneyi gerekli; WPF tek başına decoder değildir |
| Anahtar saklama | Keychain / Windows korumalı depolama | Henüz uygulanmadı |

SwiftPM paketindeki macOS 13 alt sınırı sadece mevcut MenuBarExtra iskeletinin sınırıdır. Tam ürünün minimum macOS sürümü değildir. Sanal ekran, yakalama ve izin deneylerinden sonra gerçek destek matrisi yazılacak. Şu an yalnızca geliştirilen Mac hedeflenir; sürümler arası garanti verilmez.

## Veri yolu

```text
Mac sanal ekranı
  → ScreenCaptureKit görüntü tamponu
  → VideoToolbox donanım H.264 kodlayıcı
  → sınırlandırılmış gönderim kuyruğu
  → kimliği doğrulanmış TLS/TCP bağlantısı
  → Windows Media Foundation decoder
  → GPU üzerinde sunum
```

Görüntü yalnızca eşleştirme ve oturum yetkilendirmesi tamamlandıktan sonra bu yola girer. UI bu akışı yönetir; karelerin taşındığı katman olmaz. Ağ işlemleri olay güdümlü çalışır. Kaynakların sahibi oturumdur; bağlantı kapanınca ilgili işler iptal edilir.

Swift tarafında ekran, yakalama, encoder ve bağlantı kodu ihtiyaç oldukça ayrı dosyalara ayrılır. Objective-C köprüsü gerekirse yalnızca sanal ekran sınırında eklenir. Baştan boş klasörler, arayüzler ve paketler oluşturulmaz.

## Yaşam döngüsü

Planlanan akış: beklemede → eşleştirme/kimlik doğrulama → ekran oluşturma → yakalama/kodlama → aktarım → durdurma → beklemede.

Eşleştirme kurulumu sanal ekrana ihtiyaç duymamalı. Başlatma işleminin herhangi bir adımı başarısız olursa o ana kadar alınan kaynaklar geri bırakılır. Oturum durdurma tekrarlı çağrıldığında da güvenli olmalıdır.

Kopmada yakalama durdurulur, encoder bitirilir, bağlantı/kuyruklar temizlenir ve sanal ekran kaldırılır. macOS'un pencereleri görünür ekrana geri yerleştirme davranışı deneyle doğrulanacak; her uygulamanın pencere konumunu otomatik düzeltebildiğimiz varsayılmayacak. Çökme ve yeniden başlatma da ayrıca sınanacak.

## Bilinçli sınırlamalar

- CGVirtualDisplay, Apple sistemine ait olsa da public ve destek garantili API değildir. Tam ürün için ana teknik geçiş koşuludur. App Store bu aşamada hedeflenmez.
- TLS/TCP basit bir başlangıçtır; paket kaybında yeniden iletim nedeniyle gecikme birikebilir. QUIC/UDP ilk sürüme eklenmez; taşıma değişikliği ölçüm gerektirir.
- H.264, yazı ve renkli ince kenarlarda sıkıştırma bozulması oluşturabilir. Gerçek terminal/editör görüntüsüyle netlik ölçülür. Retina ölçeklendirme işlenecek piksel sayısını artırabilir.
- Windows'taki donanım decoder ve GPU sunumu ayrıca doğrulanmadan tüm maliyetin Windows'a aktarıldığı söylenmez. Mac yine ikinci masaüstünü işler.
