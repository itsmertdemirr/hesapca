# Mimari

Hesapça, katmanlı ancak küçük proje boyutuna uygun sade bir Flutter mimarisi kullanır.

## Katmanlar

- `lib/src/app`: tema, router, uygulama yapılandırması ve kimlik doğrulama.
- `lib/src/core`: para ve muhasebe hesaplama kuralları.
- `lib/src/data`: Drift tabloları, provider'lar ve repository.
- `lib/src/export`: veritabanı anlık görüntüsünü PDF/XLSX dosyalarına dönüştüren servisler.
- `lib/src/features`: ekran bazlı özellik modülleri.
- `lib/src/shared`: ortak kart, form, grafik ve scaffold bileşenleri.

## Veri akışı

1. Ekran Riverpod provider'larını izler.
2. Provider, `AccountingRepository` üzerinden Drift veritabanına erişir.
3. Repository, stok ve cari bakiye gibi çapraz tablo işlemlerini tek transaction içinde yürütür.
4. Drift stream'leri değişiklikleri arayüze taşır.

## Başlangıç akışı

`GateScreen` veritabanını açar, onboarding durumunu ve PIN'i kontrol eder. Başlangıç servisi hata verirse uygulama boş ekranda kalmaz; hata ekranı ve tekrar deneme seçeneği gösterilir.

## Demo modu

Üretim davranışında otomatik örnek veri yoktur. Tanıtım için:

```powershell
flutter run --dart-define=HESAPCA_DEMO=true
```

## Dışa aktarma akışı

1. `AccountingExportService`, repository üzerinden tutarlı bir veri anlık görüntüsü alır.
2. `AccountingExportBuilder`, anlık görüntüyü PDF veya Excel baytlarına dönüştürür.
3. PDF seçili rapor dönemine göre filtrelenir; Excel tüm temel tabloları ayrı sayfalarda korur.
4. Oluşturulan dosya `share_plus` ile sistem paylaşım ekranına iletilir.
5. Dosya ancak kullanıcı tarafından seçilen hedefe aktarılır; uygulama arka planda sunucuya yükleme yapmaz.
