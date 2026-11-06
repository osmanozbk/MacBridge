# Kaynaklar, kararlar ve doğrulama

Kontrol tarihi: 6 Kasım 2026. Resmi kaynaklar teknik dayanak, proje tercihleri ise yerel karardır. Kaynakların varlığı özelliklerin uygulandığını veya bu cihazda ölçüldüğünü göstermez.

## İncelenen resmi kaynaklar

| Kaynak | İlgili bilgi | Projedeki karar / sınır |
| --- | --- | --- |
| [ScreenCaptureKit, WWDC22](https://developer.apple.com/videos/play/wwdc2022/10155/) | GPU destekli tamponlar, yapılandırılabilir yakalama ve yüzey yaşam süresi | Kopya/tampon maliyetini düşük tut; gerçek akış henüz yok |
| [VideoToolbox düşük gecikme, WWDC21](https://developer.apple.com/videos/play/wwdc2021/10158/) | Donanım H.264 ve gecikmeye yönelik kodlama yolu | Donanım kullanımı çalışma anında doğrulanacak; belirli tasarruf garantisi yok |
| [MenuBarExtra](https://developer.apple.com/documentation/swiftui/menubarextra) | Küçük menü çubuğu uygulaması API'si | SwiftUI iskeleti; yerel SDK derlemesiyle API kontrolü |
| [WPF overview](https://learn.microsoft.com/en-us/dotnet/desktop/wpf/overview/) | WPF yalnızca Windows'ta çalışır | Sonraki aşama için WPF tercihi; Mac kontrolü Windows testi yerine geçmez |

Apple belge indirme script'i DNS kısıtı nedeniyle çalışmadı. Video transkriptleri ve Microsoft sayfası resmi web aracıyla okundu. MenuBarExtra aramasında API bilgisi görüldü, tam Markdown belgesi web aracı tarafından içerik türü nedeniyle okunamadı. HIG menü sayfasının tam metni de alınamadı; güncel HIG uyumu kapsamlı doğrulanmış sayılmaz. API kullanılabilirliği yerel derleyiciyle ayrıca sınanır.

## Uygulama öncesi yeniden doğrulanacak konular

- CGVirtualDisplay için public API sözleşmesi yoktur. Mevcut sürümde symbol/bridge, yaşam döngüsü ve destek matrisi deneyle doğrulanacak. Önceki konuşmada geçen BetterDisplay/SimpleDisplay kodları bu projeye alınmadı.
- ScreenCaptureKit frame metadata, idle davranışı, queueDepth üst sınırı, imleç yakalama ve izin API'leri uygulanmadan önce ilgili güncel resmi sembol belgeleri okunacak.
- VideoToolbox donanım zorunluluğu, düşük gecikme ve piksel biçimi desteği kurulu SDK ve çalışma anında kontrol edilecek.
- Network.framework/SslStream TLS kimlik doğrulaması, pinning ve iki uçlu kimlik yönetimi henüz uygulanmadı; güvenli çalıştığı varsayılmıyor.
- Media Foundation decoder/D3D sunum entegrasyonu ve gerçek Windows GPU desteği deney gerektiriyor.
- Uygulama imzası, izin açıklamaları ve dağıtım gereksinimleri gerçek app target/OS kararıyla tamamlanacak.

## Başlangıç doğrulaması

- `sh scripts/build-macos.sh`: Release derlemesi başarılı; `build/MacBridge.app` oluşturuldu ve yerel ad-hoc imzalandı. İlk sandbox denemesi standart Swift önbellek dizinlerine erişemedi; aynı komut izinli yürütmeyle tamamlandı. Bu sorun uygulama kaynak kodunda bir derleme hatası değildi.
- `sh -n scripts/build-macos.sh`: shell sözdizimi kontrolü geçti.
- İlk iskelette dosya biçimleri ve yerel Markdown bağlantıları kontrol edildi. Windows kaynakları kapsam daraltılırken kaldırıldı; güncel dosya kontrolü ayrıca tekrarlandı.
- Mac uygulaması görsel olarak açılıp incelenmedi; VoiceOver ve açık/koyu görünüm doğrulanmadı.
- Windows projesi sonraki aşamaya bırakıldı; şu an Windows kaynakları, derlemesi veya çalıştırması yoktur.
- Sanal ekran, video pipeline, ağ güvenliği ve enerji/RAM/CPU ölçümleri henüz uygulanmadı veya denenmedi.
