# PDF ve Excel dışa aktarma

## Kullanıcı akışı

- **Raporlar ekranı:** Seçili dönem PDF olarak, tüm veriler Excel olarak dışa aktarılır.
- **Ayarlar ekranı:** Tüm zamanları kapsayan PDF ve tüm verileri içeren Excel oluşturulur.
- Dosyalar sistem paylaşım ekranına gönderilir. Android ve iOS üzerinde Dosyalar, Drive, e-posta ve uyumlu diğer hedefler kullanılabilir.

## PDF içeriği

- Oluşturma zamanı ve rapor dönemi
- Toplam gelir ve gider
- Net nakit
- Güncel toplam alacak ve borç
- Güncel stok değeri
- Son 30 hareket
- En yüksek bakiyeli 20 cari
- Seçili dönemdeki son 25 fatura
- Değeri en yüksek 25 stok kaydı
- Sayfa numarası ve belge alt bilgisi

PDF, Android/iOS sistem fontlarından Türkçe karakter destekli bir font yükler. Uygun font bulunamazsa belgenin üretiminin tamamen başarısız olmaması için ASCII fallback uygulanır.

## Excel sayfaları

1. `Özet`
2. `Cariler`
3. `Hareketler`
4. `Faturalar`
5. `Fatura Kalemleri`
6. `Stok`

Para değerleri metin değil sayısal hücre olarak yazılır ve Türk lirası sayı formatı uygulanır. Böylece kullanıcı Excel/Google Sheets içinde toplam, filtre, sıralama ve pivot işlemleri yapabilir.

## Gizlilik ve dosya yaşam döngüsü

- Dışa aktarma otomatik çalışmaz.
- Muhasebe verisi uygulama tarafından bir bulut servisine yüklenmez.
- Dinamik dosya paylaşımı sırasında işletim sistemi geçici bir dosya oluşturabilir.
- Dosyanın paylaşıldığı üçüncü taraf uygulama, bundan sonra kendi veri politikalarına göre hareket eder.
- Dışa aktarılan dosyalar hassas ticari veri olarak değerlendirilmelidir.

## Testler

`test/accounting_export_test.dart` şunları doğrular:

- Excel çıktısının ZIP/XLSX imzası (`PK`)
- Gerekli çalışma sayfalarının üretilmesi
- PDF çıktısının `%PDF` imzası
