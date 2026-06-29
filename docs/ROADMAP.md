# Geliştirme yol haritası

## Tamamlanan ürün yetenekleri

- Seçili dönem için PDF finansal raporu.
- Tüm temel tabloları ve fatura kalemlerini içeren Excel çalışma kitabı.
- Android/iOS paylaşım ekranı üzerinden kaydetme ve paylaşma.
- PDF/XLSX üretimi için temel otomasyon testleri.

## P0 — Mağaza yayını öncesi

- PIN özetini `SharedPreferences` yerine Android Keystore / iOS Keychain tabanlı güvenli depoya taşı.
- PBKDF2, scrypt veya Argon2 benzeri yavaş bir parola türetme yöntemi kullan.
- Veritabanı yedekleme ve geri yükleme akışını tamamla; şifreli dışa aktarma ekle.
- Drift migration testleri ve yabancı anahtar bütünlüğü ekle.
- Cari silme sırasında bağlı fatura/hareket davranışını açık kurala bağla.
- Release APK/AAB'yi gerçek upload keystore ile imzala.
- Gizlilik metni ve mağaza veri güvenliği beyanını hukuki olarak gözden geçir.

## P1 — Ürün kalitesi

- Cari, hareket, fatura ve stok ekranlarına arama, filtre ve sıralama ekle.
- Fatura numarası, iskonto, ödeme kaydı ve kalan bakiye alanlarını ekle.
- CSV dışa aktarma seçeneğini, kullanıcı talebi doğrulanırsa mevcut Excel akışına ekle.
- Düşük stok bildirimleri ve vadesi geçen fatura uyarıları ekle.
- Silme işlemlerinde geri al Snackbar'ı kullan.
- Çoklu şirket/profil desteği ekle.

## P2 — Tasarım ve erişilebilirlik

- 320–600 dp genişlikler ve 2.0 metin ölçeği için golden testleri genişlet.
- Grafiklerde ekran okuyucu özetleri ve renk körlüğü dostu desenler ekle.
- Tabletlerde NavigationRail ve iki kolonlu form düzeni ekle.
- Açık tema ve sistem teması desteği ekle.

## P3 — Platform ve büyüme

- İsteğe bağlı şifreli bulut senkronizasyonu.
- E-fatura/GİB entegrasyonu için ayrı, mevzuata uygun servis katmanı.
- Rol ve ekip yönetimi.
- Masaüstü ve web uyumluluğu.
- Crash raporlama ve kullanıcı onaylı anonim telemetri.
