# Açık kaynak hazırlığı — 4 Aralık 2026

Ana proje kullanıcının seçimiyle MIT lisansına alındı. Bu not kaynak incelemesi, yapılan düzeltmeler ve yayın kararını birbirinden ayırır. Kaynak lisansı, uygulamanın genel dağıtım/notarization veya bütün donanımlarda destek kabulünün tamamlandığı anlamına gelmez.

## İnceleme ve değişiklikler

İnceleme başlangıcı `5f08187`. Mac/Windows uygulama kodu, Objective-C/C++ köprüleri, eşleştirme, video protokolü, derleme/paketleme araçları, testler ve belgeler gözden geçirildi. Güvenlik için bağımsız bir salt okunur kaynak incelemesi ve bulgunun ayrı doğrulaması yapıldı. İndirilen upstream kaynakların tamamı veya işletim sisteminin decoder internalleri denetlenmedi.

- **Düşük önem — alıcı kullanılabilirliği:** günlük Windows alıcısında 16 yetkisiz bağlantı bekleyen dinleyiciyi kapatıyordu. Günlük yolun terminal sayacı kaldırıldı. Tek etkin bağlantı, beş saniye TLS görüşmesi, backlog isteği ve 250 ms deneme beklemesi korundu. Ekran gizliliği/mTLS atlama bulunmadı; açık aktarım bu yoldan kesilmiyordu. Sürekli LAN saldırısına karşı kesintisiz erişim garantisi verilmez.
- **Paketleme doğruluğu:** `python -O` ile kaldırılabilen `assert` kontrolleri açık reddetme koşullarına çevrildi. Yanlış bundle ve `get-task-allow` içeren profil kopyası optimizasyon açıkken de reddedilir. Bu, uzaktan saldırı bulgusu olarak sınıflandırılmadı.
- **Kod temizliği:** bariz kodu tekrarlayan veya gereksiz savunmacı açıklamalar kaldırıldı/kısaltıldı. Kilit sırası, private ABI, sertifika doğrulaması ve protokol gerekçeleri korundu. Windows eşleştirme işleyicisinin girintisi düzeltildi. Medya hattı, kuyruklar ve FPS politikası değiştirilmedi.
- **Derleme kaynağı:** dört kaynak arşivine SHA-256 sabitlemesi eklendi. Özetler mevcut yerel önbellekteki arşivlerden kaydedilip karşılaştırıldı; yayıncı imza doğrulaması veya bağımlılıkların açığa sahip olmadığı iddiası değildir. Protoc sürümü ve mevcut yayıncı özeti değişmedi.
- **Açık kaynak dosyaları:** MIT lisansı, katkı rehberi ve güvenlik bildirimi yönergesi eklendi. Mac/Windows paketlerine ana lisans da kopyalanır; mevcut üçüncü taraf bildirimleri korunur. Python önbelleği ve `.env.*` dosyaları ignore edilir (`.env.example` hariç).
- **Belgeler:** güvenlik belgesi güncel UKEY2/mTLS ve günlük oturum davranışına göre yenilendi. Performans belgesindeki eski 30 FPS seçimi ve gelecekte yapılacak kuyruk ifadeleri güncellendi. Tarihli test kayıtları geriye dönük değiştirilmedi.

## Doğrulama

| Kontrol | Sonuç ve sınır |
| --- | --- |
| Dinleyici regresyonu, eski uygulama | Yeni test eski kodda `Unverified clients stopped the daily listener` ile kaldı; hata yakalandı |
| Dinleyici regresyonu, düzeltilen uygulama | Mac localhost üzerinde 10 TLS öncesi kapanış + 10 geçersiz TLS mesajı reddedildi; ardından pinli Mac handler'a girdi; iptal ve port bırakma geçti |
| Diğer .NET kontrolleri | IPv4 sınırları, yanlış/eksik istemci, yanlış sunucu pini, mTLS, güven kaydı/kimlik bağı, unutma, timeout ve port temizliği geçti; gerçek Windows/GPU testi değil |
| Video ayrıştırıcı/zamanlama | Parçalı okuma, eksik EOF, tahsis öncesi uzunluk, sıra/zaman/reserved alanları, SPS/PPS/IDR ve NAL sınırları geçti |
| Swift Release testleri | 37 kayıtlı test, 14 suite; 15 açık donanım/ekran/interop testi atlandı, 22 test çalışıp geçti |
| Yerel UKEY2 köprü testi | 20 sentetik oturumda kod anlaşması, onay kapısı, şifreli aktarım, replay ve girdi sınırları geçti |
| Python | 6 testten 4'ü geçti; gerçek kurulum için opt-in olan 2 test atlandı. İki yeni paketleme testi `-O` altında çalıştı |
| Mac Release paketi | Derleme ve tam imza doğrulaması geçti; ana lisans ve üçüncü taraf bildirimleri pakette doğrulandı |
| Windows WPF çapraz derleme | Mac'te Release, 0 uyarı/hata; native Windows DLL derlemesi veya gerçek Schannel/GPU koşusu yerine geçmez |
| Arşiv özeti / biçim | Dört SHA-256 yerel arşivle eşleşti; `git diff --check`, Python syntax ve shell syntax geçti |

Yerel sandbox içindeki ilk Swift/kripto/imza kontrolleri sistem servislerine veya cache'e erişemedi. Aynı kontroller yetkili geliştirme ortamında tekrar çalıştırılıp geçti; sistem güven ayarı değiştirilmedi. Native bağımlılık derlemesinde upstream Protobuf CMake policy ve UKEY2 `nodiscard` uyarıları ile duplicate-library linker uyarısı görüldü; bütün derlemenin uyarısız olduğu iddia edilmez. Windows gerçek cihaz testi bu hazırlıkta yeniden yapılmadı.

## Git geçmişi ve yayın

Erişilebilir bütün yerel branch/tag geçmişindeki 630 dosya sürümü; PEM özel anahtar, GitHub/OpenAI/AWS/Slack token kalıpları açısından tarandı. Eşleşme çıkmadı. Bu, tüm sır biçimlerini kapsamaz; token geçerliliği için dış servislere istek gönderilmedi. Açık sertifika parmak izleri özel anahtar değildir.

Geçmişte commit yazar e-postası; belgelerde yerel kullanıcı dosya yolları, özel ağ IP'leri ve cihaz adları bulunur. Bunlar internet erişim anahtarı değildir, fakat public depo ile görünür olur. Son committe metin silmek eski commitleri temizlemez. Bu çalışma geçmişi yeniden yazmadı veya dalları silmedi.

İptal edilen tarayıcı denemesi `codex/browser-receiver-experiment` dalındadır; `main` üzerinde etkin değildir. Mevcut depoyu public yapmak o dalı ve tag'leri de görünür kılar. Bu nedenle yayın seçimi mevcut geçmişi koruma veya yeni, temiz bir kaynak deposu açma olarak açıkça kararlaştırılmalıdır.

## Kalan sınırlar

Gerçek Windows/GPU kabulü, eski Ethernet masaüstü kopması, fiziksel uyku/izin geri çekme, uzun enerji/pil karşılaştırması ve genel imzalı dağıtım bu kaynak temizliğiyle tamamlanmış sayılmaz. Mevcut [iş planı](work-plan.md) korunur. Bu inceleme bir üçüncü taraf güvenlik sertifikası veya bütün bağımlılıklar için güncel advisory taraması değildir.
