$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

flutter pub get
dart format lib test
flutter analyze
flutter test --coverage
flutter build apk --debug

Write-Host 'Format, analiz, test ve debug APK doğrulaması başarılı.' -ForegroundColor Green
