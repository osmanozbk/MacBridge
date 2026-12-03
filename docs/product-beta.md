# Kurulum öncesi ürün çalışması — 3 Aralık 2026

## Kapsam

Kullanıcı kurulum ve genel dağıtımı sonraya bıraktı. Şimdiki kapsam günlük kullanım arayüzü, ilk bağlantı, hata/durum anlatımı ve mevcut teknik kabulün tamamlanmasıdır. Yeni codec, otomatik yeniden bağlantı, bulut, telemetri, güncelleme servisi veya runtime eklenmez. Öncelik Mac'in CPU/bellek/enerji maliyetidir; 50–60 FPS yeterlidir.

## Uygulanan deneyim

- Mac ana ekranında tek bağlantı kartı: hazır, izin gerekli, işlem sürüyor, bağlı ve yerel deney durumları. Aktif bağlantıda seçilen bilgisayar adı görünür; isim yalnız oturum içi sunumdur, kimlik doğrulaması yerine kullanılmaz. Elle IP yolunda eski cihaz ismi gösterilmez.
- İlk kullanım ipucu bağlantı kartından sonra gelir ve kapatılabilir. Yardım üç numaralı adım içerir. İzin hazırsa Ekran ekle ile rehberden cihaz seçimine geçilir. Açık aktarım/deney veya geçiş sırasında bu eylem kapalıdır; sheet kapanınca diğer sheet açılır.
- Cihaz seçimi kayıtlı alıcıyı, kısa kod bekleyen yeni cihazı ve eşleştirme gerektiren cihazı ayırt eder. Liste etiketi için Keychain okuması body içinde yapılmaz; seçimde mevcut pin kontrolü ve video mTLS doğrulaması korunur. Kapanan seçim ekranı keşfi iptal eder.
- Windows günlük eylemleri: Bağlantıya hazır ol, Mac ile eşleştir ve Durdur. Ağ adresi, TLS deneyi, parmak izi ve ayrıntılı kare/zamanlama sonuçları varsayılan kapalı Bağlantı ayrıntıları ve tanılama içindedir. Tam ekran F11, çıkış Esc'tir.
- Windows alt durum satırı alıcının hazırlanmasını, Mac beklemesini, görüntü oturumunu, tamamlanmasını ve hatayı anlatır. Dinleme/alma/tamamlanma/hata etiketleri mevcut düşük sıklıklı progress bildirimlerine eklenir; çevrilen hata metinleri ayrıştırılarak durum üretilmez. Oturum tamamlandığında veya hata olduğunda tam ekrandan çıkılarak durum görünür olur; hata ayrıntıları otomatik açılır. Sayaç metni seçilip kopyalanabilir kalır.

Medya kareleri UI state'ine eklenmedi; yeni timer, polling, kare başına Task veya sürekli animasyon yoktur. Ağ süreleri, tek kare kredisi, encoder sınırı, codec ve bitrate değiştirilmedi. UI iyileştirmesi için CPU/pil kazancı iddiası yoktur. Windows sistem renkleri/native kontrolleri kullanır; özel kontrol şablonu veya yeni tema motoru eklenmedi.

## Kaynak ve araç kararı

Xcode 27.2 (27B52), Swift 6.4.2, mevcut macOS 14 hedefi korundu. Yeni SDK/deployment geçişi yoktur. Apple Native App Builder ve SwiftUI Pro rehberleri kullanıldı.

3 Aralık'ta Apple doküman fetch script'i DNS nedeniyle başarısız oldu; resmi web yolundaki Markdown tam metni okundu:

- [Onboarding](https://developer.apple.com/design/human-interface-guidelines/onboarding): kısa, göreve yakın, isteğe bağlı ve yeniden erişilebilir yardım önerisi. Ana eylemi rehberin arkasına kilitlemiyoruz.
- [DisclosureGroup](https://developer.apple.com/documentation/swiftui/disclosuregroup): açılıp kapanan ikincil içerik; macOS 11+ kullanılabilir, mevcut macOS 14 hedefinde derlendi. Tanılama günlük iş akışından ayrıldı.
- [WPF controls performance](https://learn.microsoft.com/en-us/dotnet/desktop/wpf/advanced/optimizing-performance-controls): gereksiz şablon/visual tree yükünden kaçınma; mevcut native video child ve sistem kontrolleri korunur.

Microsoft Fluent/ThemeMode kaynakları da incelendi; resmi rehber deneysel durumunu belirtiyor. Bu adımda tema API'si veya uyarı bastırması eklenmedi.

## Doğrulama

- İmzalı Mac Release derlendi. Normal Swift paketi 37 kayıtlı test ile geçti; opt-in donanım/ekran testleri bu çalıştırmada atlandı.
- Windows win-x64 çapraz derlemesi 0 uyarı/hata ile geçti. Bu gerçek Windows WPF/GPU kabulü değildir.
- İmzalı uygulamayla sekiz yerel video senaryosu geçti (`build/video-check-ra5r7qzv`): normal 30/60, sabit içerik, gecikmiş/yanlış/eksik ACK, kopma ve yanlış ready; ekran temizliği doğrulandı. Bu Windows GPU çalıştırması değildir.
- Yerel gerçek mTLS dinleyici testi geçti: dinleme durum etiketi, decoder hatası kök nedeni/tanılama ve hata etiketi, iptal, socket temizliği ve portun serbest kalması.
- Mac GUI'de açık/koyu ana ekran ve rehber incelendi. Rehberden cihaz seçimine geçildi; kayıtlı laptop keşfedildi, yeni kısa kod/güven kaydı olmadan bağlanıldı. Bağlı kartta MacBridge-OSMAN adı, durdur eylemi ve kapalı FPS kontrolü görüldü. Aktif bağlantıda rehberin Ekran ekle eylemi kapalıydı. Kontrollü durdurma sonrası ana eylem/FPS geri geldi. Görünüm Sistem'e geri alındı. Bu kısa günlük bağlantı yeni uzun FPS/enerji ölçümü değildir.
- Windows CI yerleşim ve gerçek kullanıcı cihazı kontrollerinin sonuçları ayrıca kaydedilecektir. Kısa kod, izin verilmemiş durum, tam VoiceOver, yüksek kontrast/DPI ve bütün pencere boyutları bu GUI kontrolünde geçti sayılmaz.

## Kurulumdan önce açık kabul

1. Aynı gerçek alıcıda en az 30 dk aktarım ve aynı süreçte 20 bağlantı döngüsü; önceki masaüstü ACK kopması açıklığa kavuşturulacak.
2. Gerçek içerikle kontrollü kapalı/sanal ekran/kodlama/Windows aktarımı kaynak karşılaştırması; bellek eğilimi ve ayrı pil ölçümü. Sentetik şerit CPU'su ürün bütçesi değildir.
3. Fiziksel uyku/uyanma, izin ret/geri verme, Spaces/pencere dönüşü; bunlar kullanıcı ve macOS güvenlik arayüzü gerektiren kontrollerdir.
4. Güncel Windows arayüzüyle kullanıcı cihazında görüntü, F11/Esc, farklı DPI, metin netliği ve donanım decoder kontrolü.
5. İki uçta yeniden başlatma, unutma/ret/iptal ve yeni cihazla güven kalıcılığı; mevcut güven silinecek adımlarda kullanıcı katılımı gerekir.

Bu maddeler uygulanmış özelliklerden ayrı kabul işleridir. Genel beta/üretim hazır ilan edilmez. Güncel kanıtlar ve kapsam [iş planında](work-plan.md) tutulur. Kurulum paketi, Developer ID/notarization, temiz cihaz dağıtımı ve otomatik güncelleme bu çalışma kapsamında yapılmaz.
