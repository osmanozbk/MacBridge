# Geliştirme kuralları

- Ürün bağlamı için önce README.md, sonra değişiklikle ilgili docs dosyasını oku.
- Mac ana bilgisayar, Windows görüntü alıcısıdır. Akış yönünü tersine çevirme.
- Kullanıcı Windows aşamasını 6 Kasım 2026 tarihinde başlattı. Mac gönderici ve Windows alıcısı aynı depoda geliştirilebilir. Windows derlemesini, gerçek Windows arayüz/decoder çalıştırmasıyla eşdeğer sayma.
- 7 Kasım 2026 kullanıcı önceliği: bu aşamada 50–60 FPS yeterli; sabit 60 için kaynak tüketimini artırma. Ana hedef Mac üzerinde düşük pil, CPU ve bellek maliyetidir. FPS pencere büyütme optimizasyonu şu an öncelik değildir.
- Düşük pil, CPU ve bellek tüketimini temel gereksinim say. Performans değişikliğinde docs/performance.md içindeki karşılaştırma yöntemini kullan.
- İlk eşleştirme için kullanıcı 7 Kasım 2026 tarihinde, native ortak çözüm yoksa yerel UKEY2 bileşeninin denenmesini onayladı. İzin yalnızca bu kapsam içindir; pinli native video mTLS hattını değiştirme. Kaynak/commit ve lisans kaydı pairing/README.md içindedir.
- Apple/Microsoft sistem altyapılarını kullan. Kullanıcının yeni kararı olmadan üçüncü taraf runtime paketi, bulut, telemetri veya uzaktan güncelleme ekleme.
- Basit tut: gereksiz protokol soyutlaması, DI container, repository katmanı, servis projesi veya ortak paket oluşturma. Somut kodu, gerçek sorumluluğa göre ayır.
- Video karelerini UI state'inden geçirme. Sınırsız kuyruk, her kareye Task, ana thread'de kodlama ve sürekli polling ekleme.
- Şifreleme algoritması veya özel kriptografik eşleştirme protokolü tasarlama. Sertifika doğrulamasını devre dışı bırakma.
- Private CGVirtualDisplay kullanımını ayrı tut; bulunamayan veya başarısız API'de açık hata ver ve kaynakları temizle. Desteklenmeyen sürümler için çalışır iddiasında bulunma.
- Planlanan özellikleri uygulanmış gibi yazma. Ölçülmeyen CPU, RAM, pil veya gecikme değerlerini sonuç diye sunma.
- Yeni mantık için gerçek riskleri sınayan testler ekle: paket ayrıştırma sınırları, yetkilendirme ve kaynak yaşam döngüsü önceliklidir. Basit UI iskeleti için göstermelik test üretme.
- Kaynak kodunu biçimlendirme, ilgili derleme ve doğrulamayı tamamla. Windows çalıştırma kontrolünü Mac derlemesiyle eşdeğer sayma.
- Proje belgeleri Türkçe, kod isimleri İngilizce olsun. Büyük değişiklikte ilgili belgeyi aynı iş içinde güncelle.
