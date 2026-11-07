# İlk video aktarımı — 0.1.4

Mac tarafında ScreenCaptureKit → donanım-required VideoToolbox H.264 → karşılıklı TLS, Windows tarafında sınır kontrollü ayrıştırma → Media Foundation → Direct3D 11 native pencere yolu eklendi. İlk profil 1920 × 1080, SDR/Rec.709 video-range, 30 FPS üst sınırı, 12 Mbit/s hedef, ses kapalı ve 30 saniye üst sınırıdır. Bu bir geliştirme deneyi; sürekli/günlük kullanım veya ölçülmüş enerji/gecikme kabulü değildir.

## Çalıştırma

İki taraftaki 0.1.3 kalıcı eşleştirme korunur. Windows'ta “Görüntü alıcısını başlat” seçilir; “TLS deneyi başlat” eski dört bayt tanılamasıdır ve video kabul etmez. Mac kontrol penceresinde Windows'un güncel özel IPv4'ü girilir ve “Görüntü gönder (30 sn)” seçilir. Mac önce kendi istemci kimliğiyle kayıtlı Windows kimliğini doğrular; Windows decoder'ı hazırlayıp video profilini kabul ettikten sonra sanal ekran/yakalama başlatılır. Var olan MacBridge sanal ekranı seçildiyse içeriği gönderilir. Aktarım sonunda veya durdurmada sanal ekran kaldırılır. Bağlantı kendiliğinden yeniden kurulmaz.

Windows'ta görüntü ana penceredeki native alanda görünür; F11/Esc kodu korunur; yeni video alanıyla fiziksel kontrol bekliyor. Gelen/gösterilen sayaçları saniyede en fazla bir kez güncellenir; bitince native alan temizlenir. GPU/device/decoder hatası açık hata olarak gösterilir. Donanım D3D11 cihazı ve NV12 DXGI yüzeyleri gerekir; WARP, CPU bitmap veya yazılım renderer fallback'i yoktur. Bu yapılandırma tek başına gerçek GPU decoder kullanımının ölçüm kanıtı değildir. Sürücüde gerçek görüntü, renk/netlik ve Video Decode yükü ayrıca kontrol edilir.

### Windows derleme gereksinimi

Native bölüm yalnızca Microsoft Windows SDK ve MSVC kullanır; üçüncü taraf runtime paketi eklenmedi. Kaynaktan derleme için .NET 10 x64 yanında Visual Studio/Build Tools'un **Desktop development with C++** iş yükü ve Windows SDK gerekir. `dotnet run` native projeyi `vswhere` ile bulunan MSBuild üzerinden derler. C++ CRT statik bağlanır; ayrı VC runtime kurulumu eklenmez.

```powershell
git pull --ff-only
dotnet run --project windows/MacBridge.Receiver.csproj -c Release
```

C++ derleme araçlarını kurmak istemeyen cihazda Windows CI'nın **MacBridge-Receiver-win-x64** artifact'inin tamamı çıkarılıp EXE açılabilir; .NET 10 Desktop Runtime yine gerekir. Actions işi yalnızca elle başlatılır, salt-okuma repo izni kullanır, 10 dakika ile sınırlıdır ve paket 7 gün saklanır. Kaynak, sertifika veya özel anahtar taşıyan self-hosted runner eklenmez. CI çıktısı imzalı/notarize dağıtım sürümü değildir. Mac'teki .NET çapraz derlemesi native DLL üretmez; çalışır Windows paketi olarak sunulmaz.

## Tel sözleşmesi

Tüm alanlar network byte order (big-endian), bütün mesajlar doğrulanmış aynı mTLS bağlantısının içindedir. Yeni kriptografik protokol yoktur. TLS/resumption/pin kuralları [eşleştirme kaydıyla](pairing.md) aynıdır.

- 16 bayt başlangıç: `MBV1`, uint16 genişlik 1920, uint16 yükseklik 1080, uint8 FPS 30, uint8 codec 1 (Annex B H.264), 6 sıfır reserved bayt. Başka profil reddedilir.
- Alıcı decoder hazır olduğunda dört bayt `MBV1` verir. Mac bu cevap ve başarılı sertifika doğrulaması olmadan yakalama başlatmaz.
- Her access unit: 32 bayt başlık. `MBF1`, uint32 gövde uzunluğu, uint64 sıra (0'dan), uint64 ilk kareye göre mikrosaniye, uint8 key bayrağı (0/1), 7 sıfır reserved bayt. Gövde 5 bayt–2 MiB. Zaman ilk karede 0, sonra kesin artan ve en fazla 120 milyon mikrosaniye olmalıdır. Süreli ürün deneyi ayrıca 30 saniyedir.
- Gövde dört bayt start-code ile başlayan Annex B NAL birimleridir. Mac, VideoToolbox'ın dört bayt AVCC uzunluklarını dönüştürür; her IDR önüne SPS/PPS koyar. Alıcı NAL sayısını 1024 ile sınırlar; desteklenmeyen tip, eksik SPS/PPS/IDR, reserved alan, sıra/zaman ve eksik gövde reddedilir. Uzunluk doğrulanmadan gövde tahsis edilmez.
- Decoder her access unit'i işledikten sonra `MBA1` + uint64 sıra (12 bayt) onayı verir. Bu, o kareyi ekranda fiziksel olarak görme/ekran gecikmesi kanıtı değildir; decoder girdisinin işlendiğini belirtir.
- EOF yalnızca kare sınırında normaldir; yarım başlık/gövde başarısızdır. Sürekli oturum/yeniden bağlantı/format değişimi yoktur.

## Optimizasyon ve duruş

Mac tek kredi kullanır: aynı anda yalnızca bir kodlanmakta/onay bekleyen kare rezervasyonu vardır. Kredi doluyken yalnızca en güncel ham CVPixelBuffer ayrı tek alanda tutulur; daha eski bekleyen ham kare üzerine yazılır. Decoder onayında yalnızca bu alan doluysa en fazla bir media işi planlanır. Böylece son statik değişiklik de kredi boşalınca kodlanabilir. Bağımlı kodlanmış H.264 kareleri rastgele atılmaz; başlıklarda sıra deliği oluşmaz. Uygulama TCP'ye sınırsız kare teslim etmez. Kodlanmış gövde en fazla 2 MiB, geçici dönüştürme kopyaları da bu sınır içindedir. Bu, ScreenCaptureKit/VideoToolbox/OS/GPU tamponları dahil toplam bellek bütçesi değildir.

İlk decoder ısınması için kare onayı en fazla 2 saniye; sonraki karelerde 250 ms üst sınırı vardır. Tek DispatchSourceTimer yeniden zamanlanır; kare başına Task veya sürekli ağ polling'i yoktur. Bu mühendislik sınırları henüz Windows/Wi-Fi kabul ölçümüyle seçilmiş ürün değerleri değildir; önceki 100 ms önerisinin uygulanmış kabulü olarak sunulmaz.

Windows'ta bir ağ okuyucu ve bir MTA decoder thread'i vardır. İki elemanlı bounded channel savunma sınırıdır; uyumlu tek kredili Mac normalde birden çok bekleyen kare göndermez. Kuyruk yaşı 250 ms'yi geçerse oturum kapanır. Decoder thread'inde COM/MF/D3D kaynakları oluşturulup aynı thread'de bırakılır. Piksel verisi WPF binding/WriteableBitmap/Dispatcher üzerinden geçmez; GPU NV12 yüzeyi video processor ile BGRA swap chain'e çizilir. Gösterim yetişmezse yalnızca çözülmüş görüntünün sunumu atlanabilir; kodlanmış bağımlı kare atılmaz.

Kilit/uyku/ekran değişikliği kapısında yeni capture girdisi durur ve bağlantı kapatılır. Ağ/decoder hatası aktif deneyin mevcut en fazla saniyelik monitor kontrolünde ortak temizlemeye gider. Normal sürede son decoder onayı beklenip bağlantı kapanır; kullanıcı/sistem durdurmasında beklenmez. Windows'ta 5 saniyelik başlangıç okuması, 35 saniyelik video oturumu, kullanıcı dinleyicisinde 15 dakika/16 bağlantı sınırı korunur. Native GPU/sürücü API'sinin işletim sistemi içinde takılmasına kesin zaman sınırı garantisi verilmez.

Sürekli kullanım, otomatik bitrate, 60 FPS video, minimize/occlusion halinde aktarımı askıya alma, yeniden bağlantı, ayrı geliştirici süreçleri arasında eşleştirme iptalinin eşgüdümü, gerçek uyku ve tam enerji kabulü sonraki işlerdir. Yerel fixture testi çizim maliyetini de içerir; ürün CPU/pil kazancı sayılmaz.

## Doğrulama kaydı

Aşağıdaki sonuçlar tamamlandıkça yazılır; derleme gerçek Windows görüntüsü yerine geçmez.

- .NET çerçeve testleri: parçalı okuma, temiz/yarım EOF, büyük uzunluk, sıra/zaman/reserved sınırları ve SPS/PPS/IDR reddi geçti.
- Swift Release ve Windows .NET win-x64 çapraz derleme geçti. İlk native CI eski v100 varsayılanında durdu; kurulu VS 2022/v143 veya VS 2026/v145 seçimi eklendi. Windows CI ff198d0 için protokol, MSVC native DLL, WPF publish ve DLL yükleme/geçersiz pencere testi geçti. Son sürümün CI sonucu aşağıya kaydedilir; gerçek GPU cihazı kontrolü hâlâ bekliyor.
- İmzalı Mac ile sentetik görüntü → donanım H.264 → mTLS → .NET ayrıştırıcı 5 saniyelik koşuda 142 kodlanan/142 onaylanan kare verdi. Yanlış onay, onay vermeyen alıcı, kopma ve yanlış hazır cevabı beklendiği gibi başarısız oldu; beş koşunun tamamında sanal ekran kaldırıldı. Yanlış hazır cevabında sıfır kare kodlandı. Bu alıcı gerçek Windows decoder değildir.

## Teknik dayanaklar — 6 Kasım 2026

- [Apple H.264 parametre seti](https://developer.apple.com/documentation/coremedia/cmvideoformatdescriptiongeth264parametersetatindex(_:parametersetindex:parametersetpointerout:parametersetsizeout:parametersetcountout:nalunitheaderlengthout:)): resmi Markdown/DocC okundu; parametre pointer'ı format description tutulduğu sürece geçerlidir. Aynı callback içinde bounded Data'ya kopyalanır; mevcut macOS 14 hedefi yükseltilmedi.
- [Microsoft H.264 decoder](https://learn.microsoft.com/en-us/windows/win32/medfound/h-264-video-decoder): Annex B + SPS/PPS girdisi, input-before-output ve stream-change sözleşmesi. Main/4:2:0 profil, NV12 ve boyut sınırlaması seçildi.
- [D3D11 decoding](https://learn.microsoft.com/en-us/windows/win32/medfound/supporting-direct3d-11-video-decoding-in-media-foundation) ve [D3D manager mesajı](https://learn.microsoft.com/en-us/windows/win32/medfound/mft-message-set-d3d-manager): D3D11-aware MFT'ye device manager verilir; CPU fallback müzakeresi yapılmaz.
- [ProcessOutput](https://learn.microsoft.com/en-us/windows/win32/api/mftransform/nf-mftransform-imftransform-processoutput): output sample ve event referansları hata/format değişimi dahil ComPtr ile bırakılır; çıktı döngüsü sınırlıdır.
- [AVDecVideoAcceleration_H264](https://learn.microsoft.com/en-us/windows/win32/codecapi/avdecvideoacceleration-h264-property): bu property IMFTransform yolunda etkili değildir; donanım kanıtı olarak kullanılmadı. GPU manager + DXGI yüzeyi yolu istenir, gerçek cihaz ölçümü açık kalır.

Mac tam doğrulaması: MACBRIDGE_MEDIA_TEST=1 ve MACBRIDGE_DISPLAY_TEST=1 ile 23 test/8 suite geçti; donanım 30/60 yerel kodlama, bozuk AVCC uzunluğunun reddi, negatif timestamp, 20 oluşturma/kaldırma döngüsü ve yansıtma sonrası yeniden başlatma dahil. İlk koşuda kapanış task’ı bitmeden isBusy’nin açılması görüldü; bayrak dış cleanup tamamlanmasına taşındı ve tam koşu yeniden geçti. Bu kare sayıları eş koşullu performans karşılaştırması değildir. [HIG Buttons](https://developer.apple.com/design/human-interface-guidelines/buttons) resmi Markdown okundu; aktarım eylemleri native ve açık metinle sunuldu.

Normal Mac arayüzünde bağlantı/aktarım sırasında eşleştirme düzenleme kapalıdır; önce aktarım durdurulmalıdır. Windows da dinleyici açıkken eşleştirmeyi değiştirmez. Ayrı CLI geliştirme süreçleri üretim çoklu oturum modeli değildir.

Son yerel sentetik koşu: 5 saniye normal alıcıda 144 kodlanan/144 onay, 80 ms gecikmeli onay veren alıcıyla 4 saniyede 46/46. Yanlış onay, tıkanma, kopma ve yanlış hazır cevabı reddedildi; altı koşuda da sanal ekran kaldırıldı. Tek ham alan eklendikten sonra donanım/pause/AVCC testlerinin dördü tekrar geçti. Bu sayılar gerçek Windows video/enerji performansı değildir.

[Apple TCP noDelay](https://developer.apple.com/documentation/network/nwprotocoltcp/options/nodelay) resmi Markdown/DocC okundu (macOS 10.14+). Küçük decoder onaylarında Nagle gecikmesini önlemek için her iki uçta TCP_NODELAY açıldı. [SwiftUI Button](https://developer.apple.com/documentation/swiftui/button) ve HIG Buttons okundu; mevcut macOS 14 alt sınırı korunuyor.

## Son Windows paketi ve arayüz kontrolü — 7 Kasım 2026

4527d4c kaynak sürümü için [Windows build koşusu](https://github.com/osmanozbk/MacBridge/actions/runs/42286955797) başarıyla tamamlandı: protokol sınır testleri, MSVC native DLL, WPF Release publish ve DLL yükleme/geçersiz pencere reddi geçti. [Hazır Windows artifact’i](https://github.com/osmanozbk/MacBridge/actions/runs/42286955797/artifacts/13537593494) native DLL dahil altı dosya içerir; 7 günlük saklama süresi vardır. Tüm dosyalar birlikte çıkarılmalıdır. .NET 10 Desktop Runtime gerekir; çalıştırmak için C++ geliştirme iş yükü gerekmez.

Aynı artifact yerelde build/MacBridge.Receiver-0.1.4-win-x64.zip olarak paketlendi. Gerekli dosyalar, native DLL ve EXE’nin PE x64 mimarisi ve ZIP bütünlüğü doğrulandı. Native Windows kodu bu sürümden sonra değiştirilmedi; kalan commit yalnızca belgeler ve Mac’in giriş açıklamasıdır.

Mac kontrol penceresinde kayıtlı eşleştirme, video alanı, geçersiz IPv4 hata görünümü ve kapalı sanal ekran görsel/AX kontrolüyle incelendi; Release imza doğrulaması geçti. İlk kayıt anında Windows GUI/video akışı fiziksel cihazda henüz denenmemişti; aşağıdaki gerçek cihaz sonucu bu kaydı günceller. Renk/netlik, GPU kullanım ölçümü ve F11/Esc’nin video alanıyla davranışı ayrı kabul gerektirir. CI başarısı bu kontrollerin yerine geçmez. İlk fiziksel deneyde Windows alıcısı başlatıldıktan sonra Mac yalnızca kendi sentetik sanal ekranını 10 saniye gönderecek.

## İlk gerçek Mac → Windows görüntüsü — 7 Kasım 2026

Kullanıcı Windows’ta görüntü alıcısını başlattığını bildirdi. Mac’in imzalı uygulaması kayıtlı eşleştirmeyle 192.168.1.15:54433 hedefinde `--stream-paired --seconds=10` çalıştırdı. Yalnızca uygulamaya ait hareketli sentetik pencere yeni sanal ekranda üretildi; fiziksel ana ekran veya kullanıcı pencereleri seçilmedi. JSON sonucu passed=true, encodedFrames=254, acknowledgedFrames=254, restoredDisplay=true verdi; stderr boştu.

Kullanıcı siyah zemindeki hareketli beyaz çubuğu ve MacBridge test yazısını gördüğünü “evet” yanıtıyla doğruladı. Böylece gerçek ağ, mTLS, H.264 çözme ve native gösterim yolu için ilk kısa görsel kabul alındı. Kullanıcı Gelen/Gösterilen sayılarını ayrıca paylaşmadı; 254 değeri Windows’un decoder girdisi onay sayısıdır, fiziksel gösterilen kare sayısı olarak kaydedilmedi.

Test sonunda Mac sanal ekranı kaldırıldı. Bu koşu sabit 30 FPS, uçtan uca gecikme, uzun süre kararlılık, renk/metin netliği veya enerji/pil kabulü değildir. Windows GPU modeli, OS/sürücü sürümü ve decoder GPU kullanım sayaçları henüz kaydedilmedi; hangi Windows çalıştırma yönteminin kullanıldığı varsayılmadı. Gerçek Mac uygulama penceresi taşıma ve sürekli kullanım ayrı kontrol edilecek.

Güncel 0.1.5: yukarıdaki 30 FPS profil/tel açıklaması ilk sürümün tarihçesidir. 30/60 kabulü, 60 varsayılanı ve gerçek tam ekran yerleşimi için [fullscreen-60fps.md](fullscreen-60fps.md) geçerlidir. Kimlik ve paket gövdesi/onay formatı değişmedi.
