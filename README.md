# MacBridge

MacBook Air M4'ün masaüstünü, aynı yerel ağdaki Windows bilgisayarın monitörüne genişletmek için kişisel uygulama projesi.

Mac ana bilgisayardır. İkinci ekrandaki uygulamalar da Mac'te çalışır. Windows yalnızca görüntüyü alıp gösterir; Mac'in klavyesi ve trackpad'i kullanılmaya devam eder. Windows Ethernet'e, Mac Wi-Fi'a bağlıdır.

## Mevcut durum

Mac menü çubuğu uygulamasının başlangıç iskeleti hazırdır. Windows uygulaması sonraki aşamaya bırakıldı; depoda Windows kaynak kodu yoktur. Henüz sanal ekran, ekran yakalama, kodlama, ağ bağlantısı veya eşleştirme uygulanmadı. Performans sonuçları yoktur.

Öncelik sırası: güvenli ve doğru çalışma, düşük enerji tüketimi, sınırlı bellek kullanımı, okunaklı görüntü ve düşük gecikme. Bunların birbiriyle çatıştığı yerlerde ölçümle karar verilir. Güvenlik performans uğruna kapatılmaz.

## Yapı

```text
MacBridge/
├── README.md
├── AGENTS.md
├── docs/
│   ├── architecture.md
│   ├── performance.md
│   ├── security.md
│   ├── development.md
│   ├── roadmap.md
│   └── sources.md
├── macOS/
│   ├── Package.swift
│   ├── Resources/Info.plist
│   └── Sources/MacBridge/
└── scripts/
    └── build-macos.sh
```

Şimdilik tek depoda yalnızca Mac uygulaması var. Windows alıcısı, Mac deneyleri tamamlandıktan sonra aynı depoya eklenecek. Şimdilik ortak kütüphane, sunucu projesi, paket yöneticisi bağımlılığı ve mimari katman şablonları yoktur. Gerçek ihtiyaç oluştuğunda ilgili uygulamanın içine sorumluluğu belli dosyalar eklenir.

## Başlatma

Komutlar bu klasörden çalıştırılır.

Mac'te Xcode ve Swift 6.2+ ile:

```sh
sh scripts/build-macos.sh
open build/MacBridge.app
```

Uygulama menü çubuğunda görünür. Bu geliştirme paketi yerel ad-hoc imzalıdır; dağıtım veya kararlı ekran kaydı izin kimliği sağlamaz.

Windows tarafında şimdilik kurulum veya çalıştırma adımı yoktur. Alıcı geliştirildiğinde derleme ve gerçek donanım testi Windows bilgisayarda yapılacak.

## Okuma sırası

1. [Mimari ve kapsam](docs/architecture.md)
2. [Optimizasyon ve ölçüm planı](docs/performance.md)
3. [Güvenlik gereksinimleri](docs/security.md)
4. [Geliştirme ve doğrulama](docs/development.md)
5. [Aşamalar ve tamamlanma koşulları](docs/roadmap.md)
6. [Kaynaklar ve teknik belirsizlikler](docs/sources.md)

İlk teknik hedef sanal ekranın bu Mac'te oluşturulup güvenle kaldırılabildiğini doğrulamaktır. Bu aşama geçilmeden aktarım motoruna yatırım yapılmaz.
