# İlk video aktarımı — 0.1.4

Mac tarafında ScreenCaptureKit → donanım-required VideoToolbox H.264 → karşılıklı TLS, Windows tarafında sınır kontrollü ayrıştırma → Media Foundation → Direct3D 11 native pencere yolu eklendi. İlk profil 1920 × 1080, SDR/Rec.709 video-range, 30 FPS üst sınırı, 12 Mbit/s hedef, ses kapalı ve 30 saniye üst sınırıdır. Bu bir geliştirme deneyi; sürekli/günlük kullanım veya ölçülmüş enerji/gecikme kabulü değildir.

## Çalıştırma

İki taraftaki 0.1.3 kalıcı eşleştirme korunur. Windows'ta “Görüntü alıcısını başlat” seçilir; “TLS deneyi başlat” eski dört bayt tanılamasıdır ve video kabul etmez. Mac kontrol penceresinde Windows'un güncel özel IPv4'ü girilir ve “Görüntü gönder (30 sn)” seçilir. Mac önce kendi istemci kimliğiyle kayıtlı Windows kimliğini doğrular; Windows decoder'ı hazırlayıp video profilini kabul ettikten sonra sanal ekran/yakalama başlatılır. Var olan MacBridge sanal ekranı seçildiyse içeriği gönderilir. Aktarım sonunda veya durdurmada sanal ekran kaldırılır. Bağlantı kendiliğinden yeniden kurulmaz.

Windows'ta görüntü ana penceredeki native alanda görünür; F11/Esc korunur. Gelen/gösterilen sayaçları saniyede en fazla bir kez güncellenir; bitince native alan temizlenir. GPU/device/decoder hatası açık hata olarak gösterilir. Donanım D3D11 cihazı ve NV12 DXGI yüzeyleri gerekir; WARP, CPU bitmap veya yazılım renderer fallback'i yoktur. Bu yapılandırma tek başına gerçek GPU decoder kullanımının ölçüm kanıtı değildir. Sürücüde gerçek görüntü, renk/netlik ve Video Decode yükü ayrıca kontrol edilir.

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

Mac tek kredi kullanır: aynı anda yalnızca bir ham/kodlanmakta/onay bekleyen kare rezervasyonu vardır. Kredi doluyken yeni ham kare kodlanmadan atlanır. Bağımlı kodlanmış H.264 kareleri rastgele atılmaz; başlıklarda sıra deliği oluşmaz. Uygulama TCP'ye sınırsız kare teslim etmez. Kodlanmış gövde en fazla 2 MiB, geçici dönüştürme kopyaları da bu sınır içindedir. Bu, ScreenCaptureKit/VideoToolbox/OS/GPU tamponları dahil toplam bellek bütçesi değildir.

İlk decoder ısınması için kare onayı en fazla 2 saniye; sonraki karelerde 250 ms üst sınırı vardır. Tek DispatchSourceTimer yeniden zamanlanır; kare başına Task veya sürekli ağ polling'i yoktur. Bu mühendislik sınırları henüz Windows/Wi-Fi kabul ölçümüyle seçilmiş ürün değerleri değildir; önceki 100 ms önerisinin uygulanmış kabulü olarak sunulmaz.

Windows'ta bir ağ okuyucu ve bir MTA decoder thread'i vardır. İki elemanlı bounded channel savunma sınırıdır; uyumlu tek kredili Mac normalde birden çok bekleyen kare göndermez. Kuyruk yaşı 250 ms'yi geçerse oturum kapanır. Decoder thread'inde COM/MF/D3D kaynakları oluşturulup aynı thread'de bırakılır. Piksel verisi WPF binding/WriteableBitmap/Dispatcher üzerinden geçmez; GPU NV12 yüzeyi video processor ile BGRA swap chain'e çizilir. Gösterim yetişmezse yalnızca çözülmüş görüntünün sunumu atlanabilir; kodlanmış bağımlı kare atılmaz.

Kilit/uyku/ekran değişikliği kapısında yeni capture girdisi durur ve bağlantı kapatılır. Ağ/decoder hatası aktif deneyin mevcut en fazla saniyelik monitor kontrolünde ortak temizlemeye gider. Normal sürede son decoder onayı beklenip bağlantı kapanır; kullanıcı/sistem durdurmasında beklenmez. Windows'ta 5 saniyelik başlangıç okuması, 35 saniyelik video oturumu, kullanıcı dinleyicisinde 15 dakika/16 bağlantı sınırı korunur. Native GPU/sürücü API'sinin işletim sistemi içinde takılmasına kesin zaman sınırı garantisi verilmez.

Sürekli kullanım, otomatik bitrate, 60 FPS video, minimize/occlusion halinde aktarımı askıya alma, yeniden bağlantı, video oturumu sırasında eşleştirme unutmanın eşgüdümü, gerçek uyku ve tam enerji kabulü sonraki işlerdir. Yerel fixture testi çizim maliyetini de içerir; ürün CPU/pil kazancı sayılmaz.

## Doğrulama kaydı

Aşağıdaki sonuçlar tamamlandıkça yazılır; derleme gerçek Windows görüntüsü yerine geçmez.

- .NET çerçeve testleri: parçalı okuma, temiz/yarım EOF, büyük uzunluk, sıra/zaman/reserved sınırları ve SPS/PPS/IDR reddi geçti.
- Swift Release ve Windows .NET win-x64 çapraz derleme geçti. Native MSVC/Windows CI ve gerçek GPU cihazı kontrolü bekleniyor.
- İmzalı Mac ile sentetik görüntü → donanım H.264 → mTLS → .NET ayrıştırıcı 5 saniyelik koşuda 142 kodlanan/142 onaylanan kare verdi. Yanlış onay, onay vermeyen alıcı, kopma ve yanlış hazır cevabı beklendiği gibi başarısız oldu; beş koşunun tamamında sanal ekran kaldırıldı. Yanlış hazır cevabında sıfır kare kodlandı. Bu alıcı gerçek Windows decoder değildir.

## Teknik dayanaklar — 6 Kasım 2026

- [Apple H.264 parametre seti](https://developer.apple.com/documentation/coremedia/cmvideoformatdescriptiongeth264parametersetatindex(_:parametersetindex:parametersetpointerout:parametersetsizeout:parametersetcountout:nalunitheaderlengthout:)): resmi Markdown/DocC okundu; parametre pointer'ı format description tutulduğu sürece geçerlidir. Aynı callback içinde bounded Data'ya kopyalanır; mevcut macOS 14 hedefi yükseltilmedi.
- [Microsoft H.264 decoder](https://learn.microsoft.com/en-us/windows/win32/medfound/h-264-video-decoder): Annex B + SPS/PPS girdisi, input-before-output ve stream-change sözleşmesi. Main/4:2:0 profil, NV12 ve boyut sınırlaması seçildi.
- [D3D11 decoding](https://learn.microsoft.com/en-us/windows/win32/medfound/supporting-direct3d-11-video-decoding-in-media-foundation) ve [D3D manager mesajı](https://learn.microsoft.com/en-us/windows/win32/medfound/mft-message-set-d3d-manager): D3D11-aware MFT'ye device manager verilir; CPU fallback müzakeresi yapılmaz.
- [ProcessOutput](https://learn.microsoft.com/en-us/windows/win32/api/mftransform/nf-mftransform-imftransform-processoutput): output sample ve event referansları hata/format değişimi dahil ComPtr ile bırakılır; çıktı döngüsü sınırlıdır.
- [AVDecVideoAcceleration_H264](https://learn.microsoft.com/en-us/windows/win32/codecapi/avdecvideoacceleration-h264-property): bu property IMFTransform yolunda etkili değildir; donanım kanıtı olarak kullanılmadı. GPU manager + DXGI yüzeyi yolu istenir, gerçek cihaz ölçümü açık kalır.
