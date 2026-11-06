# Mimari ve kapsam

Durum: Mac sanal ekran oluşturma/kaldırma ve genişletilmiş masaüstü yapılandırması uygulandı. Aktarım mimarisi planlıdır; henüz ekran yakalama veya ağ kodu yoktur.

## Kullanım

Mac'te ikinci masaüstü alanı oluşturulur. Kullanıcı pencereyi bu alana taşır. İkinci masaüstünün görüntüsü Windows monitöründe gösterilir. Windows uygulaması Mac uygulamalarını çalıştırmaz. Giriş Mac'in kendi klavye ve trackpad'iyle gerçekleşir.

İlk sürüm tek Mac, tek eşleştirilmiş Windows, tek sanal ekran ve aynı yerel ağ içindir. İnternet üzerinden erişim, ses aktarımı, dosya/clipboard paylaşımı, Windows'tan giriş enjeksiyonu, HDR ve çoklu alıcı kapsam dışıdır.

## Teknoloji kararları

| Sorumluluk | Tercih | Durum / sınır |
| --- | --- | --- |
| Mac arayüzü | Swift + SwiftUI, MenuBarExtra | Başlangıç kodu var |
| Sanal monitör | CoreGraphics içindeki CGVirtualDisplay | Ayrı Objective-C köprüsü uygulandı; 20 döngülü yerel deney geçti |
| Görüntü yakalama | ScreenCaptureKit | Yalnızca seçili sanal ekran |
| Sıkıştırma | VideoToolbox, donanım H.264 | Gerçek donanım kullanımı çalışma anında kontrol edilecek |
| Yerel taşıma | Network.framework, TLS/TCP | İlk tercih; gecikme ölçümüyle değerlendirilecek |
| Windows arayüzü | C# + WPF, .NET | Sonraki aşama için tercih; proje henüz oluşturulmadı |
| Windows bağlantısı | .NET SslStream | Eşleştirilmiş kimlik doğrulaması gerekli |
| Windows çözme/gösterim | Media Foundation + Direct3D/DXGI | Native interop deneyi gerekli; WPF tek başına decoder değildir |
| Anahtar saklama | Keychain / Windows korumalı depolama | Henüz uygulanmadı |

SwiftPM ve Info.plist alt sınırı macOS 14 olarak birlikte güncellendi: oturum durumu için Observation kullanılıyor. İlk iskeletteki macOS 13 desteği korunmuyor. Gerçek sanal ekran testi bu makinenin macOS 27.2 grafik oturumunda geçti; bu sonuç macOS 14–26 uyumluluk doğrulaması değildir. Full ürün desteği yakalama ve izin deneyleri sonrası belirlenecek.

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

Swift tarafında AppDelegate uygulama ömrünü, DisplaySession sanal ekran oturumunu, StatusMenu arayüzü yönetir. Private sistem seçicileri VirtualDisplayBridge hedefinde tutulur; sınıflar dinamik bulunur, kullanılan metotların ABI imzaları kontrol edilir. Bu kontrol private API desteği garantisi değildir. Yakalama/encoder/bağlantı dosyaları henüz yoktur.

## Yaşam döngüsü

Mevcut yerel deney: beklemede → oluşturma → hazır olmasını doğrulama → genişletilmiş masaüstü → kaldırma → beklemede. Geçişlerde sınırlı yeniden deneme yapılır; boşta polling çalışmaz. Ekran listesi eski kalırsa boş public CoreGraphics yapılandırmasıyla eşitlenir. Ekran düzeni yalnızca uygulama ömrü için ayarlanır; kalıcı düzen kaydedilmez.

Aktarım eklendiğinde planlanan akış: beklemede → eşleştirme/kimlik doğrulama → ekran oluşturma → yakalama/kodlama → aktarım → durdurma → beklemede. Şimdiki yerel ekran deneyi bu gelecekteki yetkilendirme şartını kaldırmaz.

Eşleştirme kurulumu sanal ekrana ihtiyaç duymamalı. Başlatma işleminin herhangi bir adımı başarısız olursa o ana kadar alınan kaynaklar geri bırakılır. Oturum durdurma tekrarlı çağrıldığında da güvenli olmalıdır.

Kopmada yakalama durdurulur, encoder bitirilir, bağlantı/kuyruklar temizlenir ve sanal ekran kaldırılır. macOS'un pencereleri görünür ekrana geri yerleştirme davranışı deneyle doğrulanacak; her uygulamanın pencere konumunu otomatik düzeltebildiğimiz varsayılmayacak. Çökme ve yeniden başlatma da ayrıca sınanacak.

## Bilinçli sınırlamalar

- CGVirtualDisplay, Apple sistemine ait olsa da public ve destek garantili API değildir. Tam ürün için ana teknik geçiş koşuludur. App Store bu aşamada hedeflenmez.
- TLS/TCP basit bir başlangıçtır; paket kaybında yeniden iletim nedeniyle gecikme birikebilir. QUIC/UDP ilk sürüme eklenmez; taşıma değişikliği ölçüm gerektirir.
- H.264, yazı ve renkli ince kenarlarda sıkıştırma bozulması oluşturabilir. Gerçek terminal/editör görüntüsüyle netlik ölçülür. Retina ölçeklendirme işlenecek piksel sayısını artırabilir.
- Windows'taki donanım decoder ve GPU sunumu ayrıca doğrulanmadan tüm maliyetin Windows'a aktarıldığı söylenmez. Mac yine ikinci masaüstünü işler.
