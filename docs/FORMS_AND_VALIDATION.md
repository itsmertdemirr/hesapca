# Form ve doğrulama altyapısı

Hesapça 0.2.2 ile onboarding, PIN, cari, ürün, hareket ve fatura formları ortak form bileşenlerine geçirildi.

## Temel kurallar

- PIN alanları yalnızca 4-6 rakam kabul eder ve tekrar doğrulaması kullanır.
- Para alanları Türkçe `12,50` ve eski `12.50` biçimlerini güvenli şekilde ayrıştırır.
- Tutar, stok, KDV ve iskonto alanları aralık doğrulaması yapar.
- Kaydetme sürerken form kontrolleri ve düğmeler devre dışı kalır.
- Veritabanı hataları formu sonsuz yüklemede bırakmaz; kullanıcıya hata mesajı gösterilir.
- Dialoglar klavye açıldığında kaydırılabilir kalır ve küçük ekranlarda iki sütunlu alanları alt alta dizer.
- Controller nesneleri dialog kapandığında dispose edilir.

## Veri bütünlüğü

- Satış faturası mevcut stoktan fazla miktarla kaydedilemez.
- Bağlı hareket veya faturası bulunan cari silinemez.
- Fatura kalemlerinde kullanılan ürün silinemez.
- Hareket düzenlenirken özgün işlem tarihi korunur.

## Doğrulama

```powershell
flutter clean
Remove-Item -Recurse -Force .dart_tool, build -ErrorAction SilentlyContinue
Remove-Item -Force pubspec.lock -ErrorAction SilentlyContinue
flutter pub get
flutter analyze
flutter test
flutter run
```
