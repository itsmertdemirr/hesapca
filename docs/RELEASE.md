# Android sürüm hazırlama

## 1. Upload anahtarı oluştur

```powershell
keytool -genkeypair -v -keystore android/keystore/hesapca-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

## 2. Yerel imzalama dosyasını oluştur

`android/key.properties.example` dosyasını `android/key.properties` adıyla kopyalayıp gerçek parolaları yazın. Bu iki dosya Git tarafından izlenmez.

## 3. Doğrula ve derle

```powershell
.\scripts\verify.ps1
.\scripts\build_release.ps1
```

Çıktılar:

- `build/app/outputs/bundle/release/app-release.aab`
- `build/app/outputs/flutter-apk/` altında ABI bazlı APK'lar

## GitHub release sırları

Depo ayarlarında şu Actions secret'larını tanımlayın:

- `ANDROID_KEYSTORE_BASE64`
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`

Keystore'u Base64'e çevirmek için:

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes('android/keystore/hesapca-upload.jks')) | Set-Content keystore.base64.txt
```
