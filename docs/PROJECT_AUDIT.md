# Proje denetimi

## Bu pakette tamamlananlar

- Geçici proje adı yerine ürün adı **Hesapça** olarak uygulandı.
- Dart paket adı `hesapca`, Android/iOS paket kimliği `com.itsmertdemirr.hesapca` yapıldı.
- Android ve iOS uygulama adı, ikonları ve açılış ekranları güncellendi.
- Android biyometrik doğrulama için `FlutterFragmentActivity`, gerekli izinler, SDK 24 ve AppCompat tema ayarlandı.
- iOS Face ID kullanım açıklaması eklendi.
- Eski `sqlite3_flutter_libs` bağımlılığı kaldırıldı.
- SQLite başlangıç hataları sonsuz yükleme yerine kullanıcıya görünür hale getirildi.
- Demo verileri üretim başlangıcından ayrıldı ve `HESAPCA_DEMO` bayrağına bağlandı.
- Hareket düzenlemede aynı cari bakiyesinin iki kez uygulanması düzeltildi.
- Fatura silindiğinde stok ve cari bakiyesinin geri alınması eklendi.
- Release imzalama dosyalarının depoya sızmasını önleyen yapı kuruldu.
- GitHub Actions CI/release, Dependabot, issue şablonları ve PR şablonu eklendi.
- README, mimari, yol haritası, güvenlik, gizlilik ve katkı belgeleri hazırlandı.
- OneDrive dosya kilitlerine karşı kurulum scripti eklendi.
- Dönem bazlı PDF raporu ve kapsamlı Excel dışa aktarma eklendi.
- Excel çalışma kitabına fatura kalemleri dahil edildi; para hücreleri gerçek sayısal değer olarak biçimlendirildi.
- Android/iOS paylaşım ekranı ve iPad konumlandırma desteği eklendi.

## Mağaza yayını öncesinde kalan kritik maddeler

### 1. PIN depolama

PIN özeti şu an `SharedPreferences` içinde ve sabit ön ekli SHA-256 ile tutuluyor. Bu, uygulama düzeyinde temel bir kilit sağlar; ancak cihaz verisine erişen bir saldırgana karşı yeterli değildir. Platform güvenli kasası ve yavaş parola türetme algoritmasına geçilmelidir.

### 2. Şifreli yedekleme

Yedekleme ekranı henüz işlevsel değildir. Dışa aktarılan muhasebe dosyası parola ile şifrelenmeli, bütünlük doğrulaması taşımalı ve geri yüklemeden önce doğrulanmalıdır.

### 3. Bağlı kayıt silme kuralları

Cari veya ürün silinirken bağlı hareket/fatura varsa kullanıcıya açık politika uygulanmalıdır: silmeyi engelle, arşivle veya kontrollü zincirleme silme yap. Sessiz veri kaybı olmamalıdır.

### 4. Fatura modeli

MVP modelinde fatura numarası, çoklu kalem düzenleme, ödeme/tahsilat geçmişi, kalan tutar, para birimi ve resmi belge durumu eksiktir.

### 5. Veritabanı migration

Şema sürümü şu an `1`. Yeni alanlar eklenmeden önce migration stratejisi, yedekleme testi ve eski sürümden yükseltme testleri yazılmalıdır.

### 6. Arama ve filtreleme

Cari, hareket, fatura ve stok ekranlarında veri büyüdüğünde kullanılabilirliği koruyacak arama, filtre, sayfalama veya sanallaştırma eklenmelidir.

### 7. Erişilebilirlik ve cihaz matrisi

Mevcut responsive testler iyi bir başlangıçtır. Gerçek cihazlarda 320–600 dp, landscape, büyük metin, ekran okuyucu ve düşük performanslı cihaz testleri tamamlanmalıdır.

### 8. Hukuki kapsam

Uygulama ön muhasebe aracıdır; resmi e-fatura veya mali müşavirlik hizmeti sunduğu izlenimi oluşturulmamalıdır. Mağaza metinleri, gizlilik politikası ve ilerideki GİB entegrasyonu hukuki olarak değerlendirilmelidir.

## Önerilen sonraki sprint

1. Güvenli PIN depolama.
2. Cari/ürün silme bütünlük kuralları.
3. Şifreli yedekleme ve geri yükleme.
4. Fatura ödeme ve kalan bakiye modeli.
5. Arama/filtre sistemi.
6. Dışa aktarma dosyalarının gerçek cihazlarda Excel, Google Sheets, Drive ve Dosyalar uygulamasıyla uyumluluk testi.
7. Ekran kaydı, README görselleri ve ilk GitHub release.
