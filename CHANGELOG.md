## 0.2.7+9
- GitHub yükleme aracındaki `git add -A` PowerShell parametre çakışması düzeltildi.

- Analyzer tarafındaki gereksiz `cross_file` ve kullanılmayan `money.dart` importları kaldırıldı.
- GitHub tek tık yükleme akışında info ve warning seviyeleri raporlanır ancak yalnızca gerçek analyzer hataları yüklemeyi durdurur.
- GitHub yayınlama doğrulamasının gereksiz yere çıkış kodu 1 ile kesilmesi giderildi.

## 0.2.6+8

- Dozunda ile ayni akisi kullanan `GITHUBA_YUKLE.bat` tek tik GitHub yukleyicisi eklendi.
- GitHub CLI tarayici girisi, `repo`/`workflow` yetkileri, ortam tokeni onceligi ve Windows PowerShell yerel komut hata yakalama sorunlari giderildi.
- Git ve GitHub CLI eksikse WinGet ile kurulum, hata halinde pencereyi acik tutma ve mevcut depoyu guvenli guncelleme eklendi.
- Cari formundan Android geri tuşuyla çıkarken görülen gerçek kök hata düzeltildi: `TextEditingController was used after being disposed`.
- `showAppFormDialog`, yalnızca `Navigator.pop` sonucunu değil `ModalRoute.completed` geçişini de bekliyor; böylece dialog tamamen kaldırılmadan form denetleyicileri dispose edilmiyor.
- Aynı yaşam döngüsü hatası cari, stok, hareket ve fatura formlarının tamamında merkezi olarak kapatıldı.
- Dialog kapanış animasyonu sırasında denetleyici dispose edilmesini engelleyen regresyon testi eklendi.

## 0.2.5+7

- Klavye açılıp kapanırken alt navigasyonun gereksiz biçimde sökülüp yeniden oluşturulması engellendi.
- Alt navigasyon `Offstage` ve `TickerMode` ile durumunu koruyacak şekilde güvenli hale getirildi.
- Klavye `viewInsets` geçişini doğrulayan regresyon testi eklendi.

## 0.2.4+6

- Ayarlar ekranına Dozunda ile aynı yaklaşımı kullanan **Uygulama ve geliştirici** kartı eklendi.
- Uygulama sürümü, ürün açıklaması, geliştirici kimliği ve yalnızca `@itsmertdemirr` GitHub profili görünür hale getirildi.
- GitHub profiline harici tarayıcıdan geçiş ve bağlantıyı uzun basarak panoya kopyalama eklendi.
- Uygulama içi sürüm bilgisi ile `pubspec.yaml` sürümünün ayrışmasını engelleyen regresyon testi eklendi.

## 0.2.3+5

- `flutter_native_splash 2.4.4` çalışma bağımlılıklarından kaldırıldı; üretilmiş Android/iOS splash kaynakları korunuyor.
- Eski splash eklentisinin `compileSdk 31` ile derlenmesinden kaynaklanan AndroidX AAR metadata hatası giderildi.
- Kurulum scriptinden splash üretim adımı kaldırıldı.

## 0.2.2+4

- Excel 4.0.6 ile uyumsuz `const TextCellValue(...)` çağrıları düzeltildi.
- Onboarding, PIN açma ve PIN değiştirme formları doğrulama, tekrar alanı, görünürlük ve hata yönetimiyle yenilendi.
- Cari, ürün, hareket ve fatura giriş formları klavye, küçük ekran, doğrulama, çift kayıt ve hata sonrası yükleme sorunlarına karşı sağlamlaştırıldı.
- Türkçe para girişinde nokta/virgül dönüşümü ve mevcut değerlerin 100 kat büyümesine yol açan ayrıştırma hatası düzeltildi.
- Hareket düzenlerken işlem tarihinin bugüne dönmesi düzeltildi.
- Satış faturalarında yetersiz stok hem form hem veri katmanında engellendi.
- Bağlı hareket/faturası bulunan cari ile fatura kaleminde kullanılan ürünün silinmesi engellendi.

## 0.2.1+3

- `excel 4.0.6` ile `flutter_native_splash 2.4.8` arasındaki `archive` bağımlılık çakışması giderildi.
- `flutter_native_splash` uyumlu `2.4.4` sürümüne sabitlendi.

# Değişiklik günlüğü

Bu proje [Keep a Changelog](https://keepachangelog.com/tr/1.1.0/) düzenini ve semantik sürümlemeyi kullanır.

## [0.2.0] - 2026-06-29

### Eklendi
- Seçili rapor dönemi için çok sayfalı PDF dışa aktarma.
- Özet, cariler, hareketler, faturalar, fatura kalemleri ve stok sayfalarını içeren Excel çalışma kitabı.
- Android/iOS sistem paylaşım ekranı üzerinden dosya kaydetme ve paylaşma.
- Türkçe karakter destekli PDF font seçimi ve güvenli ASCII fallback.
- PDF/XLSX dosya imzası testleri.
- iPad paylaşım ekranı için konumlandırma desteği.

### Değiştirildi
- Uygulama sürümü `0.2.0+2` olarak güncellendi.
- Raporlar ve Ayarlar ekranlarına dışa aktarma eylemleri eklendi.

## [0.1.0] - 2026-06-29

### Eklendi
- Dashboard, cari, hareket, fatura, stok, rapor ve ayarlar ekranları.
- Drift/SQLite tabanlı çevrimdışı veri katmanı.
- PIN ve cihaz destekliyorsa biyometrik giriş.
- Dönemsel gelir/gider ve cari grafik bileşenleri.
- Hesapça adı, logo sistemi, Android/iOS ikonları ve açılış ekranı.
- GitHub Actions CI ve imzalı sürüm iş akışı.
- Demo veri modu: `--dart-define=HESAPCA_DEMO=true`.

### Düzeltildi
- SQLite başlangıç hatasında sonsuz boş ekran yerine hata ve tekrar deneme akışı.
- Aynı cariye ait hareket düzenlenirken bakiyenin iki kez uygulanması.
- Fatura silinirken cari bakiyesi ve stok hareketinin geri alınmaması.
- Android biyometrik giriş için eksik FragmentActivity, izin ve tema ayarları.
