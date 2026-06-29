@echo off
chcp 65001 >nul
setlocal EnableExtensions
cd /d "%~dp0"

title Hesapca - GitHub Yukleme

set "REPO_NAME=%~1"
if "%REPO_NAME%"=="" set "REPO_NAME=hesapca"

set "VISIBILITY=%~2"
if "%VISIBILITY%"=="" set "VISIBILITY=public"

set "SKIP_ARG="
if /I "%~3"=="skip" set "SKIP_ARG=-SkipValidation"

if /I not "%VISIBILITY%"=="public" if /I not "%VISIBILITY%"=="private" (
    echo.
    echo [HATA] Gorunurluk sadece public veya private olabilir.
    echo Ornek: GITHUBA_YUKLE.bat hesapca public
    echo.
    pause
    exit /b 2
)

set "POWERSHELL_EXE=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if not exist "%POWERSHELL_EXE%" set "POWERSHELL_EXE=powershell.exe"

if not exist "%~dp0scripts\publish_to_github.ps1" (
    echo.
    echo [HATA] scripts\publish_to_github.ps1 bulunamadi.
    echo BAT dosyasini proje ana klasorunde calistirin.
    echo.
    pause
    exit /b 3
)

echo.
echo ==============================================================
echo   HESAPCA - GITHUB'A TEK TIKLA YUKLEME
echo ==============================================================
echo   Hedef : https://github.com/itsmertdemirr/%REPO_NAME%
echo   Tur   : %VISIBILITY%
echo ==============================================================
echo.
echo Tarayici acilirsa itsmertdemirr hesabi ile giris yapin.
echo Pencere islem bitene kadar kapanmayacak.
echo.

"%POWERSHELL_EXE%" -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\publish_to_github.ps1" -Owner "itsmertdemirr" -RepositoryName "%REPO_NAME%" -Visibility "%VISIBILITY%" %SKIP_ARG%
set "EXIT_CODE=%ERRORLEVEL%"

echo.
echo ==============================================================
if not "%EXIT_CODE%"=="0" (
    echo   YUKLEME TAMAMLANAMADI - HATA KODU: %EXIT_CODE%
    echo   Yukaridaki kirmizi hata mesajini kontrol edin.
) else (
    echo   BASARILI - PROJE GITHUB'A YUKLENDI
    echo   https://github.com/itsmertdemirr/%REPO_NAME%
)
echo ==============================================================
echo.
pause
exit /b %EXIT_CODE%
