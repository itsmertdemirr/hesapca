# Gizlilik özeti

Hesapça çevrimdışı çalışan bir ön muhasebe uygulamasıdır.

- Cari, hareket, fatura ve stok verileri cihazdaki yerel SQLite veritabanında saklanır.
- Uygulama mevcut sürümde sunucuya muhasebe verisi göndermez.
- Biyometrik doğrulama işletim sisteminin güvenli doğrulama arayüzü üzerinden yapılır; parmak izi veya yüz verisi uygulamaya aktarılmaz.
- Uygulama analitik veya reklam SDK'sı içermez.
- PDF veya Excel dışa aktarma yalnızca kullanıcının açık eylemiyle başlar. Oluşturulan dosya sistem paylaşım ekranına verilir; seçilen hedef uygulamanın gizlilik koşulları ayrıca geçerlidir.
- Uygulama kaldırıldığında yerel veriler cihaz politikalarına göre silinebilir.

Bu metin mağaza yayını öncesinde hedef pazara, yedekleme sistemine ve eklenen hizmetlere göre hukuki olarak gözden geçirilmelidir.
