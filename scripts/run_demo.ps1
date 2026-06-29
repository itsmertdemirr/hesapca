$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

flutter pub get
flutter run --dart-define=HESAPCA_DEMO=true
