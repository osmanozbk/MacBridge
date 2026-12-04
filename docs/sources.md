> Bu belge ilk geliştirme ve kaynak okuma tarihçesidir. Güncel özellikler için [README](../README.md), imzalama için [0.1.9 paket kaydı](installation-release.md) esas alınır.

# Teknik dayanaklar ve doğrulama — 6 Kasım 2026

Kaynaklar API sözleşmesini, testler ise bu cihazdaki uygulama davranışını destekler. Birinin varlığı diğerini kanıtlamaz. Geçerli minimum derleme hedefi macOS 14; yerel doğrulama macOS 27.2/Xcode 27.2 üzerinde yapıldı. Daha eski sistemler için destek matrisi henüz yoktur.

| Kaynak | Okunan bilgi / proje kararı | Doğrulama sınırı |
| --- | --- | --- |
| [MenuBarExtra](https://developer.apple.com/documentation/swiftui/menubarextra) ve [HIG menü çubuğu](https://developer.apple.com/design/human-interface-guidelines/the-menu-bar) | Küçük native menü ve SF Symbol; menüye erişim tek yol olmamalı | Kontrol penceresi de eklendi, açılış/sonuç görsel olarak incelendi |
| [SwiftUI Window](https://developer.apple.com/documentation/swiftui/window) | Tek kontrol penceresi ve openWindow ile öne getirme; macOS 13+ | Proje hedefi Observation nedeniyle 14.0 olarak korundu |
| [ScreenCaptureKit örneği](https://developer.apple.com/documentation/screencapturekit/capturing-screen-content-in-macos) | Ekran kimliğiyle filtre ve frame metadata complete kontrolü | Örnek 15+; kullandığımız SDR API'ler 14 hedefinde derlenip bu cihazda çalıştı |
| [SCStreamConfiguration](https://developer.apple.com/documentation/screencapturekit/scstreamconfiguration) ve [queueDepth](https://developer.apple.com/documentation/screencapturekit/scstreamconfiguration/queuedepth) | NV12, 1080p, queueDepth 3, ses kapalı | Gerçek 30/60 hedefli akış çalıştı; HDR/diğer OS sürümleri test edilmedi |
| [ScreenCaptureKit WWDC22](https://developer.apple.com/videos/play/wwdc2022/10155/) | GPU-backed tamponlar ve yüzey ömrü | Gereksiz kopyalar önlendi; tüm sistemde sıfır kopya ispatlanmadı |
| [VideoToolbox](https://developer.apple.com/documentation/videotoolbox) ve [düşük gecikme açıklaması](https://developer.apple.com/videos/play/wwdc2021/10158/) | Doğrudan H.264 oturumu, frame reordering kapalı | Donanım-required gerçek/sentetik kodlama başarılı; uçtan uca gecikme henüz ölçülmedi |
| [Hardware-required sözleşmesi](https://developer.apple.com/documentation/videotoolbox/kvtvideoencoderspecification_requirehardwareacceleratedvideoencoder) | Donanım yoksa oluşturma başarısız olmalı; yazılıma fallback yok | Opsiyonel UsingHardware raporu bu düşük gecikmeli encoder'da desteklenmedi; sözleşme ve başarı ayrı açıklandı |
| [VTSessionCopyProperty](https://developer.apple.com/documentation/videotoolbox/vtsessioncopyproperty(_:key:allocator:valueout:)) | CF Copy sonucunun sahipliği ve release gereksinimi | Unmanaged.takeRetainedValue ile bırakılıyor |
| [NSWorkspace.willSleepNotification](https://developer.apple.com/documentation/appkit/nsworkspace/willsleepnotification) | NSWorkspace.shared.notificationCenter üzerinden gözlem; bildirimde yeni kare kabulünü kapat | Süreç içi bildirim testi gerçek donanım uykusu değildir |
| [Ekran değişikliği bildirimi](https://developer.apple.com/documentation/appkit/nsapplication/didchangescreenparametersnotification) | Kullanıcı/programatik ekran yapılandırmasını olay güdümlü izleme | Yalnızca kendi sanal ekranımızda 1280 × 720 değişikliği sınandı |
| [Dispatch workItem autorelease](https://developer.apple.com/documentation/dispatch/dispatchqueue/autoreleasefrequency/workitem) | Media kuyruğunda her iş sonunda autorelease havuzunu boşalt | Bellek sızıntısızlık garantisi değildir; RSS ayrıca ölçülür |
| [ProcessInfo.thermalState](https://developer.apple.com/documentation/foundation/processinfo/thermalstate-swift.property) | Aktif doğrulamada düşük sıklıkta termal durumu kaydetme | Watt, sıcaklık derecesi veya uygulamaya özgü enerji ölçümü değildir |
| [WPF overview](https://learn.microsoft.com/en-us/dotnet/desktop/wpf/overview/) | Windows-only alıcı kabuğu için gelecekteki tercih | Windows projesi henüz yok; macOS testi Windows doğrulaması değildir |

Apple Markdown/DocC metinleri bu çalışmada resmi indirme script'iyle alınarak okundu; depoya bütün belgeler kopyalanmadı. İlk ağ/Markdown erişim hataları sonraki resmi fetch ile giderildi. VideoToolbox buffer ömrü, artan PTS, senkron/asenkron callback ve CompleteFrames sözleşmeleri ayrıca kurulu SDK başlıklarından okundu.

CGVirtualDisplay için Apple public sözleşmesi yoktur. Yerel Objective-C runtime sınıf/seçici/type encoding çıktıları incelendi ve köprü bu imzaları kontrol ediyor. [Chromium'un kendi test kaynağı](https://chromium.googlesource.com/chromium/src/+/HEAD/ui/display/mac/test/virtual_display_util_mac.mm) davranış araştırmasında yardımcı birincil uygulama kaynağı olarak okundu; kütüphane veya uygulama kodu projeye alınmadı. Asıl uyumluluk dayanağı bu cihazdaki 20 döngü ve gerçek ekran deneyidir; Apple sürüm desteği garantisi yoktur.

Public CoreGraphics ekran listesi/yapılandırması ve kCGConfigureForAppOnly kurulu SDK'dan kontrol edildi. Yerel ekran listesi bazen stale kaldığından yalnızca geçişte sınırlı boş yapılandırmayla eşitleme yapıldı; kalıcı ekran düzeni yazılmadı. System Settings'te genişletilmiş 1080p ve kaldırma görsel olarak doğrulandı.

İmza için mevcut yerel Apple Development kimliği kullanıldı. Yerel codesign designated requirement çıktısında identifier + Apple certificate chain/CN görüldü; aynı kimlikle yeniden derleme sonrası izin korundu. Apple TN2206 sayfasına web erişimi başarısız oldu; bu nedenle o sayfanın güncel metninin doğrulandığı iddia edilmez. Özel anahtar/sertifika depoya veya başka servise aktarılmadı.

Güncel sonuçlar: 13 test geçti; gerçek 30/60 profilleri ve normal arayüz akışı çalıştı; Release ve yerel imza doğrulaması başarılı. Ayrıntılı ölçüm/sınırlar [medya kaydında](capture-validation.md), sanal ekran tarihçesi [ekran kaydında](virtual-display-validation.md). Süreç içi bildirim, gerçek sanal ekran modu değişimi, SIGKILL ekran temizliği ve karışık 30 dakika CPU/RSS koşusu [kararlılık kaydında](stability-validation.md). Sürekli hareketli uzun test, enerji, sabit 60 FPS, gerçek kilitte tam durma/uyku, farklı çökme türleri ve Windows testleri açık kalıyor.


Sonraki yaşam döngüsü çalışmasında 17 test, gerçek kullanıcı kilidinde ekran/yakalama temizliği ve kilit sonrası normal arayüzden yeniden başlatma geçti. Kilit bildirimi adlarının destek garantisi ve kaçırılmış olay sınırı [yaşam döngüsü kaydında](session-lifecycle.md) açıklanmıştır; uyku/uyanma ve TCC geri çekme henüz gerçek cihazda doğrulanmadı.

Güncel 0.1.3 eşleştirme kararları, Security/SwiftUI/Microsoft kaynakları ve gerçek test sınırları: [pairing.md](pairing.md). Önceki WPF yok/gerçek TLS yapılmadı ifadeleri ilk geliştirme tarihçesidir.

0.1.4 video hattı için okunan Apple H.264 parametre seti, HIG Buttons ve Microsoft Annex B/MFT output/D3D11 manager kaynakları ve kararlar: [video-stream.md](video-stream.md). Build SDK/hedef değişmedi; Windows native kodu ayrıca MSVC ile doğrulanır.
