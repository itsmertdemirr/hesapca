<div align="center">
  <img src="assets/branding/logo_horizontal.png" alt="Hesapça" width="560" />

  <p><strong>KOBİ ve esnaflar için çevrimdışı çalışan modern ön muhasebe uygulaması.</strong></p>

  [![CI](https://github.com/itsmertdemirr/hesapca/actions/workflows/ci.yml/badge.svg)](https://github.com/itsmertdemirr/hesapca/actions/workflows/ci.yml)
  [![Flutter](https://img.shields.io/badge/Flutter-3.44.4-02569B?logo=flutter)](https://flutter.dev)
  [![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
  [![Platform](https://img.shields.io/badge/platform-Android%20%7C%20iOS-38BDF8)](#desteklenen-platformlar)
  [![Version](https://img.shields.io/badge/sürüm-0.2.7%2B9-2DD4BF)](CHANGELOG.md)
</div>

<p align="center">
  <img src="docs/screenshots/overview.png" alt="Hesapça uygulama ekranları" width="1000" />
</p>

## Hesapça nedir?

Hesapça; gelir-gider, cari, fatura ve stok süreçlerini telefon üzerinden takip etmek isteyen küçük işletmeler için geliştirilen Flutter tabanlı bir ön muhasebe uygulamasıdır. Temel veriler cihazda SQLite üzerinde saklanır ve ana işlevler internet bağlantısı olmadan çalışır.

> Proje MVP aşamasındadır. Mağaza yayını öncesindeki güvenlik ve ürün maddeleri için [yol haritasını](docs/ROADMAP.md) inceleyin.

## Özellikler

- Gelir, gider, alacak, borç ve açık fatura özetleri
- Dönemsel nakit akışı ve cari raporları
- Seçili dönemi PDF raporu olarak dışa aktarma ve paylaşma
- Tüm muhasebe verilerini çok sayfalı Excel çalışma kitabına aktarma
- Müşteri/tedarikçi cari takibi
- Gelir-gider hareketleri
- Satış ve alış faturaları
- Ürün, fiyat ve düşük stok takibi
- Drift + SQLite ile çevrimdışı çalışma
- 4–6 haneli PIN ve desteklenen cihazlarda biyometrik giriş
- Responsive koyu tema ve ortak form bileşenleri
- Android ve iOS desteği

## Uygulama turu

<p align="center">
  <img src="docs/media/hesapca-demo.gif" alt="Hesapça uygulama turu" width="300" />
</p>

<p align="center"><sub>Gerçek uygulama kaydından hazırlanmış hızlandırılmış ürün turu.</sub></p>

## Ekran görüntüleri

<table>
  <tr>
    <td align="center"><strong>Cariler</strong></td>
    <td align="center"><strong>Gelir / Gider</strong></td>
    <td align="center"><strong>Faturalar</strong></td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/cariler.png" alt="Cari hesaplar ekranı" width="260" /></td>
    <td><img src="docs/screenshots/hareketler.png" alt="Gelir gider ekranı" width="260" /></td>
    <td><img src="docs/screenshots/faturalar.png" alt="Faturalar ekranı" width="260" /></td>
  </tr>
  <tr>
    <td align="center"><strong>Raporlar</strong></td>
    <td align="center"><strong>Stok</strong></td>
    <td align="center"><strong>Ayarlar</strong></td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/raporlar.png" alt="Raporlar ekranı" width="260" /></td>
    <td><img src="docs/screenshots/stok.png" alt="Stok ekranı" width="260" /></td>
    <td><img src="docs/screenshots/ayarlar.png" alt="Ayarlar ekranı" width="260" /></td>
  </tr>
</table>

Görüntüler demo verileriyle alınmıştır. Gerçek müşteri, vergi veya finans bilgisi içermez.

## Teknoloji yığını

| Alan | Teknoloji |
|---|---|
| Arayüz | Flutter / Material 3 |
| State management | Riverpod |
| Navigasyon | GoRouter |
| Yerel veritabanı | Drift / SQLite |
| Grafik | fl_chart |
| PDF raporları | pdf |
| Excel dışa aktarma | excel |
| Dosya paylaşımı | share_plus + url_launcher |
| Kimlik doğrulama | local_auth + PIN |
| CI/CD | GitHub Actions |

> **Splash notu:** Android ve iOS açılış ekranı kaynakları depoya önceden üretilmiş olarak eklenmiştir. `flutter_native_splash`, Excel paketinin `archive` sürümüyle ve güncel AndroidX SDK gereksinimleriyle çakışmaması için çalışma bağımlılıklarından çıkarılmıştır.

## Kurulum

### Gereksinimler

- Flutter `3.44.4`
- Dart SDK `3.11+`
- Java 17
- Android SDK veya Xcode

Projeyi mümkünse OneDrive dışında, örneğin `C:\dev\hesapca` altında çalıştırın.

```powershell
git clone https://github.com/itsmertdemirr/hesapca.git
cd hesapca
Set-ExecutionPolicy -Scope Process Bypass
.\scripts\setup.ps1
flutter run
```

## Demo verileriyle çalıştırma

Gerçek üretim davranışında otomatik örnek veri oluşturulmaz. Tanıtım ve ekran kaydı için:

```powershell
.\scripts\run_demo.ps1
```

veya:

```powershell
flutter run --dart-define=HESAPCA_DEMO=true
```

Demo verisini yeniden oluşturmak için uygulama verisini temizlemek gerekir.


## PDF ve Excel dışa aktarma

Dışa aktarma işlemleri **Raporlar → Dışa aktar** menüsünden veya **Ayarlar** ekranından başlatılır. Dosyalar uygulamanın paylaşım ekranına gönderilir; kullanıcı cihazına kaydedebilir, e-posta ile iletebilir veya desteklenen başka bir uygulamayla paylaşabilir.

- **PDF:** Seçili dönem için gelir, gider ve net nakit; ayrıca güncel alacak, borç, stok değeri ve özet tablolar.
- **Excel:** `Özet`, `Cariler`, `Hareketler`, `Faturalar`, `Fatura Kalemleri` ve `Stok` sayfaları.
- Para hücreleri sayısal tutulur ve Türk lirası biçimiyle açılır; bu sayede Excel içinde filtreleme, sıralama ve formül kullanımı korunur.
- Dışa aktarma kullanıcı eylemiyle çalışır; otomatik olarak bir sunucuya veri gönderilmez.

Teknik ayrıntılar: [docs/EXPORTS.md](docs/EXPORTS.md)

## Kalite kontrolü

```powershell
.\scripts\verify.ps1
```

Bu komut sırasıyla format kontrolü, statik analiz, test, coverage ve Android debug APK derlemesi çalıştırır.

## Release build

İmzalama anahtarı depoya eklenmez. Önce [release rehberini](docs/RELEASE.md) tamamlayın:

```powershell
.\scripts\build_release.ps1
```

## GitHub'a tek tıkla yükleme

Windows'ta proje ana klasöründeki dosyaya çift tıklayın:

```bat
GITHUBA_YUKLE.bat
```

BAT; Git ve GitHub CLI'yi kontrol eder, gerekirse tarayıcıyla `itsmertdemirr` hesabına giriş başlatır, Flutter analiz/testlerini çalıştırır, `main` dalını commit eder, `itsmertdemirr/hesapca` deposunu oluşturur veya günceller ve sonucu tarayıcıda açar. Hata oluşursa pencere kapanmaz.

Farklı depo adı veya private depo için:

```bat
GITHUBA_YUKLE.bat hesapca private
```

Yalnızca acil durumda Flutter doğrulamasını atlamak için üçüncü parametre olarak `skip` kullanılabilir:

```bat
GITHUBA_YUKLE.bat hesapca public skip
```

PowerShell ile doğrudan kullanım da desteklenir:

```powershell
.\scripts\publish_to_github.ps1
```

## Proje yapısı

```text
lib/
├─ main.dart
└─ src/
   ├─ app/          # Router, tema, auth ve uygulama ayarları
   ├─ core/         # Para ve muhasebe hesaplamaları
   ├─ data/         # Drift veritabanı ve repository
   ├─ export/       # PDF/Excel üretimi ve paylaşım akışı
   ├─ features/     # Ekran/özellik modülleri
   └─ shared/       # Ortak UI bileşenleri
```

Ayrıntılı açıklama: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)

## Yol haritası

Öncelikli geliştirmeler:

1. PIN'i platform güvenli kasasına taşıma
2. Şifreli yedekleme/geri yükleme
3. Cari ve faturalarda gelişmiş filtreleme
4. Vade ve düşük stok bildirimleri
5. Tablet ve erişilebilirlik testleri
6. Şifreli yedekleme ve geri yükleme

Tam liste: [docs/ROADMAP.md](docs/ROADMAP.md)  
Kod ve ürün denetimi: [docs/PROJECT_AUDIT.md](docs/PROJECT_AUDIT.md)

## Güvenlik ve gizlilik

- [Güvenlik politikası](SECURITY.md)
- [Gizlilik özeti](PRIVACY.md)

Muhasebe verileri hassastır. Gerçek kullanıcı verilerini issue, ekran görüntüsü veya demo kayıtlarına eklemeyin.

## Katkı

Katkı akışı için [CONTRIBUTING.md](CONTRIBUTING.md) dosyasını okuyun.

## Geliştirici

<div align="center">

**Mert Demir**

Uygulama geliştiricisi · Flutter / Mobil

[![GitHub](https://img.shields.io/badge/GitHub-itsmertdemirr-181717?style=for-the-badge&logo=github)](https://github.com/itsmertdemirr)

</div>

## Lisans

Bu proje [MIT Lisansı](LICENSE) ile sunulur.

---

<div align="center">
  <strong>Hesapça — Ön muhasebe, cebinde.</strong>
</div>
