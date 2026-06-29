$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

if (-not (Test-Path 'android\key.properties')) {
    throw 'android/key.properties bulunamadı. docs/RELEASE.md adımlarını tamamlayın.'
}

. "$PSScriptRoot\verify.ps1"

$symbols = 'build\symbols'
New-Item -ItemType Directory -Force $symbols | Out-Null

flutter build appbundle --release --obfuscate --split-debug-info=$symbols
flutter build apk --release --split-per-abi --obfuscate --split-debug-info=$symbols

Write-Host 'Release AAB ve APK dosyaları oluşturuldu.' -ForegroundColor Green
