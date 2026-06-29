[CmdletBinding()]
param([switch]$AllowOneDrive)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

if ($root -match 'OneDrive' -and -not $AllowOneDrive) {
    throw "Proje OneDrive altında. Gradle dosya kilidi yaşamamak için C:\dev\hesapca gibi bir konuma taşıyın. Zorlamak için -AllowOneDrive kullanın."
}

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    throw 'Flutter PATH içinde bulunamadı.'
}

Push-Location android
try { & .\gradlew.bat --stop | Out-Null } finally { Pop-Location }

Get-Process dart -ErrorAction SilentlyContinue |
    Stop-Process -Force -ErrorAction SilentlyContinue

@('build', '.dart_tool', 'android\.gradle', 'android\app\build') | ForEach-Object {
    if (Test-Path $_) { cmd /c "rmdir /s /q `"$_`"" | Out-Null }
}

flutter clean
flutter pub get
dart run build_runner build --delete-conflicting-outputs
dart run flutter_launcher_icons

Write-Host 'Hesapça geliştirme ortamı hazır.' -ForegroundColor Green
