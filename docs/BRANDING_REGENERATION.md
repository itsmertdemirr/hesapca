# Marka varlıklarını yeniden üretme

Uygulama ikonları ve splash kaynakları depoya önceden üretilmiş olarak eklenmiştir. Normal kurulum ve derleme için `flutter_native_splash` gerekmez.

İkonları yeniden üretmek için mevcut `flutter_launcher_icons` geliştirme bağımlılığı kullanılabilir:

```powershell
dart run flutter_launcher_icons
```

Splash kaynaklarını değiştirmek gerektiğinde en güvenli yol, `assets/branding/` içindeki görselleri güncelleyip Android ve iOS kaynaklarını kontrollü olarak yenilemektir. `excel 4.0.6` kullanıldığı sürece eski `flutter_native_splash 2.4.4` paketini projeye geri eklemeyin; bu paket hem `archive` sürüm ağacıyla hem de güncel AndroidX `compileSdk` gereksinimleriyle çakışabilir.
